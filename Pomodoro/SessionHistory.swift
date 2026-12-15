import Foundation
import SQLite3

struct Session: Identifiable {
    let id: Int64
    let start: Date
    let deadline: Date
    let end: Date

    func elapsed(in day: DateInterval, now: Date) -> TimeInterval {
        max(0, min(end, day.end, now).timeIntervalSince(max(start, day.start)))
    }
}

struct SessionHistory {
    var url = URL.applicationSupportDirectory.appending(path: "Sessions.sqlite")

    // The deadline is the default end so sessions finish even while the app is suspended.
    func record(start: Date, deadline: Date) throws {
        try run("INSERT INTO sessions VALUES (?, ?, ?)", [start, deadline, deadline])
    }

    func endEarly(deadline: Date, at date: Date) throws {
        try run("UPDATE sessions SET end = max(start, ?) WHERE deadline = ?", [date, deadline])
    }

    func sessions(in day: DateInterval) throws -> [Session] {
        var rows: [Session] = []
        try run("SELECT rowid, start, deadline, end FROM sessions WHERE start < ? AND end > ? ORDER BY start DESC",
                [day.end, day.start]) { statement in
            func date(_ column: Int32) -> Date {
                Date(timeIntervalSince1970: sqlite3_column_double(statement, column))
            }
            rows.append(Session(id: sqlite3_column_int64(statement, 0), start: date(1), deadline: date(2), end: date(3)))
        }
        return rows
    }

    private func run(_ sql: String, _ dates: [Date], row: (OpaquePointer) -> Void = { _ in }) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open(url.path, &db) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        let schema = "CREATE TABLE IF NOT EXISTS sessions (start REAL, deadline REAL UNIQUE, end REAL)"
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_exec(db, schema, nil, nil, nil) == SQLITE_OK,
              sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw CocoaError(.fileWriteUnknown)
        }
        for (index, date) in dates.enumerated() {
            sqlite3_bind_double(statement, Int32(index + 1), date.timeIntervalSince1970)
        }
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW: row(statement)
            case SQLITE_DONE: return
            default: throw CocoaError(.fileWriteUnknown)
            }
        }
    }
}
