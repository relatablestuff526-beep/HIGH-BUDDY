import SwiftUI

public struct ExploreIntegrationsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    private enum SectionTab: String, CaseIterable, Identifiable {
        case weather = "Weather"
        case wikipedia = "Wikipedia"
        case books = "Books"
        case music = "Music"
        var id: String { rawValue }
    }

    @State private var selectedTab: SectionTab = .wikipedia

    // Weather
    @State private var cityQuery: String = "Seattle"
    @State private var weather: WeatherSnapshot?
    @State private var weatherError: String?
    @State private var isLoadingWeather = false

    // Wikipedia
    @State private var wikiQuery: String = ""
    @State private var wikiSummary: WikiTopicSummary?
    @State private var wikiError: String?
    @State private var isLoadingWiki = false

    // Open Library
    @State private var bookQuery: String = "astronomy"
    @State private var books: [BookRecommendation] = []
    @State private var bookError: String?
    @State private var isLoadingBooks = false

    // iTunes Search
    @State private var musicQuery: String = "ambient lo-fi"
    @State private var tracks: [MusicTrackDiscovery] = []
    @State private var musicError: String?
    @State private var isLoadingMusic = false

    private let weatherClient = OpenMeteoClient()
    private let wikiClient = WikipediaClient()
    private let openLibraryClient = OpenLibraryClient()
    private let itunesClient = ITunesSearchClient()

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !store.settings.allowPublicAPIIntegrations {
                    GlassCard(glowColor: HBTheme.amber) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Public Lookups Paused", systemImage: "wifi.slash")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.amber)
                            Text("You disabled optional public API integrations in Settings -> Privacy. Enable them anytime to explore Open-Meteo, Wikipedia, Open Library, and iTunes Search.")
                                .font(.footnote)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                    }
                } else {
                    Picker("Source", selection: $selectedTab) {
                        ForEach(SectionTab.allCases) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch selectedTab {
                    case .weather: weatherSection
                    case .wikipedia: wikipediaSection
                    case .books: booksSection
                    case .music: musicSection
                    }
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Explore (Free Public APIs)")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Weather (Open-Meteo)

    private var weatherSection: some View {
        VStack(spacing: 14) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Open-Meteo Weather", systemImage: "cloud.sun.fill")
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.cyan)
                    HStack {
                        TextField("Enter a city (e.g., Denver, Tokyo)", text: $cityQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { Task { await loadWeather() } }
                        Button("Check") {
                            Task { await loadWeather() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.cyan)
                    }
                }
            }

            if isLoadingWeather { HBLoadingView("Fetching forecast from Open-Meteo...") }
            if let weatherError { HBErrorBanner(message: weatherError) { Task { await loadWeather() } } }

            if let weather {
                GlassCard(glowColor: HBTheme.cyan) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(weather.locationName)
                                    .font(HBTypography.sectionTitle)
                                Text(weather.conditionDescription)
                                    .font(.subheadline)
                                    .foregroundStyle(HBTheme.cyan)
                            }
                            Spacer()
                            Image(systemName: weather.sfSymbol)
                                .font(.system(size: 36))
                                .foregroundStyle(HBTheme.cyan)
                        }

                        HStack(spacing: 18) {
                            Text(String(format: "%.0f°F / %.0f°C", weather.temperatureFahrenheit, weather.temperatureCelsius))
                                .font(.title2.bold())
                            Spacer()
                            Text("Humidity \(weather.humidityPercent)% • Wind \(Int(weather.windSpeedKmh)) km/h")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }

                        Divider()

                        ForEach(weather.dailyForecast) { day in
                            HStack {
                                Text(day.dateString)
                                    .font(.caption.monospacedDigit())
                                Spacer()
                                Text(String(format: "%.0f°C — %.0f°C", day.minCelsius, day.maxCelsius))
                                    .font(.caption.weight(.semibold))
                            }
                        }

                        Button {
                            onDiscussInChat("The weather in \(weather.locationName) is \(weather.conditionDescription) at \(Int(weather.temperatureFahrenheit))°F. What's a cozy activity or vibe that matches this weather?")
                        } label: {
                            Label("Ask Buddy for a Vibe Matching This Weather", systemImage: "bubble.left.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(HBTheme.emerald)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Wikipedia

    private var wikipediaSection: some View {
        VStack(spacing: 14) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Wikipedia Discovery", systemImage: "globe.americas.fill")
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.violet)
                    HStack {
                        TextField("Search topic (e.g., Bioluminescence)", text: $wikiQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { Task { await loadWikiTopic() } }
                        Button("Look Up") {
                            Task { await loadWikiTopic() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.violet)
                    }

                    PrimaryActionButton("Surprise Me with a Random Article", systemImage: "dice.fill", palette: .auroraViolet) {
                        Task { await loadRandomWiki() }
                    }
                }
            }

            if isLoadingWiki { HBLoadingView("Exploring Wikipedia...") }
            if let wikiError { HBErrorBanner(message: wikiError) { Task { await loadRandomWiki() } } }

            if let wikiSummary {
                GlassCard(glowColor: HBTheme.violet) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(wikiSummary.title)
                                .font(HBTypography.sectionTitle)
                            Spacer()
                            Button {
                                store.toggleFavorite(FavoriteItem(
                                    id: "wiki-\(wikiSummary.id)",
                                    kind: .wikiArticle,
                                    title: wikiSummary.title,
                                    subtitle: wikiSummary.extract
                                ))
                                HapticsManager.shared.selection()
                            } label: {
                                Image(systemName: store.isFavorite(id: "wiki-\(wikiSummary.id)") ? "heart.fill" : "heart")
                                    .foregroundStyle(HBTheme.coral)
                            }
                        }

                        if let desc = wikiSummary.description {
                            Text(desc)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HBTheme.cyan)
                        }

                        Text(wikiSummary.extract)
                            .font(.subheadline)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                        HStack(spacing: 12) {
                            Button {
                                onDiscussInChat("I just read about \"\(wikiSummary.title)\" on Wikipedia: \(wikiSummary.extract.prefix(240)). What's your take on this topic?")
                            } label: {
                                Label("Discuss with Buddy", systemImage: "bubble.left.and.bubble.right.fill")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(HBTheme.violet))
                            }

                            if let url = wikiSummary.pageURL {
                                Button {
                                    openURL(url)
                                } label: {
                                    Label("Read Full Page", systemImage: "safari")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(HBTheme.cyan)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Open Library

    private var booksSection: some View {
        VStack(spacing: 14) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Open Library Book Discovery", systemImage: "books.vertical.fill")
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.emerald)
                    HStack {
                        TextField("Topic or author (e.g., cosmos, sci-fi)", text: $bookQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { Task { await loadBooks() } }
                        Button("Search") {
                            Task { await loadBooks() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.emerald)
                    }
                }
            }

            if isLoadingBooks { HBLoadingView("Browsing Open Library...") }
            if let bookError { HBErrorBanner(message: bookError) { Task { await loadBooks() } } }

            ForEach(books) { book in
                GlassCard(padding: 14) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "book.closed.fill")
                            .font(.title3)
                            .foregroundStyle(HBTheme.emerald)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title)
                                .font(HBTypography.cardTitle)
                            Text("\(book.author)\(book.firstPublishYear.map { " • \($0)" } ?? "")")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                            if let subjects = book.subjectPreview {
                                Text(subjects)
                                    .font(.caption2)
                                    .foregroundStyle(HBTheme.cyan)
                            }
                            Button("Chat about this book") {
                                onDiscussInChat("I spotted the book \"\(book.title)\" by \(book.author) on Open Library. Does that sound like a good read?")
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.violet)
                            .padding(.top, 2)
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    // MARK: - iTunes Search

    private var musicSection: some View {
        VStack(spacing: 14) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("iTunes Music Discovery", systemImage: "music.quarternote.3")
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.purple)
                    HStack {
                        TextField("Mood, artist, or genre", text: $musicQuery)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { Task { await loadMusic() } }
                        Button("Search") {
                            Task { await loadMusic() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.purple)
                    }
                }
            }

            if isLoadingMusic { HBLoadingView("Discovering music metadata...") }
            if let musicError { HBErrorBanner(message: musicError) { Task { await loadMusic() } } }

            ForEach(tracks) { track in
                GlassCard(padding: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "opticaldisc.fill")
                            .font(.title2)
                            .foregroundStyle(HBTheme.purple)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(track.trackName)
                                .font(HBTypography.cardTitle)
                                .lineLimit(1)
                            Text("\(track.artistName) • \(track.collectionName)")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                .lineLimit(1)
                            Text(track.genreName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(HBTheme.cyan)
                        }
                        Spacer()
                        if let url = track.trackViewURL {
                            Button {
                                openURL(url)
                            } label: {
                                Image(systemName: "arrow.up.right.square.fill")
                                    .font(.title3)
                                    .foregroundStyle(HBTheme.violet)
                            }
                            .accessibilityLabel("Open in Apple Music")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func loadWeather() async {
        isLoadingWeather = true
        weatherError = nil
        do {
            weather = try await weatherClient.fetchWeather(forCity: cityQuery)
            store.recordActivity(title: "Weather: \(cityQuery)", category: "Explore", sfSymbol: "cloud.sun.fill")
        } catch {
            weatherError = error.localizedDescription
        }
        isLoadingWeather = false
    }

    private func loadRandomWiki() async {
        isLoadingWiki = true
        wikiError = nil
        do {
            wikiSummary = try await wikiClient.fetchRandomTopic()
            store.recordActivity(title: "Wikipedia Discovery", category: "Explore", sfSymbol: "globe")
        } catch {
            wikiError = error.localizedDescription
        }
        isLoadingWiki = false
    }

    private func loadWikiTopic() async {
        let q = wikiQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            await loadRandomWiki()
            return
        }
        isLoadingWiki = true
        wikiError = nil
        do {
            wikiSummary = try await wikiClient.fetchTopicSummary(title: q)
            store.recordActivity(title: "Wiki: \(q)", category: "Explore", sfSymbol: "globe")
        } catch {
            wikiError = error.localizedDescription
        }
        isLoadingWiki = false
    }

    private func loadBooks() async {
        isLoadingBooks = true
        bookError = nil
        do {
            books = try await openLibraryClient.searchBooks(query: bookQuery)
            if books.isEmpty { bookError = "No books found for \"\(bookQuery)\"." }
        } catch {
            bookError = error.localizedDescription
        }
        isLoadingBooks = false
    }

    private func loadMusic() async {
        isLoadingMusic = true
        musicError = nil
        do {
            tracks = try await itunesClient.searchMusic(term: musicQuery)
            if tracks.isEmpty { musicError = "No tracks found for \"\(musicQuery)\"." }
        } catch {
            musicError = error.localizedDescription
        }
        isLoadingMusic = false
    }
}
