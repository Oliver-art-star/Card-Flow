// LanguageService.swift
// Supported languages for text-to-speech and locale selection

import AVFoundation

struct AppLanguage: Identifiable, Hashable {
    let id: String
    let label: String
    let flag: String
}

enum LanguageService {
    static let all: [AppLanguage] = [
        .init(id: "en-US", label: "English", flag: "\u{1F1EC}\u{1F1E7}"),
        .init(id: "de-DE", label: "Deutsch", flag: "\u{1F1E9}\u{1F1EA}"),
        .init(id: "fr-FR", label: "Fran\u{00E7}ais", flag: "\u{1F1EB}\u{1F1F7}"),
        .init(id: "es-ES", label: "Espa\u{00F1}ol", flag: "\u{1F1EA}\u{1F1F8}"),
        .init(id: "it-IT", label: "Italiano", flag: "\u{1F1EE}\u{1F1F9}"),
        .init(id: "pt-BR", label: "Portugu\u{00EA}s", flag: "\u{1F1E7}\u{1F1F7}"),
        .init(id: "ru-RU", label: "\u{0420}\u{0443}\u{0441}\u{0441}\u{043A}\u{0438}\u{0439}", flag: "\u{1F1F7}\u{1F1FA}"),
        .init(id: "ja-JP", label: "\u{65E5}\u{672C}\u{8A9E}", flag: "\u{1F1EF}\u{1F1F5}"),
        .init(id: "zh-CN", label: "\u{4E2D}\u{6587}", flag: "\u{1F1E8}\u{1F1F3}"),
        .init(id: "ko-KR", label: "\u{D55C}\u{AD6D}\u{C5B4}", flag: "\u{1F1F0}\u{1F1F7}"),
        .init(id: "tr-TR", label: "T\u{00FC}rk\u{00E7}e", flag: "\u{1F1F9}\u{1F1F7}"),
        .init(id: "ar-SA", label: "\u{0627}\u{0644}\u{0639}\u{0631}\u{0628}\u{064A}\u{0629}", flag: "\u{1F1F8}\u{1F1E6}"),
        .init(id: "uk-UA", label: "\u{0423}\u{043A}\u{0440}\u{0430}\u{0457}\u{043D}\u{0441}\u{044C}\u{043A}\u{0430}", flag: "\u{1F1FA}\u{1F1E6}"),
        .init(id: "pl-PL", label: "Polski", flag: "\u{1F1F5}\u{1F1F1}"),
        .init(id: "nl-NL", label: "Nederlands", flag: "\u{1F1F3}\u{1F1F1}"),
        .init(id: "sv-SE", label: "Svenska", flag: "\u{1F1F8}\u{1F1EA}"),
        .init(id: "th-TH", label: "\u{0E44}\u{0E17}\u{0E22}", flag: "\u{1F1F9}\u{1F1ED}"),
        .init(id: "hi-IN", label: "\u{0939}\u{093F}\u{0928}\u{094D}\u{0926}\u{0940}", flag: "\u{1F1EE}\u{1F1F3}"),
    ]

    static func flag(for code: String) -> String {
        all.first { $0.id == code }?.flag ?? "\u{1F310}"
    }

    static func label(for code: String) -> String {
        all.first { $0.id == code }?.label ?? code
    }

    private static let synthesizer = AVSpeechSynthesizer()

    static func speak(_ text: String, lang: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: lang)
        utterance.rate = 0.45
        utterance.pitchMultiplier = 1.0
        synthesizer.speak(utterance)
    }
}
