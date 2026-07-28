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
        targetWord = WordBank.dailyWord()
        currentInput = ""
        results = []
        hasSubmitted = false
        isRevealing = false
        revealComplete = false
        pointsEarned = 0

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

        // Calculate score
        let correctLetters = results.filter { $0.result == .correct }.count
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
        return "GuessAnyWord (\(wordLength) letters)\n\(blocks)\nScore: +\(pointsEarned)\nLifetime Score: \(scoreManager.lifetimeScore)"
    }
}
