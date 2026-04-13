// DeckDetailView.swift
// Deck detail screen with card list and study/test action buttons

import SwiftUI
internal import CoreData

struct DeckDetailView: View {
    @Environment(\.managedObjectContext) private var ctx
    @ObservedObject var deck: CDDeck

    @State private var showAddCard = false
    @State private var showImport = false
    @State private var showStudy = false
    @State private var showTest = false
    @State private var showSprint = false
    @State private var editingCard: CDCard?
    @State private var tagFilter = ""
    @State private var showResetAlert = false

    var cards: [CDCard] { deck.cardsArray }

    var filteredCards: [CDCard] {
        if tagFilter.isEmpty { return cards }
        return cards.filter { $0.tagsList.contains(tagFilter) }
    }

    var allTags: [String] {
        Array(Set(cards.flatMap { $0.tagsList })).sorted()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Language pair indicator
                HStack(spacing: 8) {
                    Text("\u{1F50A}")
                    Text(LanguageService.flag(for: deck.frontLang ?? "en-US"))
                    Text(LanguageService.label(for: deck.frontLang ?? "en-US"))
                        .font(.caption).foregroundColor(.gray)
                    Image(systemName: "arrow.right")
                        .font(.caption).foregroundColor(.gray)
                    Text(LanguageService.flag(for: deck.backLang ?? "ru-RU"))
                    Text(LanguageService.label(for: deck.backLang ?? "ru-RU"))
                        .font(.caption).foregroundColor(.gray)
                }
                .padding(.horizontal)

                actionButtons

                if !allTags.isEmpty { tagBar }

                LazyVStack(spacing: 8) {
                    ForEach(filteredCards) { card in
                        CardRow(card: card, deck: deck) {
                            editingCard = card
                        }
                    }
                    .onDelete(perform: deleteCards)
                }

                if cards.isEmpty { emptyCards }
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(deck.name ?? "Deck")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button { showAddCard = true } label: {
                        Label("Add Card", systemImage: "plus")
                    }
                    Button { showImport = true } label: {
                        Label("Import", systemImage: "square.and.arrow.down")
                    }
                    Divider()
                    Button(role: .destructive) { showResetAlert = true } label: {
                        Label("Reset Progress", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showAddCard) { AddCardView(deck: deck) }
        .sheet(isPresented: $showImport) { ImportView(deck: deck) }
        .sheet(item: $editingCard) { card in EditCardView(card: card, deck: deck) }
        .fullScreenCover(isPresented: $showStudy) { FlipStudyView(deck: deck) }
        .fullScreenCover(isPresented: $showTest) { TestView(deck: deck) }
        .fullScreenCover(isPresented: $showSprint) { SprintView(deck: deck) }
        .alert("Reset Progress?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) { resetProgress() }
        } message: {
            Text("All cards will keep their content but scheduling will be cleared.")
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 10) {
            if deck.dueCards > 0 || deck.newCards > 0 {
                Button { showStudy = true; Haptics.medium() } label: {
                    Label("Study", systemImage: "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(hex: deck.color ?? "#7c6cf0"))
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }

            if deck.totalCards >= 2 {
                Button { showTest = true; Haptics.medium() } label: {
                    Label("Test", systemImage: "checkmark.circle")
                        .font(.system(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.cardBackground)
                        .foregroundColor(.primary)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cardBorder))
                }
            }

            if deck.totalCards >= 4 {
                Button { showSprint = true; Haptics.medium() } label: {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 14, weight: .bold))
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .background(Color.cardBackground)
                        .foregroundColor(.yellow)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cardBorder))
                }
            }
        }
    }

    // MARK: - Tag Filter Bar

    private var tagBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                TagChip(label: "All", isActive: tagFilter.isEmpty) { tagFilter = "" }
                ForEach(allTags, id: \.self) { tag in
                    TagChip(label: tag, isActive: tagFilter == tag) {
                        tagFilter = tagFilter == tag ? "" : tag
                    }
                }
            }
        }
    }

    private var emptyCards: some View {
        VStack(spacing: 8) {
            Image(systemName: "plus.rectangle.on.rectangle")
                .font(.largeTitle)
                .foregroundColor(.gray)
            Text("No cards yet")
                .foregroundColor(.gray)
            Button("Add Card") { showAddCard = true }
                .buttonStyle(.borderedProminent)
        }
        .padding(40)
    }

    private func deleteCards(at offsets: IndexSet) {
        for i in offsets {
            ctx.delete(filteredCards[i])
        }
        try? ctx.save()
    }

    private func resetProgress() {
        for card in cards { card.resetProgress() }
        try? ctx.save()
        Haptics.success()
    }
}

// MARK: - Card Row

struct CardRow: View {
    @ObservedObject var card: CDCard
    let deck: CDDeck
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let data = card.imageFrontData, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 36, height: 36)
                    .cornerRadius(6)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(card.front ?? "").fontWeight(.bold).font(.system(size: 14))
                    Text("\u{2192}").font(.caption).foregroundColor(.gray)
                    Text(card.back ?? "").font(.system(size: 13)).foregroundColor(.gray)
                }
                if let ex = card.example, !ex.isEmpty {
                    Text("\"\(ex)\"").font(.system(size: 11)).foregroundColor(.gray).italic()
                }
            }

            Spacer()

            Button {
                LanguageService.speak(card.front ?? "", lang: deck.frontLang ?? "en-US")
                Haptics.light()
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            if card.totalReviews > 0 {
                Text(String(format: "%.0f%%", card.accuracy))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(card.accuracy > 70 ? .green : .orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(card.accuracy > 70 ? Color.green.opacity(0.12) : Color.orange.opacity(0.12))
                    .cornerRadius(4)
            }

            Button { onEdit() } label: {
                Image(systemName: "pencil").font(.caption).foregroundColor(.gray)
            }
        }
        .padding(14)
        .background(Color.cardBackground)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cardBorder, lineWidth: 1))
    }
}

// MARK: - Tag Chip

struct TagChip: View {
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: { action(); Haptics.selection() }) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isActive ? Color.accentPurple : Color.cardBackground)
                .foregroundColor(isActive ? .white : .gray)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.cardBorder, lineWidth: isActive ? 0 : 1))
        }
    }
}
