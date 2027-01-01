import AppKit

/// Panel 360x440: status + Jeda di atas, beralih antara Tanya, Linimasa, Memori (PRD bagian 4).
final class KuroPanel: NSPanel {
    private let state: KuroState
    private let statusLabel = NSTextField(labelWithString: "")
    private let pauseButton = NSButton(title: "Jeda", target: nil, action: nil)
    private let tabs = NSSegmentedControl(labels: ["Tanya", "Linimasa", "Memori"],
                                          trackingMode: .selectOne, target: nil, action: nil)
    private let body = NSTextField(wrappingLabelWithString: "")
    var onStateChanged: (() -> Void)?

    init(state: KuroState) {
        self.state = state
        super.init(contentRect: NSRect(x: 0, y: 0, width: 360, height: 440),
                   styleMask: [.titled, .closable, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        titleVisibility = .hidden
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        build()
    }

    override var canBecomeKey: Bool { true }

    private func build() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: 440))
        contentView = content

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 10
        root.edgeInsets = NSEdgeInsets(top: 12, left: 14, bottom: 12, right: 14)
        root.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            root.topAnchor.constraint(equalTo: content.topAnchor),
            root.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])

        let header = NSStackView()
        header.orientation = .horizontal
        header.spacing = 8
        header.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        pauseButton.bezelStyle = .rounded
        pauseButton.target = self
        pauseButton.action = #selector(togglePause)
        pauseButton.setAccessibilityLabel("Jeda atau lanjutkan pencatatan")
        header.addArrangedSubview(statusLabel)
        header.addArrangedSubview(pauseButton)
        root.addArrangedSubview(header)
        header.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -28).isActive = true

        tabs.selectedSegment = 0
        tabs.target = self
        tabs.action = #selector(tabChanged)
        tabs.translatesAutoresizingMaskIntoConstraints = false
        tabs.setAccessibilityLabel("Bagian panel")
        root.addArrangedSubview(tabs)
        tabs.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -28).isActive = true

        body.font = .systemFont(ofSize: 12)
        body.textColor = .secondaryLabelColor
        body.translatesAutoresizingMaskIntoConstraints = false
        root.addArrangedSubview(body)
        body.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -28).isActive = true

        refresh()
    }

    func refresh() {
        statusLabel.stringValue = state.statusText
        pauseButton.title = (state.recording == .paused) ? "Lanjutkan" : "Jeda"
        switch tabs.selectedSegment {
        case 0:
            body.stringValue = "Belum ada AI. Izin jawaban AI dan kunci zrouter diatur di onboarding; tanpa itu pencarian teks tetap jalan."
        case 1:
            let rows = Store.shared.todayActivities()
            if rows.isEmpty {
                body.stringValue = "Linimasa kosong. Pencatatan aplikasi aktif setelah kamu memilih aplikasi yang diizinkan, lalu menekan Mulai mencatat."
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "HH.mm"
                body.stringValue = rows.map { row in
                    let start = formatter.string(from: Date(timeIntervalSince1970: TimeInterval(row.start)))
                    let end = formatter.string(from: Date(timeIntervalSince1970: TimeInterval(row.end)))
                    let minutes = max(0, (row.end - row.start) / 60)
                    return "\(start)–\(end)  \(row.name)  ·  \(minutes) mnt"
                }.joined(separator: "\n")
            }
        default:
            body.stringValue = "Belum ada catatan, keputusan, atau pin. Catatan manual akan muncul di sini."
        }
    }

    @objc private func togglePause() {
        if state.recording == .paused {
            state.resume()
        } else if state.recording == .active {
            state.pause(until: nil)
        }
        refresh()
        onStateChanged?()
    }

    @objc private func tabChanged() { refresh() }

    override func cancelOperation(_ sender: Any?) { orderOut(nil) }

    /// Buka ke arah ruang kosong di sekitar kucing.
    func place(near catFrame: NSRect, screen: NSScreen) {
        let visible = screen.visibleFrame
        let size = frame.size
        var x = catFrame.maxX - size.width
        if x < visible.minX + 8 { x = visible.minX + 8 }
        if x + size.width > visible.maxX - 8 { x = visible.maxX - size.width - 8 }
        var y = catFrame.maxY + 8
        if y + size.height > visible.maxY - 8 { y = catFrame.minY - size.height - 8 }
        if y < visible.minY + 8 { y = visible.minY + 8 }
        setFrameOrigin(NSPoint(x: x, y: y))
    }
}
