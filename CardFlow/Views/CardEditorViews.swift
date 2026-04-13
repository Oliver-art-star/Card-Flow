// CardEditorViews.swift
// Views for creating, editing, and bulk-importing flashcards

import SwiftUI
import PhotosUI
internal import CoreData

// MARK: - Add Card

struct AddCardView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var deck: CDDeck

    @State private var front = ""
    @State private var back = ""
    @State private var hint = ""
    @State private var example = ""
    @State private var difficulty = ""
    @State private var tagText = ""
    @State private var tags: [String] = []
    @State private var frontImage: UIImage?
    @State private var backImage: UIImage?
    @State private var showFrontPicker = false
    @State private var showBackPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Content") {
                    TextField("Front (word)", text: $front)
                    TextField("Back (translation)", text: $back)
                    TextField("Example sentence", text: $example)
                    TextField("Hint", text: $hint)
                }

                Section("Metadata") {
                    Picker("Difficulty", selection: $difficulty) {
                        Text("\u{2014}").tag("")
                        ForEach(["A1","A2","B1","B2","C1","C2"], id: \.self) { Text($0).tag($0) }
                    }

                    HStack {
                        TextField("Add tag...", text: $tagText)
                        Button("Add") {
                            let t = tagText.trimmingCharacters(in: .whitespaces)
                            if !t.isEmpty && !tags.contains(t) { tags.append(t) }
                            tagText = ""
                        }
                        .disabled(tagText.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    if !tags.isEmpty {
                        FlowLayout(tags: tags) { tag in
                            HStack(spacing: 4) {
                                Text(tag).font(.caption)
                                Button { tags.removeAll { $0 == tag } } label: {
                                    Image(systemName: "xmark").font(.system(size: 9))
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.accentPurple.opacity(0.2))
                            .cornerRadius(6)
                        }
                    }
                }

                Section("Images") {
                    imageRow(label: "Front image", image: $frontImage, showPicker: $showFrontPicker)
                    imageRow(label: "Back image", image: $backImage, showPicker: $showBackPicker)
                }
            }
            .navigationTitle("New Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addCard() }
                        .disabled(front.trimmingCharacters(in: .whitespaces).isEmpty || back.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showFrontPicker) { ImagePicker(image: $frontImage) }
            .sheet(isPresented: $showBackPicker) { ImagePicker(image: $backImage) }
        }
    }

    private func imageRow(label: String, image: Binding<UIImage?>, showPicker: Binding<Bool>) -> some View {
        HStack {
            Text(label)
            Spacer()
            if let img = image.wrappedValue {
                Image(uiImage: img)
                    .resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50).cornerRadius(8)
                Button("Remove") { image.wrappedValue = nil }
                    .font(.caption).foregroundColor(.red)
            } else {
                Button("Upload") { showPicker.wrappedValue = true }
            }
        }
    }

    private func addCard() {
        let card = CDCard(context: ctx)
        card.id = UUID()
        card.front = front.trimmingCharacters(in: .whitespaces)
        card.back = back.trimmingCharacters(in: .whitespaces)
        card.hint = hint
        card.example = example
        card.difficulty = difficulty
        card.tags = tags.isEmpty ? nil : (try? JSONEncoder().encode(tags)).flatMap { String(data: $0, encoding: .utf8) }
        card.imageFrontData = frontImage?.jpegData(compressionQuality: 0.7)
        card.imageBackData = backImage?.jpegData(compressionQuality: 0.7)
        card.easiness = 2.5
        card.interval = 0
        card.repetitions = 0
        card.nextReview = Date()
        card.totalReviews = 0
        card.correctCount = 0
        card.createdAt = Date()
        card.deck = deck
        try? ctx.save()
        Haptics.success()
        dismiss()
    }
}

// MARK: - Edit Card

struct EditCardView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var card: CDCard
    let deck: CDDeck

    @State private var front = ""
    @State private var back = ""
    @State private var hint = ""
    @State private var example = ""
    @State private var difficulty = ""
    @State private var tags: [String] = []
    @State private var tagText = ""
    @State private var frontImage: UIImage?
    @State private var backImage: UIImage?
    @State private var showFrontPicker = false
    @State private var showBackPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Content") {
                    TextField("Front", text: $front)
                    TextField("Back", text: $back)
                    TextField("Example", text: $example)
                    TextField("Hint", text: $hint)
                }
                Section("Metadata") {
                    Picker("Difficulty", selection: $difficulty) {
                        Text("\u{2014}").tag("")
                        ForEach(["A1","A2","B1","B2","C1","C2"], id: \.self) { Text($0).tag($0) }
                    }
                }
                Section("Images") {
                    imageRow(label: "Front", image: $frontImage, showPicker: $showFrontPicker)
                    imageRow(label: "Back", image: $backImage, showPicker: $showBackPicker)
                }
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveCard() }.fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showFrontPicker) { ImagePicker(image: $frontImage) }
            .sheet(isPresented: $showBackPicker) { ImagePicker(image: $backImage) }
            .onAppear {
                front = card.front ?? ""
                back = card.back ?? ""
                hint = card.hint ?? ""
                example = card.example ?? ""
                difficulty = card.difficulty ?? ""
                tags = card.tagsList
                if let d = card.imageFrontData { frontImage = UIImage(data: d) }
                if let d = card.imageBackData { backImage = UIImage(data: d) }
            }
        }
    }

    private func imageRow(label: String, image: Binding<UIImage?>, showPicker: Binding<Bool>) -> some View {
        HStack {
            Text(label)
            Spacer()
            if let img = image.wrappedValue {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50).cornerRadius(8)
                Button("Remove") { image.wrappedValue = nil }.font(.caption).foregroundColor(.red)
            } else {
                Button("Upload") { showPicker.wrappedValue = true }
            }
        }
    }

    private func saveCard() {
        card.front = front
        card.back = back
        card.hint = hint
        card.example = example
        card.difficulty = difficulty
        card.tags = tags.isEmpty ? nil : (try? JSONEncoder().encode(tags)).flatMap { String(data: $0, encoding: .utf8) }
        card.imageFrontData = frontImage?.jpegData(compressionQuality: 0.7)
        card.imageBackData = backImage?.jpegData(compressionQuality: 0.7)
        try? ctx.save()
        Haptics.success()
        dismiss()
    }
}

// MARK: - Bulk Import

struct ImportView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var deck: CDDeck

    @State private var text = ""
    @State private var imported = 0
    @State private var showResult = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Paste cards in format: **word;translation** (one per line)")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextEditor(text: $text)
                    .font(.system(.body, design: .monospaced))
                    .frame(minHeight: 200)
                    .scrollContentBackground(.hidden)
                    .background(Color.cardBackground)
                    .cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cardBorder))
            }
            .padding()
            .navigationTitle("Import Cards")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") { importCards() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .fontWeight(.bold)
                }
            }
            .alert("Imported \(imported) cards", isPresented: $showResult) {
                Button("OK") { dismiss() }
            }
        }
    }

    private func importCards() {
        var count = 0
        for line in text.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, trimmed.contains(";") else { continue }
            let parts = trimmed.components(separatedBy: ";")
            guard parts.count >= 2 else { continue }

            let card = CDCard(context: ctx)
            card.id = UUID()
            card.front = parts[0].trimmingCharacters(in: .whitespaces)
            card.back = parts[1].trimmingCharacters(in: .whitespaces)
            card.easiness = 2.5
            card.nextReview = Date()
            card.createdAt = Date()
            card.deck = deck
            count += 1
        }
        try? ctx.save()
        imported = count
        showResult = true
        Haptics.success()
    }
}

// MARK: - Image Picker

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                parent.image = img
            }
            picker.dismiss(animated: true)
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout<T: Hashable, Content: View>: View {
    let tags: [T]
    let content: (T) -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                content(tag)
            }
        }
    }
}
