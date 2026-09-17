import Foundation

enum WordBank {
    /// Eastern-Time date string "yyyy-MM-dd" — new word releases at midnight ET.
    static func todayET() -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: "America/New_York")!
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
