import SwiftUI
import UIKit

enum LetterResult {
    case correct, misplaced, wrong, empty

    var color: Color {
        switch self {
        case .correct:  return Color(red: 0.22, green: 0.65, blue: 0.44)
        case .misplaced: return Color(red: 0.82, green: 0.68, blue: 0.16)
        case .wrong:    return Color(red: 0.23, green: 0.23, blue: 0.24)
        case .empty:    return .clear
        }
    }

    var emoji: String {
        switch self {
        case .correct:  return "🟩"
        case .misplaced: return "🟨"
        case .wrong:    return "⬛"
        case .empty:    return "⬜"
        }
    }
}

struct LetterGuess: Identifiable {
    let id = UUID()
    let letter: Character
    let result: LetterResult
}

enum DailyLoadState {
    case loading, loaded, failed
}

@MainActor
class Game: ObservableObject {
    @Published var gameId = UUID()
    @Published var targetWord = ""
    @Published var currentInput = ""
    @Published var results: [LetterGuess] = []
    @Published var hasSubmitted = false
    @Published var isRevealing = false
    @Published var revealComplete = false
    @Published var alreadyPlayedToday = false
    @Published var pointsEarned = 0
    @Published var inputError: String?
    @Published var loadState: DailyLoadState = .loading
    @Published var revealedHints: [Int: Character] = [:]

    let scoreManager = ScoreManager.shared

    private let playedDateKey = "lastPlayedDate"
    private let savedGuessKey = "savedGuess"
    private let savedPointsKey = "savedPoints"

    var won: Bool {
        (hasSubmitted || alreadyPlayedToday) && currentInput.uppercased() == targetWord.uppercased()
    }

    var wordLength: Int { targetWord.count }

    init() {
        loadDaily()
    }

    func loadDaily() {
        gameId = UUID()
        targetWord = ""
        currentInput = ""
        results = []
        hasSubmitted = false
        isRevealing = false
        revealComplete = false
        pointsEarned = 0
        revealedHints = [:]
        loadState = .loading

        Task {
            do {
                let word = try await DailyWordService.shared.fetchTodaysWord()
                self.applyDailyWord(word)
                self.loadState = .loaded
            } catch {
                self.loadState = .failed
            }
        }
    }

    private func applyDailyWord(_ word: String) {
        targetWord = word

        let today = WordBank.todayET()
        if UserDefaults.standard.string(forKey: playedDateKey) == today {
            alreadyPlayedToday = true
            // Restore previous guess so the user can still see their result
            if let savedGuess = UserDefaults.standard.string(forKey: savedGuessKey) {
                currentInput = savedGuess
                results = evaluate(guess: savedGuess, target: targetWord)
                pointsEarned = UserDefaults.standard.integer(forKey: savedPointsKey)
                // hasSubmitted stays false so the "already played" branch shows with the tiles filled
            }
        } else {
            alreadyPlayedToday = false
        }
    }

    // MARK: - Buy a letter

    /// Cost drops as the word gets longer, since a single letter reveals proportionally less of a longer word.
    static func letterHintCost(for wordLength: Int) -> Int {
        max(5, Int((40.0 / Double(wordLength)).rounded(.up)))
    }

    var nextHintCost: Int { Self.letterHintCost(for: wordLength) }

    private var nextHintIndex: Int? {
        guard wordLength > 0 else { return nil }
        let targetChars = Array(targetWord.uppercased())
        let inputChars = Array(currentInput.uppercased())
        for i in 0..<wordLength {
            if revealedHints[i] != nil { continue }
            if i < inputChars.count, inputChars[i] == targetChars[i] { continue }
            return i
        }
        return nil
    }

    var canBuyHint: Bool {
        !hasSubmitted && !alreadyPlayedToday && loadState == .loaded && nextHintIndex != nil
            && scoreManager.lifetimeScore >= nextHintCost
    }

    @discardableResult
    func buyHint() -> Bool {
        guard canBuyHint, let index = nextHintIndex else { return false }
        guard scoreManager.spendPoints(nextHintCost) else { return false }
        revealedHints[index] = Array(targetWord.uppercased())[index]
        return true
    }

    func submitGuess() {
        guard currentInput.count == wordLength, !hasSubmitted, !alreadyPlayedToday else { return }

        if !Self.isValidEnglishWord(currentInput) {
            withAnimation { inputError = "Not a valid word" }
            return
        }
        inputError = nil

        results = evaluate(guess: currentInput, target: targetWord)
        hasSubmitted = true
        isRevealing = true

        // Mark today as played
        UserDefaults.standard.set(WordBank.todayET(), forKey: playedDateKey)
        UserDefaults.standard.set(currentInput, forKey: savedGuessKey)

        // Calculate score (letters already bought as hints don't earn the correct-letter bonus)
        let correctLetters = results.enumerated()
            .filter { $0.element.result == .correct && revealedHints[$0.offset] == nil }
            .count
        let misplacedLetters = results.filter { $0.result == .misplaced }.count
        pointsEarned = (correctLetters * 2) + (misplacedLetters * 1)
        if won {
            pointsEarned += 25 * wordLength
        }
        scoreManager.addPoints(pointsEarned)

        // Save points after calculation
        UserDefaults.standard.set(pointsEarned, forKey: savedPointsKey)
    }

    private func evaluate(guess: String, target: String) -> [LetterGuess] {
        let guessChars = Array(guess.uppercased())
        let targetChars = Array(target.uppercased())
        let n = targetChars.count
        var letterResults = Array(repeating: LetterResult.wrong, count: n)
        var remaining = targetChars

        // Pass 1: exact matches
        for i in 0..<n where guessChars[i] == targetChars[i] {
            letterResults[i] = .correct
            remaining[i] = "\0"
        }

        // Pass 2: misplaced letters
        for i in 0..<n where letterResults[i] != .correct {
            if let j = remaining.firstIndex(of: guessChars[i]) {
                letterResults[i] = .misplaced
                remaining[j] = "\0"
            }
        }

        return (0..<n).map { LetterGuess(letter: guessChars[$0], result: letterResults[$0]) }
    }

    static func isValidEnglishWord(_ word: String) -> Bool {
        let checker = UITextChecker()
        let range = NSRange(location: 0, length: word.utf16.count)
        let misspelled = checker.rangeOfMisspelledWord(
            in: word.lowercased(),
            range: range,
            startingAt: 0,
            wrap: false,
            language: "en"
        )
        return misspelled.location == NSNotFound
    }

    func shareText() -> String {
        let blocks = results.map(\.result.emoji).joined()
        return "WildGuess (\(wordLength) letters)\n\(blocks)\nScore: +\(pointsEarned)\nLifetime Score: \(scoreManager.lifetimeScore)"
    }
}
