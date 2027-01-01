import AppKit
import CoreGraphics
import Foundation
import Vision

// M0 Gate 2: aplikasi terdepan, potret satu jendela, OCR lokal. Tidak ada yang disimpan ke disk.
func ms(_ since: CFAbsoluteTime) -> String {
    String(format: "%.0f ms", (CFAbsoluteTimeGetCurrent() - since) * 1000)
}

print("izin layar (CGPreflightScreenCaptureAccess): \(CGPreflightScreenCaptureAccess())")

guard let front = NSWorkspace.shared.frontmostApplication else {
    print("tidak ada aplikasi terdepan")
    exit(1)
}
print("terdepan: \(front.localizedName ?? "?") (\(front.bundleIdentifier ?? "?")) pid \(front.processIdentifier)")

var pid = front.processIdentifier
let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []

// TARGET=Kuro: ambil jendela milik aplikasi itu, bukan aplikasi terdepan.
if let target = ProcessInfo.processInfo.environment["TARGET"] {
    for window in info {
        if let owner = window[kCGWindowOwnerName as String] as? String, owner == target,
           let ownerPid = window[kCGWindowOwnerPID as String] as? Int32 {
            pid = ownerPid
            print("target dari TARGET: \(owner) pid \(ownerPid)")
            break
        }
    }
}

var bestID = CGWindowID(0)
var bestArea = 0.0
for window in info {
    guard window[kCGWindowOwnerPID as String] as? Int32 == pid else { continue }
    if ProcessInfo.processInfo.environment["TARGET"] == nil {
        guard window[kCGWindowLayer as String] as? Int == 0 else { continue }
    }
    guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
          let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { continue }
    let area = Double(rect.width * rect.height)
    if area > bestArea, let number = window[kCGWindowNumber as String] as? Int {
        bestID = CGWindowID(number)
        bestArea = area
    }
}
if bestID == 0 {
    // Aplikasi terdepan tanpa jendela layer-0 (mis. Finder di desktop): pakai jendela terbesar milik aplikasi lain.
    var owner = ""
    for window in info {
        guard window[kCGWindowOwnerPID as String] as? Int32 != getpid() else { continue }
        guard window[kCGWindowLayer as String] as? Int == 0 else { continue }
        guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
              let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { continue }
        let area = Double(rect.width * rect.height)
        if area > bestArea, let number = window[kCGWindowNumber as String] as? Int {
            bestID = CGWindowID(number)
            bestArea = area
            owner = window[kCGWindowOwnerName as String] as? String ?? "?"
        }
    }
    if bestID == 0 {
        print("jendela utama tidak dikenali (target ambigu atau tidak ada)")
        exit(2)
    }
    print("aplikasi terdepan tanpa jendela; target: jendela milik \(owner)")
}
var origin = NSPoint.zero
for window in info {
    if let number = window[kCGWindowNumber as String] as? Int, CGWindowID(number) == bestID,
       let bounds = window[kCGWindowBounds as String] as? [String: Any],
       let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary) {
        origin = rect.origin
    }
}
print("jendela \(bestID), luas \(Int(bestArea)) pt², posisi x=\(Int(origin.x)) y=\(Int(origin.y))")

let tShot = CFAbsoluteTimeGetCurrent()
guard let image = CGWindowListCreateImage(.null, .optionIncludingWindow, bestID, [.boundsIgnoreFraming, .bestResolution]) else {
    print("potret gagal: izin layar belum ada atau jendela tidak bisa diambil")
    exit(3)
}
print("potret satu jendela \(image.width)×\(image.height) px dalam \(ms(tShot))")

var blank = true
if let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) {
    let length = CFDataGetLength(data)
    let bpp = max(image.bitsPerPixel / 8, 1)
    let row = image.bytesPerRow
    var sum = 0
    var y = 0
    while y < image.height {
        var x = 0
        while x < image.width {
            let offset = y * row + x * bpp
            if offset + 2 < length { sum += Int(bytes[offset]) + Int(bytes[offset + 1]) + Int(bytes[offset + 2]) }
            x += 64
        }
        y += 64
    }
    blank = sum == 0
}
print("gambar kosong: \(blank)")
if blank { exit(4) }

let tOCR = CFAbsoluteTimeGetCurrent()
let env = ProcessInfo.processInfo.environment
let level: VNRequestTextRecognitionLevel = (env["OCR_LEVEL"] ?? "fast") == "accurate" ? .accurate : .fast
let scale = Double(env["OCR_SCALE"] ?? "0.5") ?? 0.5
let correction = (env["OCR_CORRECTION"] ?? "0") == "1"
print("setelan OCR: level=\(level == .accurate ? "accurate" : "fast") skala=\(scale) koreksi=\(correction)")

var ocrImage = image
if scale < 1.0 {
    let w = Int(Double(image.width) * scale)
    let h = Int(Double(image.height) * scale)
    if let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpaceCreateDeviceRGB(),
                           bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        if let small = ctx.makeImage() { ocrImage = small }
    }
    print("gambar OCR: \(ocrImage.width)×\(ocrImage.height) px")
}
let request = VNRecognizeTextRequest()
request.revision = VNRecognizeTextRequestRevision2
request.recognitionLevel = level
request.usesLanguageCorrection = correction
request.recognitionLanguages = ["en-US"]
if #available(macOS 11.0, *) {
    if let languages = try? VNRecognizeTextRequest.supportedRecognitionLanguages(for: .accurate, revision: VNRecognizeTextRequestRevision2) {
        print("bahasa didukung rev2: \(languages.joined(separator: ", "))")
    }
}
do {
    try VNImageRequestHandler(cgImage: ocrImage, options: [:]).perform([request])
} catch {
    print("OCR gagal: \(error)")
    exit(5)
}
let lines = request.results ?? []
print("OCR \(lines.count) baris dalam \(ms(tOCR))")
var confidence = 0.0
var shown = 0
for observation in lines.prefix(40) {
    guard let candidate = observation.topCandidates(1).first else { continue }
    confidence += Double(candidate.confidence)
    shown += 1
    print(String(format: "  [%.2f] %@", candidate.confidence, candidate.string))
}
if shown > 0 { print(String(format: "rata-rata keyakinan: %.2f", confidence / Double(shown))) }
