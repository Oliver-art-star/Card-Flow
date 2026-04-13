// DeckListView.swift
// Primary deck overview with summary statistics and deck grid

import SwiftUI
internal import CoreData

struct DeckListView: View {
    @Environment(\.managedObjectContext) private var ctx
    @FetchRequest(sortDescriptors: [SortDescriptor(\CDDeck.createdAt, order: .reverse)])
    private var decks: FetchedResults<CDDeck>

    @State private var showCreateDeck = false
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statsBar

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(filteredDecks, id: \.self) { deck in
                            NavigationLink(destination: DeckDetailView(deck: deck)) {
                                DeckCard(deck: deck)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if filteredDecks.isEmpty {
                        emptyState
                    }
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("CardFlow")
            .searchable(text: $searchText, prompt: "Search decks...")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showCreateDeck = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showCreateDeck) {
                CreateDeckView()
            }
        }
    }

    private var filteredDecks: [CDDeck] {
        if searchText.isEmpty { return Array(decks) }
        return decks.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchText) }
    }

    private var statsBar: some View {
        let totalCards = decks.reduce(0) { $0 + $1.totalCards }
        let totalDue = decks.reduce(0) { $0 + $1.dueCards }
        let totalNew = decks.reduce(0) { $0 + $1.newCards }

        return HStack(spacing: 12) {
            StatBox(value: "\(totalCards)", label: "Cards", color: .purple)
            StatBox(value: "\(totalDue)", label: "Due", color: .orange)
            StatBox(value: "\(totalNew)", label: "New", color: .blue)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "rectangle.stack.badge.plus")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            Text("No decks yet")
                .font(.headline)
                .foregroundColor(.gray)
            Text("Tap + to create your first deck")
                .font(.caption)
                .foregroundColor(.gray.opacity(0.7))
        }
        .padding(60)
    }
}

// MARK: - Stat Box

struct StatBox: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .monospaced))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.cardBackground)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.cardBorder, lineWidth: 1))
    }
}

// MARK: - Deck Card

struct DeckCard: View {
    @ObservedObject var deck: CDDeck

    var deckColor: Color { Color(hex: deck.color ?? "#7c6cf0") }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle()
                .fill(deckColor)
                .frame(height: 3)
                .cornerRadius(2)

            HStack(spacing: 4) {
                Text(LanguageService.flag(for: deck.frontLang ?? "en-US"))
                Text("\u{2192}")
                    .font(.caption2)
                    .foregroundColor(.gray)
                Text(LanguageService.flag(for: deck.backLang ?? "ru-RU"))
            }
            .font(.caption)

            Text(deck.name ?? "Untitled")
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.primary)
                .lineLimit(2)

            HStack(spacing: 8) {
                Label("\(deck.totalCards)", systemImage: "rectangle.stack")
                if deck.dueCards > 0 {
                    Label("\(deck.dueCards)", systemImage: "clock")
                        .foregroundColor(.orange)
                }
                if deck.newCards > 0 {
                    Label("\(deck.newCards)", systemImage: "sparkles")
                        .foregroundColor(.blue)
                }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.gray)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBackground)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardBorder, lineWidth: 1))
    }
}
