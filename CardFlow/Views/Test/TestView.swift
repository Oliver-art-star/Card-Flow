// TestView.swift
// Mixed quiz and typing test with configurable length and failed words summary

import SwiftUI
internal import CoreData

struct TestView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var deck: CDDeck

    @State private var questionCount: Double = 0
    @State private var isConfigured = false

    @State private var questions: [TestQuestion] = []
    @State private var currentIndex = 0
    @State private var isDone = false
    @State private var results = (correct: 0, total: 0)
    @State private var failedQuestions: [TestQuestion] = []

    @State private var selectedOption: Int? = nil
    @State private var isAnswered = false

    @State private var typedAnswer = ""
    @State private var typingResult: Bool? = nil

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            if !isConfigured {
                setupView
            } else if isDone {
                completionView
            } else if let q = questions[safe: currentIndex] {
                questionView(q)
            }
        }
        .onAppear { questionCount = Double(deck.totalCards) }
    }

    // MARK: - Test Configuration

    private var setupView: some View {
        VStack(spacing: 24) {
            headerBar
            Spacer()
            VStack(spacing: 20) {
                Text("Test Settings")
                    .font(.system(size: 22, weight: .heavy))

                Text("\(deck.name ?? "") \u{2014} \(deck.totalCards) cards")
                    .font(.system(size: 14)).foregroundColor(.gray)

                VStack(spacing: 8) {
                    HStack {
                        Text("Questions").font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Text("\(Int(questionCount))")
                            .font(.system(size: 20, weight: .heavy, design: .monospaced))
                            .foregroundColor(Color.accentPurple)
                    }
                    Slider(value: $questionCount,
                           in: Double(min(2, deck.totalCards))...Double(deck.totalCards * 3),
                           step: 1)
                    .tint(Color.accentPurple)
                }
                .padding()
                .background(Color.cardBackground)
                .cornerRadius(12)

                Text("60% choice \u{00B7} 40% type-in \u{00B7} 50% inverted")
                    .font(.system(size: 12)).foregroundColor(.gray)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color.cardBackground)
                    .cornerRadius(10)

                Button {
                    generateQuestions()
                    isConfigured = true
                    Haptics.medium()
                } label: {
                    Label("Start Test (\(Int(questionCount)))", systemImage: "checkmark.circle")
                        .font(.system(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentPurple)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
            }
            .padding(24)
            Spacer()
        }
    }

    // MARK: - Question View

    private func questionView(_ q: TestQuestion) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "xmark"); Text("Exit")
                    }.font(.system(size: 14, weight: .semibold)).foregroundColor(.gray)
                }
                Spacer()
                Text("\(currentIndex + 1)/\(questions.count)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(.gray)
            }
            .padding()

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.cardBorder).frame(height: 4)
                    Rectangle().fill(Color(hex: deck.color ?? "#7c6cf0"))
                        .frame(width: geo.size.width * Double(currentIndex) / Double(questions.count), height: 4)
                }
            }.frame(height: 4).cornerRadius(2).padding(.horizontal)

            ScrollView {
                VStack(spacing: 20) {
                    // Question display
                    VStack(spacing: 10) {
                        HStack(spacing: 6) {
                            if q.inverted {
                                Text("\u{1F504} Inverted").font(.system(size: 10, weight: .bold))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Color.orange.opacity(0.15))
                                    .foregroundColor(.orange)
                                    .cornerRadius(10)
                            }
                            Text(q.mode == .quiz ? "Choice" : "Type")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color.accentPurple.opacity(0.12))
                                .foregroundColor(Color.accentPurple)
                                .cornerRadius(10)
                        }

                        Text(q.question)
                            .font(.system(size: 26, weight: .heavy))
                            .multilineTextAlignment(.center)

                        Button { LanguageService.speak(q.question, lang: q.inverted ? (deck.backLang ?? "ru-RU") : (deck.frontLang ?? "en-US")) } label: {
                            Image(systemName: "speaker.wave.2").foregroundColor(.gray)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .background(Color.cardBackground)
                    .cornerRadius(14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardBorder))

                    if q.mode == .quiz {
                        quizOptions(q)
                    } else {
                        typingInput(q)
                    }
                }
                .padding()
            }
        }
    }

    // MARK: - Multiple Choice Options

    private func quizOptions(_ q: TestQuestion) -> some View {
        VStack(spacing: 10) {
            ForEach(q.options.indices, id: \.self) { i in
                Button {
                    guard !isAnswered else { return }
                    selectedOption = i
                    isAnswered = true
                    let correct = q.options[i] == q.correctAnswer
                    submitAnswer(q: q, correct: correct)
                } label: {
                    HStack(spacing: 10) {
                        Text("\(i + 1)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .frame(width: 26, height: 26)
                            .background(Color.appBackground)
                            .cornerRadius(6)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.cardBorder))
                            .foregroundColor(.gray)

                        Text(q.options[i])
                            .font(.system(size: 15, weight: .medium))

                        Spacer()
                    }
                    .padding(14)
                    .background(optionBackground(q: q, index: i))
                    .foregroundColor(optionForeground(q: q, index: i))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(optionBorder(q: q, index: i), lineWidth: 2)
                    )
                }
                .disabled(isAnswered)
            }
        }
    }

    private func optionBackground(q: TestQuestion, index: Int) -> Color {
        guard isAnswered else { return Color.cardBackground }
        if q.options[index] == q.correctAnswer { return Color.green.opacity(0.12) }
        if index == selectedOption { return Color.red.opacity(0.12) }
        return Color.cardBackground.opacity(0.5)
    }

    private func optionForeground(q: TestQuestion, index: Int) -> Color {
        guard isAnswered else { return .primary }
        if q.options[index] == q.correctAnswer { return .green }
        if index == selectedOption { return .red }
        return .gray
    }

    private func optionBorder(q: TestQuestion, index: Int) -> Color {
        guard isAnswered else { return Color.cardBorder }
        if q.options[index] == q.correctAnswer { return .green }
        if index == selectedOption { return .red }
        return Color.cardBorder.opacity(0.5)
    }

    // MARK: - Typing Input

    private func typingInput(_ q: TestQuestion) -> some View {
        VStack(spacing: 12) {
            TextField("Type your answer...", text: $typedAnswer)
                .font(.system(size: 18))
                .multilineTextAlignment(.center)
                .padding(16)
                .background(typingBg)
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(typingBorder, lineWidth: 2))
                .disabled(typingResult != nil)
                .onSubmit { checkTyping(q) }

            if let res = typingResult {
                if res {
                    Text("\u{2713} Correct!").foregroundColor(.green).font(.system(size: 15, weight: .bold))
                } else {
                    Text("Correct: \(q.correctAnswer)").foregroundColor(.green).font(.system(size: 15, weight: .bold))
                }
            } else {
                Button { checkTyping(q) } label: {
                    Text("Check")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 24).padding(.vertical, 10)
                        .background(Color.accentPurple)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .disabled(typedAnswer.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private var typingBg: Color {
        guard let r = typingResult else { return Color.appBackground }
        return r ? Color.green.opacity(0.1) : Color.red.opacity(0.1)
    }

    private var typingBorder: Color {
        guard let r = typingResult else { return Color.cardBorder }
        return r ? .green : .red
    }

    private func checkTyping(_ q: TestQuestion) {
        guard typingResult == nil else { return }
        let correct = typedAnswer.trimmingCharacters(in: .whitespaces)
            .lowercased() == q.correctAnswer.lowercased()
        typingResult = correct
        submitAnswer(q: q, correct: correct)
    }

    // MARK: - Answer Submission

    private func submitAnswer(q: TestQuestion, correct: Bool) {
        results.total += 1
        if correct {
            results.correct += 1
            Haptics.success()
        } else {
            failedQuestions.append(q)
            Haptics.error()
        }

        if let card = deck.cardsArray.first(where: { $0.id == q.cardId }) {
            card.review(quality: correct ? 4 : 1)
            try? ctx.save()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            selectedOption = nil
            isAnswered = false
            typedAnswer = ""
            typingResult = nil

            if currentIndex + 1 >= questions.count {
                isDone = true
            } else {
                currentIndex += 1
            }
        }
    }

    // MARK: - Question Generation

    private func generateQuestions() {
        let allCards = deck.cardsArray
        let count = Int(questionCount)

        var pool: [CDCard] = []
        while pool.count < count {
            pool.append(contentsOf: allCards.shuffled())
        }
        pool = Array(pool.prefix(count))

        questions = pool.map { card in
            let inverted = Bool.random()
            let mode: TestMode = Double.random(in: 0...1) < 0.6 ? .quiz : .typing

            let others = allCards.filter { $0.id != card.id }.shuffled().prefix(3)
            let correct: String
            let question: String
            var options: [String]

            if inverted {
                correct = card.front ?? ""
                question = card.back ?? ""
                options = [correct] + others.map { $0.front ?? "" }
            } else {
                correct = card.back ?? ""
                question = card.front ?? ""
                options = [correct] + others.map { $0.back ?? "" }
            }
            options.shuffle()

            return TestQuestion(
                cardId: card.id ?? UUID(),
                question: question,
                correctAnswer: correct,
                options: options,
                mode: mode,
                inverted: inverted
            )
        }
    }

    // MARK: - Test Complete

    private var completionView: some View {
        let accuracy = results.total > 0 ? Int(Double(results.correct) / Double(results.total) * 100) : 0
        let gradeColor: Color = accuracy >= 75 ? .green : accuracy >= 50 ? .orange : .red

        return ScrollView {
            VStack(spacing: 16) {
                Text(accuracy >= 75 ? "\u{1F3C6}" : accuracy >= 50 ? "\u{1F4AA}" : "\u{1F4DA}").font(.system(size: 56))
                Text("Test Complete!").font(.system(size: 22, weight: .heavy))
                Text(accuracy >= 75 ? "Excellent!" : accuracy >= 50 ? "Not bad!" : "Keep going!")
                    .font(.system(size: 18, weight: .bold)).foregroundColor(gradeColor)
                Text("\(results.correct)/\(results.total) (\(accuracy)%)")
                    .foregroundColor(.gray)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.cardBorder).frame(height: 6)
                        Rectangle().fill(gradeColor)
                            .frame(width: geo.size.width * Double(accuracy) / 100, height: 6)
                    }.cornerRadius(3)
                }.frame(height: 6).padding(.horizontal, 40)

                if !failedQuestions.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Missed words (\(failedQuestions.count))")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.red)
                        ForEach(failedQuestions.indices, id: \.self) { i in
                            HStack {
                                Text(failedQuestions[i].question).fontWeight(.semibold)
                                Text("\u{2192}").foregroundColor(.gray)
                                Text(failedQuestions[i].correctAnswer).foregroundColor(.gray)
                            }.font(.system(size: 13))
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cardBackground)
                    .cornerRadius(12)
                }

                Button { dismiss() } label: {
                    Label("Back to Deck", systemImage: "arrow.left")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 24).padding(.vertical, 12)
                        .background(Color.accentPurple)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.top, 16)
            }
            .padding()
        }
    }

    private var headerBar: some View {
        HStack {
            Button { dismiss() } label: {
                HStack(spacing: 4) {
                    Image(systemName: "xmark"); Text("Back")
                }.font(.system(size: 14, weight: .semibold)).foregroundColor(.gray)
            }
            Spacer()
        }.padding()
    }
}

// MARK: - Supporting Types

enum TestMode { case quiz, typing }

struct TestQuestion {
    let cardId: UUID
    let question: String
    let correctAnswer: String
    let options: [String]
    let mode: TestMode
    let inverted: Bool
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
