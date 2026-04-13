// FlipStudyView.swift
// Flip-card study mode with SM-2 spaced repetition rating and text-to-speech

import SwiftUI
internal import CoreData

struct FlipStudyView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var deck: CDDeck

    @State private var cards: [CDCard] = []
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var results = (correct: 0, total: 0)
    @State private var isDone = false

    var progress: Double {
        cards.isEmpty ? 0 : Double(currentIndex) / Double(cards.count)
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            if isDone {
                completionView
            } else if cards.isEmpty {
                Text("No cards to study").foregroundColor(.gray)
            } else {
                studyContent
            }
        }
        .onAppear { loadCards() }
    }

    // MARK: - Study Content

    private var studyContent: some View {
        let card = cards[currentIndex]
        return VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark")
                        Text("Exit")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.gray)
                }

                Spacer()

                Text("\(currentIndex + 1)/\(cards.count)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.gray)
            }
            .padding()

            // Progress indicator
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.cardBorder).frame(height: 4)
                    Rectangle().fill(Color(hex: deck.color ?? "#7c6cf0"))
                        .frame(width: geo.size.width * progress, height: 4)
                        .animation(.easeInOut(duration: 0.4), value: progress)
                }
            }
            .frame(height: 4)
            .cornerRadius(2)
            .padding(.horizontal)

            Spacer()

            FlipCard(
                front: card.front ?? "",
                back: card.back ?? "",
                hint: card.hint,
                example: card.example,
                frontImage: card.imageFrontData.flatMap { UIImage(data: $0) },
                backImage: card.imageBackData.flatMap { UIImage(data: $0) },
                isFlipped: isFlipped,
                frontLang: deck.frontLang ?? "en-US",
                backLang: deck.backLang ?? "ru-RU",
                accentColor: Color(hex: deck.color ?? "#7c6cf0")
            )
            .onTapGesture {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    isFlipped.toggle()
                }
                Haptics.light()
            }
            .padding(.horizontal, 20)

            Spacer()

            if isFlipped {
                ratingButtons(card: card)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.easeOut(duration: 0.3), value: isFlipped)
            } else {
                Text("Tap card to reveal")
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                    .padding(.bottom, 40)
            }
        }
    }

    // MARK: - Self-Rating Buttons

    private func ratingButtons(card: CDCard) -> some View {
        VStack(spacing: 10) {
            Text("How well did you know it?")
                .font(.system(size: 13)).foregroundColor(.gray)

            HStack(spacing: 8) {
                ratingButton("Again", color: Color(hex: "#f06060"), quality: 1)
                ratingButton("Hard", color: Color(hex: "#f0a030"), quality: 3)
                ratingButton("Good", color: Color(hex: "#2dd4a0"), quality: 4)
                ratingButton("Easy", color: Color.accentPurple, quality: 5)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 40)
    }

    private func ratingButton(_ label: String, color: Color, quality: Int) -> some View {
        Button {
            rate(quality: quality)
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(color)
                .foregroundColor(.white)
                .cornerRadius(10)
        }
    }

    // MARK: - Session Logic

    private func loadCards() {
        let due = deck.cardsArray.filter { ($0.nextReview ?? .distantFuture) <= Date() && $0.repetitions > 0 }
        let new = Array(deck.cardsArray.filter { $0.repetitions == 0 }.prefix(10))
        cards = (due + new).shuffled()
    }

    private func rate(quality: Int) {
        let card = cards[currentIndex]
        card.review(quality: quality)
        results.total += 1
        if quality >= 3 { results.correct += 1 }
        try? ctx.save()

        Haptics.medium()

        withAnimation {
            isFlipped = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            if currentIndex + 1 >= cards.count {
                isDone = true
            } else {
                currentIndex += 1
            }
        }
    }

    // MARK: - Session Complete

    private var completionView: some View {
        let accuracy = results.total > 0 ? Int(Double(results.correct) / Double(results.total) * 100) : 0
        return VStack(spacing: 16) {
            Text(accuracy >= 75 ? "\u{1F3C6}" : accuracy >= 50 ? "\u{1F4AA}" : "\u{1F4DA}")
                .font(.system(size: 56))
            Text("Session Complete!")
                .font(.system(size: 22, weight: .heavy))
            Text("\(results.correct) of \(results.total) correct (\(accuracy)%)")
                .foregroundColor(.gray)

            Button { dismiss() } label: {
                Label("Back to Deck", systemImage: "arrow.left")
                    .font(.system(size: 14, weight: .bold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.accentPurple)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.top, 20)
        }
    }
}

// MARK: - 3D Flip Card

struct FlipCard: View {
    let front: String
    let back: String
    let hint: String?
    let example: String?
    let frontImage: UIImage?
    let backImage: UIImage?
    let isFlipped: Bool
    let frontLang: String
    let backLang: String
    let accentColor: Color

    var body: some View {
        ZStack {
            cardFace(
                text: front, subtitle: hint.flatMap { "\u{1F4A1} \($0)" },
                image: frontImage, label: "QUESTION",
                textColor: .primary, labelColor: .gray,
                lang: frontLang
            )
            .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            .opacity(isFlipped ? 0 : 1)

            cardFace(
                text: back, subtitle: example.flatMap { "\"\($0)\"" },
                image: backImage, label: "ANSWER",
                textColor: accentColor, labelColor: accentColor.opacity(0.7),
                lang: backLang,
                showBorder: true
            )
            .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0))
            .opacity(isFlipped ? 1 : 0)
        }
        .frame(height: 300)
    }

    private func cardFace(text: String, subtitle: String?, image: UIImage?,
                          label: String, textColor: Color, labelColor: Color,
                          lang: String, showBorder: Bool = false) -> some View {
        VStack(spacing: 12) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .tracking(2)
                .foregroundColor(labelColor)

            if let img = image {
                Image(uiImage: img)
                    .resizable().aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 100).cornerRadius(10)
            }

            Text(text)
                .font(.system(size: 28, weight: .heavy))
                .foregroundColor(textColor)
                .multilineTextAlignment(.center)

            Button { LanguageService.speak(text, lang: lang) } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 16))
                    .foregroundColor(labelColor)
            }

            if let sub = subtitle, !sub.isEmpty {
                Text(sub)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .italic()
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(28)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(showBorder ? accentColor.opacity(0.5) : Color.cardBorder, lineWidth: 1)
                )
                .shadow(color: showBorder ? accentColor.opacity(0.15) : .clear, radius: 20)
        )
    }
}
