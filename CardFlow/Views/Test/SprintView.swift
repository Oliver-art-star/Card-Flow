// SprintView.swift
// Timed speed challenge — answer as many cards as possible in 60 seconds

import SwiftUI
internal import CoreData

struct SprintView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var deck: CDDeck

    @State private var questions: [TestQuestion] = []
    @State private var currentIndex = 0
    @State private var score = 0
    @State private var timeLeft = 60
    @State private var isDone = false
    @State private var selectedOption: Int? = nil
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            if isDone {
                resultView
            } else if let q = questions[safe: currentIndex] {
                sprintContent(q)
            } else {
                ProgressView("Loading...")
            }
        }
        .onAppear { generateQuestions(); startTimer() }
        .onDisappear { timer?.invalidate() }
    }

    private func sprintContent(_ q: TestQuestion) -> some View {
        VStack(spacing: 20) {
            HStack {
                Button { timer?.invalidate(); dismiss() } label: {
                    Image(systemName: "xmark").foregroundColor(.gray)
                }

                Spacer()

                Text("\(timeLeft)s")
                    .font(.system(size: 34, weight: .heavy, design: .monospaced))
                    .foregroundColor(timeLeft <= 10 ? .red : Color.accentPurple)

                Spacer()

                Text("\(score)")
                    .font(.system(size: 22, weight: .heavy, design: .monospaced))
                    .foregroundColor(.green)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)

            Spacer()

            Text(q.question)
                .font(.system(size: 28, weight: .heavy))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Spacer()

            // Answer options grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(q.options.indices, id: \.self) { i in
                    Button {
                        guard selectedOption == nil else { return }
                        selectedOption = i
                        let correct = q.options[i] == q.correctAnswer
                        if correct {
                            score += 1
                            Haptics.success()
                        } else {
                            Haptics.error()
                        }

                        if let card = deck.cardsArray.first(where: { $0.id == q.cardId }) {
                            card.review(quality: correct ? 5 : 1)
                            try? ctx.save()
                        }

                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            selectedOption = nil
                            if currentIndex + 1 >= questions.count {
                                isDone = true
                                timer?.invalidate()
                            } else {
                                currentIndex += 1
                            }
                        }
                    } label: {
                        Text(q.options[i])
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(optionBg(q: q, index: i))
                            .foregroundColor(optionFg(q: q, index: i))
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cardBorder))
                    }
                    .disabled(selectedOption != nil)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
    }

    private func optionBg(q: TestQuestion, index: Int) -> Color {
        guard let sel = selectedOption else { return Color.cardBackground }
        if q.options[index] == q.correctAnswer { return .green.opacity(0.15) }
        if index == sel { return .red.opacity(0.15) }
        return Color.cardBackground
    }

    private func optionFg(q: TestQuestion, index: Int) -> Color {
        guard let sel = selectedOption else { return .primary }
        if q.options[index] == q.correctAnswer { return .green }
        if index == sel { return .red }
        return .gray
    }

    // MARK: - Results

    private var resultView: some View {
        VStack(spacing: 20) {
            Text("\u{26A1}").font(.system(size: 56))
            Text("Sprint Over!").font(.system(size: 24, weight: .heavy))
            Text("\(score)")
                .font(.system(size: 48, weight: .heavy, design: .monospaced))
                .foregroundColor(Color.accentPurple)
            Text("cards correct in 60 seconds").foregroundColor(.gray)

            Button { dismiss() } label: {
                Label("Back", systemImage: "arrow.left")
                    .font(.system(size: 14, weight: .bold))
                    .padding(.horizontal, 24).padding(.vertical, 12)
                    .background(Color.accentPurple)
                    .foregroundColor(.white).cornerRadius(10)
            }.padding(.top, 20)
        }
    }

    // MARK: - Question Generation

    private func generateQuestions() {
        let allCards = deck.cardsArray
        var pool: [CDCard] = []
        for _ in 0..<3 { pool.append(contentsOf: allCards.shuffled()) }

        questions = pool.map { card in
            let inverted = Bool.random()
            let others = allCards.filter { $0.id != card.id }.shuffled().prefix(3)
            let correct: String, question: String
            var options: [String]

            if inverted {
                correct = card.front ?? ""; question = card.back ?? ""
                options = [correct] + others.map { $0.front ?? "" }
            } else {
                correct = card.back ?? ""; question = card.front ?? ""
                options = [correct] + others.map { $0.back ?? "" }
            }
            options.shuffle()
            return TestQuestion(cardId: card.id ?? UUID(), question: question, correctAnswer: correct, options: options, mode: .quiz, inverted: inverted)
        }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeLeft <= 1 {
                isDone = true
                timer?.invalidate()
            } else {
                timeLeft -= 1
            }
        }
    }
}
