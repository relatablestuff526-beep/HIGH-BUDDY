import Foundation

/// Shared App Group container helpers compiled into both HighBuddy and HighBuddyWidgets.
public enum SharedAppGroup {
    public static let suiteName = "group.com.highbuddy.app"

    public static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    public enum Keys {
        public static let companionName = "hb_widget_companion_name"
        public static let personalityName = "hb_widget_personality_name"
        public static let dailyQuestion = "hb_widget_daily_question"
        public static let featuredFact = "hb_widget_featured_fact"
        public static let lastActiveMood = "hb_widget_last_mood"
    }

    public static func syncWidgetSnapshot(
        companionName: String,
        personalityName: String,
        mood: String,
        dailyQuestion: String,
        featuredFact: String
    ) {
        let store = defaults
        store.set(companionName, forKey: Keys.companionName)
        store.set(personalityName, forKey: Keys.personalityName)
        store.set(mood, forKey: Keys.lastActiveMood)
        store.set(dailyQuestion, forKey: Keys.dailyQuestion)
        store.set(featuredFact, forKey: Keys.featuredFact)
    }

    public static func readCompanionName() -> String {
        defaults.string(forKey: Keys.companionName) ?? "Buddy"
    }

    public static func readPersonalityName() -> String {
        defaults.string(forKey: Keys.personalityName) ?? "The Buddy"
    }

    public static func readDailyQuestion() -> String {
        defaults.string(forKey: Keys.dailyQuestion) ??
        "If clouds had flavors based on their shape, what would a thunderstorm taste like?"
    }

    public static func readFeaturedFact() -> String {
        defaults.string(forKey: Keys.featuredFact) ??
        "Octopuses have three hearts, blue copper-based blood, and two-thirds of their neurons in their arms."
    }
}
