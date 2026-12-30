import Foundation

public enum AmbientSoundscape: String, CaseIterable, Codable, Identifiable, Sendable {
    case rain = "Rain"
    case ocean = "Ocean Waves"
    case wind = "Night Wind"
    case whiteNoise = "Soft White Noise"
    case nature = "Forest Breeze"

    public var id: String { rawValue }

    public var subtitle: String {
        switch self {
        case .rain: return "Gentle rainfall on glass"
        case .ocean: return "Slow rhythmic shoreline swells"
        case .wind: return "Warm breeze through tall pines"
        case .whiteNoise: return "Softly filtered calming static"
        case .nature: return "Earthy twilight resonance & breeze"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .rain: return "cloud.rain.fill"
        case .ocean: return "water.waves"
        case .wind: return "wind"
        case .whiteNoise: return "waveform.circle.fill"
        case .nature: return "leaf.fill"
        }
    }
}

public enum AmbientVisualTheme: String, CaseIterable, Codable, Identifiable, Sendable {
    case auroraDrift = "Aurora Drift"
    case deepOcean = "Deep Ocean"
    case starlightCalm = "Starlight Calm"
    case forestMist = "Forest Mist"

    public var id: String { rawValue }
}

public enum ExternalMusicService: String, CaseIterable, Identifiable, Sendable {
    case appleMusic = "Apple Music"
    case spotify = "Spotify"
    case youtubeMusic = "YouTube Music"

    public var id: String { rawValue }

    public var appURL: URL? {
        switch self {
        case .appleMusic: return URL(string: "music://")
        case .spotify: return URL(string: "spotify://")
        case .youtubeMusic: return URL(string: "youtubemusic://")
        }
    }

    public var fallbackWebURL: URL {
        switch self {
        case .appleMusic: return URL(string: "https://music.apple.com")!
        case .spotify: return URL(string: "https://open.spotify.com")!
        case .youtubeMusic: return URL(string: "https://music.youtube.com")!
        }
    }

    public var sfSymbol: String {
        switch self {
        case .appleMusic: return "music.note"
        case .spotify: return "dot.radiowaves.left.and.right"
        case .youtubeMusic: return "play.circle.fill"
        }
    }
}
