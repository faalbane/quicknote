import Foundation

/// Dates in file names. They are the same whatever language, calendar and clock the Mac uses.
enum FileDate {
    static func day(_ date: Date) -> String { text(date, "yyyy-MM-dd") }

    static func moment(_ date: Date) -> String { text(date, "yyyy-MM-dd 'at' HH.mm.ss") }

    private static func text(_ date: Date, _ format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}
