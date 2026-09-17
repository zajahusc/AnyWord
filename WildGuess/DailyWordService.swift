import Foundation

enum DailyWordError: Error {
    case network
    case noWordForToday
}

/// Fetches the day's word from the `wildguess-words` word-list repo on GitHub so new
/// words can be published at any time without shipping an app update.
@MainActor
final class DailyWordService {
    static let shared = DailyWordService()

    private let wordsURL = URL(string: "https://raw.githubusercontent.com/zajahusc/wildguess-words/main/words.json")!
    private let cacheKey = "cachedWordsJSON"

    private init() {}

    func fetchTodaysWord() async throws -> String {
        let today = WordBank.todayET()
        let map = try await fetchWordMap()
        guard let word = map[today], (4...12).contains(word.count) else {
            throw DailyWordError.noWordForToday
        }
        return word.uppercased()
    }

    private func fetchWordMap() async throws -> [String: String] {
        var request = URLRequest(url: wordsURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw DailyWordError.network
            }
            let map = try JSONDecoder().decode([String: String].self, from: data)
            UserDefaults.standard.set(data, forKey: cacheKey)
            return map
        } catch {
            // Reuse the last successfully fetched list (e.g. offline but today's word was already downloaded).
            if let cached = UserDefaults.standard.data(forKey: cacheKey),
               let map = try? JSONDecoder().decode([String: String].self, from: cached) {
                return map
            }
            throw DailyWordError.network
        }
    }
}
