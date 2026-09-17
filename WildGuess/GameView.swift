import SwiftUI

struct GameView: View {
    @StateObject private var game = Game()
    @StateObject private var scoreManager = ScoreManager.shared
    @FocusState private var isInputFocused: Bool
    @State private var showShare = false

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.07)
                .ignoresSafeArea()
                .onTapGesture { isInputFocused = false }

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 4) {
                    Text("WildGuess")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .tracking(3)
                    Text("One word. One guess. That's it.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.gray)
                    Text("Lifetime Score: \(scoreManager.lifetimeScore)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.yellow.opacity(0.8))
                        .padding(.top, 4)
                }
                .padding(.top, 24)

                Spacer()

                if game.loadState == .loading {
                    ProgressView("Fetching today's word…")
                        .tint(.white)
                        .foregroundStyle(.gray)
                } else if game.loadState == .failed {
                    VStack(spacing: 14) {
                        Text("Couldn't load today's word")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(.gray)
                        Button {
                            game.loadDaily()
                        } label: {
                            Label("RETRY", systemImage: "arrow.clockwise")
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 20)
                                .background(Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                } else {
                    // Tiles
                    HStack(spacing: 6) {
                        ForEach(0..<game.wordLength, id: \.self) { index in
                            TileView(
                                letter: letterAt(index),
                                result: resultAt(index),
                                isHint: isHintAt(index),
                                isRevealing: game.isRevealing,
                                delay: Double(index) * 0.2,
                                onRevealed: index == game.wordLength - 1 ? {
                                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                        game.revealComplete = true
                                    }
                                } : nil
                            )
                            .frame(width: tileSize, height: tileSize)
                        }
                    }
                    .id(game.gameId)

                    Text("\(game.wordLength) letters")
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(.gray.opacity(0.5))
                        .padding(.top, 12)
                }

                Spacer()

                // Bottom section
                if game.loadState != .loaded {
                    EmptyView()
                } else if game.alreadyPlayedToday && !game.hasSubmitted {
                    VStack(spacing: 12) {
                        if game.won {
                            Text("🎉 GENIUS!")
                                .font(.system(size: 30, weight: .black, design: .rounded))
                                .foregroundStyle(.green)
                        } else {
                            VStack(spacing: 6) {
                                Text("💀 NOPE")
                                    .font(.system(size: 30, weight: .black, design: .rounded))
                                    .foregroundStyle(.red)
                                Text("it was **\(game.targetWord)**")
                                    .font(.system(size: 17, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.gray)
                            }
                        }
                        Text("You already played today!")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.gray)
                        Text("Come back tomorrow at midnight ET")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.gray.opacity(0.6))
                    ShareLink(item: game.shareText()) {
                        Label("SHARE", systemImage: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.vertical, 14)
                            .padding(.horizontal, 20)
                            .background(Color.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }                    }
                    .padding(.bottom, 40)
                } else if game.revealComplete {
                    resultSection
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .bottom)),
                            removal: .opacity
                        ))
                        .padding(.bottom, 40)
                } else if !game.hasSubmitted {
                    inputSection
                        .padding(.bottom, 20)
                }
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            isInputFocused = true
        }
    }

    // MARK: - Input

    private var inputSection: some View {
        VStack(spacing: 14) {
            TextField("type your guess", text: $game.currentInput)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .padding(.vertical, 14)
                .padding(.horizontal, 20)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
                .focused($isInputFocused)
                .submitLabel(.go)
                .onSubmit {
                    if game.currentInput.count == game.wordLength {
                        isInputFocused = false
                        game.submitGuess()
                    }
                }
                .onChange(of: game.currentInput) { _, newValue in
                    let filtered = String(newValue.filter { $0.isLetter }.prefix(game.wordLength)).uppercased()
                    if filtered != newValue {
                        game.currentInput = filtered
                    }
                    if game.inputError != nil {
                        withAnimation { game.inputError = nil }
                    }
                }

            if let error = game.inputError {
                Text(error)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.red)
                    .transition(.opacity)
            }

            Button {
                withAnimation { game.buyHint() }
            } label: {
                Text("Buy a letter · \(game.nextHintCost) pts")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(game.canBuyHint ? .yellow : .gray.opacity(0.4))
            }
            .disabled(!game.canBuyHint)

            Button {
                isInputFocused = false
                game.submitGuess()
            } label: {
                Text("SEND IT")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        game.currentInput.count == game.wordLength
                            ? Color(red: 0.22, green: 0.65, blue: 0.44)
                            : Color.gray.opacity(0.3)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(game.currentInput.count != game.wordLength)
        }
    }

    // MARK: - Results

    private var resultSection: some View {
        VStack(spacing: 20) {
            if game.won {
                Text("🎉 GENIUS!")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(.green)
            } else {
                VStack(spacing: 6) {
                    Text("💀 NOPE")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(.red)
                    Text("it was **\(game.targetWord)**")
                        .font(.system(size: 17, weight: .medium, design: .monospaced))
                        .foregroundStyle(.gray)
                }
            }

            Text("+\(game.pointsEarned) points")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.yellow)

            Text("Come back tomorrow for a new word!")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.gray.opacity(0.6))

            ShareLink(item: game.shareText()) {
                Label("SHARE", systemImage: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 20)
                    .background(Color.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Helpers

    private func letterAt(_ index: Int) -> Character? {
        if game.hasSubmitted, index < game.results.count {
            return game.results[index].letter
        }
        let chars = Array(game.currentInput)
        if index < chars.count { return chars[index] }
        return game.revealedHints[index]
    }

    private func isHintAt(_ index: Int) -> Bool {
        !game.hasSubmitted && index >= game.currentInput.count && game.revealedHints[index] != nil
    }

    private func resultAt(_ index: Int) -> LetterResult {
        guard (game.hasSubmitted || game.alreadyPlayedToday), index < game.results.count else { return .empty }
        return game.results[index].result
    }

    private var tileSize: CGFloat {
        let screenWidth = UIScreen.main.bounds.width - 48
        let totalSpacing = CGFloat(max(game.wordLength - 1, 0)) * 6
        return min((screenWidth - totalSpacing) / CGFloat(game.wordLength), 58)
    }
}

// MARK: - Tile View

struct TileView: View {
    let letter: Character?
    let result: LetterResult
    var isHint: Bool = false
    let isRevealing: Bool
    let delay: Double
    var onRevealed: (() -> Void)?

    @State private var scaleY: CGFloat = 1.0
    @State private var showResult = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(backgroundColor)

            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(borderColor, lineWidth: 2)

            if let letter {
                Text(String(letter))
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .foregroundStyle(isHint ? .white.opacity(0.4) : .white)
                    .minimumScaleFactor(0.5)
            }
        }
        .scaleEffect(y: scaleY)
        .onChange(of: isRevealing) { _, revealing in
            guard revealing else { return }

            // Squish down
            withAnimation(.easeIn(duration: 0.15).delay(delay)) {
                scaleY = 0.01
            }

            // At midpoint: swap to result colors and expand back
            DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.15) {
                showResult = true
                withAnimation(.easeOut(duration: 0.15)) {
                    scaleY = 1.0
                }
            }

            // Notify when this tile's animation is complete
            DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.4) {
                onRevealed?()
            }
        }
    }

    private var backgroundColor: Color {
        if showResult || (!isRevealing && result != .empty) { return result.color }
        return letter != nil ? Color.white.opacity(0.06) : .clear
    }

    private var borderColor: Color {
        if showResult || (!isRevealing && result != .empty) { return result.color }
        return letter != nil ? Color.white.opacity(0.4) : Color.white.opacity(0.15)
    }
}

#Preview("WildGuess") {
    GameView()
        .preferredColorScheme(.dark)
}
