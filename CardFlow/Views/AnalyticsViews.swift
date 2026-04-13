// AnalyticsViews.swift
// Statistics dashboard, achievements gallery, and settings screen

import SwiftUI
internal import CoreData

// MARK: - Analytics View

struct AnalyticsView: View {
    @FetchRequest(sortDescriptors: []) private var cards: FetchedResults<CDCard>
    @FetchRequest(sortDescriptors: [SortDescriptor(\CDReviewLog.reviewedAt, order: .reverse)])
    private var logs: FetchedResults<CDReviewLog>

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    overallStats
                    hardestWords
                    forecastSection
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("Analytics")
        }
    }

    private var overallStats: some View {
        let total = cards.count
        let reviewed = cards.filter { $0.totalReviews > 0 }.count
        let avgAccuracy: Double = {
            let reviewed = cards.filter { $0.totalReviews > 0 }
            guard !reviewed.isEmpty else { return 0 }
            return reviewed.reduce(0.0) { $0 + $1.accuracy } / Double(reviewed.count)
        }()

        return VStack(alignment: .leading, spacing: 12) {
            Text("Overview").font(.system(size: 14, weight: .bold)).foregroundColor(.gray)
            HStack(spacing: 12) {
                StatBox(value: "\(total)", label: "Total Cards", color: .purple)
                StatBox(value: "\(reviewed)", label: "Reviewed", color: .green)
                StatBox(value: String(format: "%.0f%%", avgAccuracy), label: "Avg Accuracy", color: avgAccuracy > 70 ? .green : .orange)
            }
        }
    }

    private var hardestWords: some View {
        let hard = cards
            .filter { $0.totalReviews >= 3 }
            .sorted { $0.accuracy < $1.accuracy }
            .prefix(10)

        return Group {
            if !hard.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Hardest Words").font(.system(size: 14, weight: .bold)).foregroundColor(.red)
                    ForEach(Array(hard), id: \.self) { card in
                        HStack {
                            Text(card.front ?? "").fontWeight(.semibold).font(.system(size: 13))
                            Text("\u{2192}").foregroundColor(.gray).font(.caption)
                            Text(card.back ?? "").foregroundColor(.gray).font(.system(size: 13))
                            Spacer()
                            Text(String(format: "%.0f%%", card.accuracy))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.red)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding()
                .background(Color.cardBackground)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardBorder))
            }
        }
    }

    private var forecastSection: some View {
        let forecast: [(String, Int)] = (0..<7).map { i in
            let date = Calendar.current.date(byAdding: .day, value: i, to: Date())!
            let dayEnd = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: date)!
            let count: Int
            if i == 0 {
                count = cards.filter { ($0.nextReview ?? .distantFuture) <= dayEnd }.count
            } else {
                let dayStart = Calendar.current.startOfDay(for: date)
                count = cards.filter {
                    let nr = $0.nextReview ?? .distantFuture
                    return nr > dayStart && nr <= dayEnd
                }.count
            }
            let df = DateFormatter(); df.dateFormat = "EEE"
            return (df.string(from: date), count)
        }

        return VStack(alignment: .leading, spacing: 10) {
            Text("7-Day Forecast").font(.system(size: 14, weight: .bold)).foregroundColor(.gray)
            HStack(spacing: 0) {
                ForEach(forecast.indices, id: \.self) { i in
                    VStack(spacing: 4) {
                        Text("\(forecast[i].1)")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .foregroundColor(i == 0 ? Color.accentPurple : .gray)
                        Text(forecast[i].0)
                            .font(.system(size: 10))
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
        .background(Color.cardBackground)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardBorder))
    }
}

// MARK: - Achievements View

struct AchievementsView: View {
    @FetchRequest(sortDescriptors: []) private var cards: FetchedResults<CDCard>
    @FetchRequest(sortDescriptors: []) private var stats: FetchedResults<CDUserStats>

    private var earnedIds: Set<String> {
        guard let raw = stats.first?.achievements,
              let data = raw.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return Set(arr)
    }

    private var totalReviews: Int {
        cards.reduce(0) { $0 + Int($1.totalReviews) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(AchievementService.all) { ach in
                        let unlocked = isUnlocked(ach)
                        VStack(spacing: 8) {
                            Text(unlocked ? ach.icon : "\u{1F512}")
                                .font(.system(size: 32))
                                .opacity(unlocked ? 1.0 : 0.5)
                            Text(ach.name)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(unlocked ? .primary : .gray)
                                .multilineTextAlignment(.center)
                            Text(ach.desc)
                                .font(.system(size: 11))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(Color.cardBackground)
                        .opacity(unlocked ? 1.0 : 0.6)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(unlocked ? Color.accentPurple : Color.cardBorder))
                    }
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("Achievements")
        }
    }

    private func isUnlocked(_ ach: Achievement) -> Bool {
        if earnedIds.contains(ach.id) { return true }
        let streak = Int(stats.first?.currentStreak ?? 0)
        let level = stats.first?.level ?? 0
        let totalCards = cards.count
        switch ach.id {
        case "first_review":  return totalReviews >= 1
        case "reviews_100":   return totalReviews >= 100
        case "reviews_500":   return totalReviews >= 500
        case "reviews_1000":  return totalReviews >= 1000
        case "streak_3":      return streak >= 3
        case "streak_7":      return streak >= 7
        case "streak_30":     return streak >= 30
        case "level_5":       return level >= 5
        case "level_10":      return level >= 10
        case "cards_50":      return totalCards >= 50
        default:              return false
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    Picker("Theme", selection: $appColorScheme) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                }

                Section("Data") {
                    Label("Export All Decks", systemImage: "square.and.arrow.up")
                    Label("Import Deck", systemImage: "square.and.arrow.down")
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("4.0").foregroundColor(.gray)
                    }
                    HStack {
                        Text("Engine")
                        Spacer()
                        Text("SM-2").foregroundColor(.gray)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
