import Foundation
import SQLite3

/// Arsip lokal. M2 awal: SQLite sistem (FTS5 aktif) di Application Support; SQLCipher menyusul.
final class Store {
    static let shared = Store()
    private var db: OpaquePointer?

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kuro", isDirectory: true)
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let path = support.appendingPathComponent("archive.db").path
        if sqlite3_open(path, &db) != SQLITE_OK {
            NSLog("Kuro: gagal membuka basis data")
            db = nil
            return
        }
        exec("PRAGMA journal_mode=WAL;")
        exec("""
        CREATE TABLE IF NOT EXISTS activities (
            id INTEGER PRIMARY KEY,
            start_utc INTEGER NOT NULL,
            end_utc INTEGER,
            app_bundle TEXT NOT NULL,
            app_name TEXT NOT NULL,
            mode TEXT NOT NULL DEFAULT 'activity',
            active_seconds INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE IF NOT EXISTS snippets (
            id INTEGER PRIMARY KEY,
            activity_id INTEGER NOT NULL,
            ts_utc INTEGER NOT NULL,
            text TEXT NOT NULL,
            ocr_confidence REAL NOT NULL DEFAULT 0
        );
        CREATE VIRTUAL TABLE IF NOT EXISTS snippets_fts USING fts5(text, content='snippets', content_rowid='id');
        """)
    }

    private func exec(_ sql: String) {
        if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK {
            NSLog("Kuro: sql gagal: %@", String(cString: sqlite3_errmsg(db)))
        }
    }

    private func bind(_ stmt: OpaquePointer?, _ values: [Any]) {
        for (index, value) in values.enumerated() {
            let at = Int32(index + 1)
            switch value {
            case let number as Int64: sqlite3_bind_int64(stmt, at, number)
            case let number as Double: sqlite3_bind_double(stmt, at, number)
            case let text as String:
                sqlite3_bind_text(stmt, at, text, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            default: sqlite3_bind_null(stmt, at)
            }
        }
    }

    @discardableResult
    private func run(_ sql: String, _ values: [Any]) -> Int64 {
        guard db != nil else { return -1 }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return -1 }
        defer { sqlite3_finalize(stmt) }
        bind(stmt, values)
        guard sqlite3_step(stmt) == SQLITE_DONE else { return -1 }
        return sqlite3_last_insert_rowid(db)
    }

    func openActivity(bundle: String, name: String, at date: Date = Date()) -> Int64 {
        run("INSERT INTO activities (start_utc, app_bundle, app_name) VALUES (?, ?, ?)",
            [Int64(date.timeIntervalSince1970), bundle, name])
    }

    func closeActivity(id: Int64, end: Date = Date()) {
        guard let started = activityStart(id: id) else { return }
        let endStamp = Int64(end.timeIntervalSince1970)
        run("UPDATE activities SET end_utc = ?, active_seconds = ? WHERE id = ?",
            [endStamp, max(0, endStamp - started), id])
    }

    private func activityStart(id: Int64) -> Int64? {
        guard db != nil else { return nil }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT start_utc FROM activities WHERE id = ?", -1, &stmt, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, id)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        return sqlite3_column_int64(stmt, 0)
    }

    /// Aktivitas hari ini menurut zona waktu perangkat. Interval yang belum ditutup memakai waktu sekarang.
    func todayActivities() -> [(start: Int64, end: Int64, name: String)] {
        guard db != nil else { return [] }
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: Date())
        let from = Int64(dayStart.timeIntervalSince1970)
        let now = Int64(Date().timeIntervalSince1970)
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db,
            "SELECT start_utc, COALESCE(end_utc, ?), app_name FROM activities WHERE start_utc >= ? ORDER BY start_utc",
            -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int64(stmt, 1, now)
        sqlite3_bind_int64(stmt, 2, from)
        var rows: [(start: Int64, end: Int64, name: String)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let start = sqlite3_column_int64(stmt, 0)
            let end = sqlite3_column_int64(stmt, 1)
            let name = sqlite3_column_text(stmt, 2).map { String(cString: $0) } ?? "?"
            rows.append((start, end, name))
        }
        return rows
    }
}
