// CreateDeckView.swift
// Modal form for creating a new deck with name, color, and language configuration

import SwiftUI
internal import CoreData

struct CreateDeckView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var desc = ""
    @State private var color = "#7c6cf0"
    @State private var frontLang = "en-US"
    @State private var backLang = "ru-RU"

    let colors = ["#7c6cf0", "#f070c0", "#f0a030", "#2dd4a0", "#50a0f0", "#a855f7", "#f06060", "#14b8a6"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Deck Info") {
                    TextField("Name", text: $name)
                    TextField("Description (optional)", text: $desc)
                }

                Section("Color") {
                    HStack(spacing: 10) {
                        ForEach(colors, id: \.self) { c in
                            Circle()
                                .fill(Color(hex: c))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle().stroke(Color.primary, lineWidth: color == c ? 3 : 0)
                                )
                                .onTapGesture { color = c; Haptics.selection() }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Pronunciation") {
                    Picker("Front language", selection: $frontLang) {
                        ForEach(LanguageService.all) { lang in
                            Text("\(lang.flag) \(lang.label)").tag(lang.id)
                        }
                    }

                    Picker("Back language", selection: $backLang) {
                        ForEach(LanguageService.all) { lang in
                            Text("\(lang.flag) \(lang.label)").tag(lang.id)
                        }
                    }
                }
            }
            .navigationTitle("New Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createDeck() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func createDeck() {
        let deck = CDDeck(context: ctx)
        deck.id = UUID()
        deck.name = name.trimmingCharacters(in: .whitespaces)
        deck.desc_ = desc
        deck.color = color
        deck.frontLang = frontLang
        deck.backLang = backLang
        deck.createdAt = Date()
        try? ctx.save()
        Haptics.success()
        dismiss()
    }
}
