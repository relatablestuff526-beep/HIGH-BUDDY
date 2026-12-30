import Foundation

/// Dedicated local entertainment engine routing chat requests for jokes, facts, riddles, questions, and prompts.
public struct EntertainmentContentEngine: Sendable {
    public init() {}

    public func matchEntertainmentIntent(for input: String, personality: CompanionPersonality) -> AIGenerationResult? {
        let lower = input.lowercased()

        if lower.contains("joke") || lower.contains("make me laugh") || lower.contains("funny") {
            let joke = Self.jokes.randomElement() ?? Self.jokes[0]
            let prefix = personality.humor > 0.75 ? "Alright, buckle in for this one:\n\n" : "Here's one for you:\n\n"
            return AIGenerationResult(
                text: prefix + joke + "\n\nWant another one, or should we pivot to an absurd Would You Rather?",
                source: .entertainmentEngine,
                suggestedMood: .happy
            )
        }

        if lower.contains("weird fact") || lower.contains("fun fact") || lower.contains("tell me a fact") || lower.contains("random fact") {
            let fact = WeirdFactsCatalog.all.randomElement() ?? WeirdFactsCatalog.all[0]
            return AIGenerationResult(
                text: "[\(fact.category.rawValue)] \(fact.headline)\n\n\(fact.detail)\n\n\(fact.discussionHook)",
                source: .entertainmentEngine,
                suggestedMood: .curious
            )
        }

        if lower.contains("riddle") {
            let riddle = GameLogicEngines.riddles.randomElement() ?? GameLogicEngines.riddles[0]
            return AIGenerationResult(
                text: "Ooh, riddle time:\n\n\"\(riddle.question)\"\n\nTake a guess — or say 'hint' and I'll drop a clue! (You can also play the full Riddles mode in Entertainment.)",
                source: .entertainmentEngine,
                suggestedMood: .curious
            )
        }

        if lower.contains("would you rather") {
            let wyr = Self.wouldYouRatherPool.randomElement() ?? Self.wouldYouRatherPool[0]
            return AIGenerationResult(
                text: "Would you rather:\nA) \(wyr.optionA)\n\nor\n\nB) \(wyr.optionB)\n\nTell me your pick and defend it!",
                source: .entertainmentEngine,
                suggestedMood: .happy
            )
        }

        if lower.contains("random question") || lower.contains("ask me something") || lower.contains("bored") || lower.contains("topic") {
            let q = Self.randomQuestions.randomElement() ?? Self.randomQuestions[0]
            return AIGenerationResult(
                text: "Here's a fun one (\(q.category.rawValue)):\n\n\(q.prompt)\n\n\(q.followUp)",
                source: .entertainmentEngine,
                suggestedMood: .curious
            )
        }

        if lower.contains("story") && (lower.contains("tell me") || lower.contains("start") || lower.contains("short")) {
            let opener = Self.miniStoryOpeners.randomElement() ?? Self.miniStoryOpeners[0]
            return AIGenerationResult(
                text: opener + "\n\nWhat do you do next? (Or jump into the Entertainment tab for full branching Interactive Stories!)",
                source: .entertainmentEngine,
                suggestedMood: .curious
            )
        }

        return nil
    }

    public static let jokes: [String] = [
        "Why don't scientists trust atoms anymore? Because they literally make up everything.",
        "I told my houseplant a secret about gravity. It was deeply grounded, though a little rooted in place.",
        "Why did the astronaut break up with their calendar? They just needed a little more space.",
        "What do you call a sleeping dinosaur? A dino-snore. (Yes, I'm proud of that one.)",
        "Parallel lines have so much in common. It's genuinely a shame they'll never meet.",
        "Why do octopuses never lose at rock-paper-scissors? Because they're always well-armed.",
        "What's orange and sounds like a parrot? A carrot.",
        "My brain at 2 AM: 'Remember that cool cloud from 2016?' Me: 'Yes, actually, it looked like a golden retriever.'"
    ]

    public static let miniStoryOpeners: [String] = [
        "It's 11:47 PM and a tiny glowing paper crane taps politely against your window. When you open the latch, it hops onto your desk and unfolds itself into a hand-drawn map of your neighborhood — except there's a café drawn where an empty park bench should be.",
        "You find an old brass elevator button labeled 'Floor 0.5' inside a thrift-store coat pocket. The moment you press it in the air, the hallway lights hum warmly and a floating library cart drifts past carrying a mug of hot cocoa with your name on it.",
        "Your toaster suddenly beeps in Morse code — and it's not asking for bread. It's giving you the exact coordinates to a hidden rooftop telescope where Saturn's rings look close enough to touch."
    ]

    public static let randomQuestions: [RandomQuestion] = [
        RandomQuestion(id: "q1", category: .strange, prompt: "If every sound had a visible color floating in the air, which everyday sound would look the coolest?", followUp: "I'm voting for rain on a car roof being deep electric cyan."),
        RandomQuestion(id: "q2", category: .funnyHypotheticals, prompt: "If pigeons suddenly elected a global mayor, what would their very first ridiculous law be?", followUp: "Mandatory crumb tax on every park bench seems guaranteed."),
        RandomQuestion(id: "q3", category: .philosophical, prompt: "If you could relive one completely ordinary afternoon from your life with zero changes, which one would you pick?", followUp: "Sometimes the quietest afternoons hold the warmest memories."),
        RandomQuestion(id: "q4", category: .imaginative, prompt: "You get to design a floating island café in the clouds. What's on the menu and what music plays softly?", followUp: "Bonus points if there's a hammock overlooking a sunset."),
        RandomQuestion(id: "q5", category: .science, prompt: "If you could safely shrink down to the size of a tardigrade for ten minutes, where would you explore?", followUp: "A single drop of moss water would look like an alien jungle."),
        RandomQuestion(id: "q6", category: .personalReflection, prompt: "What's a tiny everyday ritual that quietly makes your whole day 20% better?", followUp: "The little anchors matter way more than people think."),
        RandomQuestion(id: "q7", category: .strange, prompt: "If your shadow got one hour off-duty every Tuesday, what hobby would it pick up?", followUp: "Probably interpretive jazz dancing under streetlamps."),
        RandomQuestion(id: "q8", category: .funnyHypotheticals, prompt: "Would you rather have a personal narrator who whispers dramatic nature-documentary commentary, or upbeat elevator music whenever you enter a room?", followUp: "Imagine grabbing a snack while someone whispers 'And here, the nocturnal snacker approaches the fridge.'"),
        RandomQuestion(id: "q9", category: .philosophical, prompt: "Do you think curiosity is something we learn, or something we simply remember not to unlearn?", followUp: "Kids ask 300 questions a day — maybe they're onto something."),
        RandomQuestion(id: "q10", category: .imaginative, prompt: "If you could teleport a comfy couch anywhere on Earth for one peaceful hour, where are we dropping it?", followUp: "Bioluminescent beach at midnight is tough to beat."),
        RandomQuestion(id: "q11", category: .science, prompt: "Since light takes time to travel, looking up at the night sky is literally looking back in time. Which star or planet would you love to visit in real time?", followUp: "Saturn's moon Titan has liquid methane lakes and soft orange skies!"),
        RandomQuestion(id: "q12", category: .personalReflection, prompt: "What's something you used to overthink that you've learned to laugh about now?", followUp: "Growth usually sneaks up quietly like that."),
        RandomQuestion(id: "q13", category: .strange, prompt: "If clouds had flavors based on their shape, what would a giant summer cumulonimbus taste like?", followUp: "Hopefully toasted marshmallow and lime seltzer, not static electricity."),
        RandomQuestion(id: "q14", category: .funnyHypotheticals, prompt: "Every time you snap your fingers, one mildly inconvenient thing disappears, like wet socks or tangled cables. Which inconvenience do you banish forever?", followUp: "USB plugs needing three tries to fit is my number one pick."),
        RandomQuestion(id: "q15", category: .imaginative, prompt: "A friendly time traveler hands you a postcard from the year 2150. What's the one weird everyday object pictured on the front?", followUp: "I'm hoping for anti-gravity beanbag chairs."),
        RandomQuestion(id: "q16", category: .philosophical, prompt: "If a tree falls in a forest and nobody hears it, does it still appreciate the quiet?", followUp: "Honestly, sounds like a great afternoon for the forest."),
        RandomQuestion(id: "q17", category: .science, prompt: "Trees actually share nutrients and chemical warnings underground through fungal networks. What do you think an ancient oak tells a sapling?", followUp: "'Lean toward the morning sun and watch out for ambitious squirrels.'"),
        RandomQuestion(id: "q18", category: .personalReflection, prompt: "What song, movie, or place instantly feels like a warm blanket to you?", followUp: "Comfort classics are practically emotional time machines.")
    ]

    public static let wouldYouRatherPool: [WouldYouRatherPrompt] = [
        WouldYouRatherPrompt(id: "wyr1", category: .absurd, absurdityLevel: 4, optionA: "Have every sneeze sound like a gentle harp chord", optionB: "Leave glowing neon footprints for 5 seconds wherever you walk", buddyReactionA: "Imagine catching a cold and accidentally performing a full symphony.", buddyReactionB: "Late-night kitchen snack runs would look like a sci-fi movie."),
        WouldYouRatherPrompt(id: "wyr2", category: .chill, absurdityLevel: 1, optionA: "Have a cozy rainy-day window view whenever you want", optionB: "Have a private stargazing rooftop with zero light pollution", buddyReactionA: "Elite cozy vibes — instant lo-fi playlist energy.", buddyReactionB: "Watching the Milky Way from a beanbag? Unbeatable."),
        WouldYouRatherPrompt(id: "wyr3", category: .sciFi, absurdityLevel: 3, optionA: "Speak fluently with octopuses and dolphins", optionB: "Understand what houseplants are thinking", buddyReactionA: "Octopuses definitely have wild ocean gossip.", buddyReactionB: "Your fern would mostly say 'water me' and 'nice sunbeam today.'"),
        WouldYouRatherPrompt(id: "wyr4", category: .everyday, absurdityLevel: 2, optionA: "Always find the exact snack you're craving already in the fridge", optionB: "Always hit every green light and never wait in a line", buddyReactionA: "Infinite midnight snack magic is dangerously powerful.", buddyReactionB: "Think of how many hours of life you'd get back!"),
        WouldYouRatherPrompt(id: "wyr5", category: .wild, absurdityLevel: 5, optionA: "Pilot a slow, luxurious blimp shaped like a whale", optionB: "Live in a transparent underwater glass dome for a month", buddyReactionA: "Cruising over mountain ranges at 25 mph in a sky whale sounds legendary.", buddyReactionB: "Falling asleep while glowing jellyfish drift past the ceiling? Sign me up."),
        WouldYouRatherPrompt(id: "wyr6", category: .absurd, absurdityLevel: 5, optionA: "Have a tiny personal raincloud that only waters your plants", optionB: "Have a pocket-sized black hole that safely eats your laundry pile and returns it folded", buddyReactionA: "A pet cumulus cloud would be the cutest roommate ever.", buddyReactionB: "Never folding fitted sheets again is peak physics."),
        WouldYouRatherPrompt(id: "wyr7", category: .chill, absurdityLevel: 2, optionA: "Be able to pause time for 30 minutes just to take naps or read", optionB: "Be able to replay your favorite song and feel the first-listen chills every time", buddyReactionA: "Guilt-free bonus chill hours every single day.", buddyReactionB: "Reliving first-listen goosebumps on demand is pure musical alchemy."),
        WouldYouRatherPrompt(id: "wyr8", category: .sciFi, absurdityLevel: 4, optionA: "Explore the moons of Jupiter in a cozy zero-gravity lounge", optionB: "Travel back 100 million years in an invisible observation bubble to watch dinosaurs", buddyReactionA: "Coffee floating in tiny spheres while Europa rises outside the window!", buddyReactionB: "Basically the ultimate nature documentary with zero risk of getting stepped on.")
    ]

    public static let randomThoughts: [String] = [
        "Every book is really just a remix of 26 tiny shapes arranged to make your brain hallucinate entire worlds.",
        "Your brain named itself, and then got impressed with how clever it is.",
        "Right now, Voyager 1 is over 15 billion miles away, still carrying a Golden Record of whale songs and Chuck Berry into interstellar space.",
        "Technically, a straw has one continuous tunnel — which makes it topologically identical to a coffee mug.",
        "If you think about it, sleep is just a free nightly software update where your brain invents surreal indie movies.",
        "Every atom of iron in your blood was forged inside an ancient star that went supernova billions of years before Earth existed.",
        "Somewhere on Earth right now, it's golden hour and somebody is seeing the best sunset of their month.",
        "Lobsters and crabs probably think fish are flying.",
        "Music is literally wiggly air that somehow makes humans feel nostalgia, joy, and goosebumps.",
        "Libraries are one of the coolest inventions in human history: buildings full of free imagination anyone can borrow."
    ]

    public static let conversationStarters: [String] = [
        "Tell me a weird fact about space or ocean life",
        "Let's play a quick Would You Rather",
        "What's a wild thought experiment we can unpack?",
        "Make me laugh with a clean joke or absurd scenario",
        "Help me unwind — I want a calm, chill chat",
        "Start a short imaginative mini-story with me",
        "Ask me a strange question I've never thought about",
        "Give me a cozy late-night conversation topic"
    ]

    /// Procedurally generates fresh Would You Rather combinations offline for endless variety.
    public static func generateProceduralWouldYouRather(absurdity: Int) -> WouldYouRatherPrompt {
        let subjectsA = [
            "teleport to any quiet beach for 15 minutes a day",
            "speak every language whenever you're holding a warm mug",
            "summon a friendly glowing firefly lantern on command",
            "turn any boring hallway into a gentle moving walkway",
            "remember every cool dream in crisp 4K detail",
            "hear a faint lo-fi beat whenever it starts raining"
        ]
        let subjectsB = [
            "float three inches off the ground whenever you're relaxed",
            "instant-brew the perfect cup of tea just by tapping a table",
            "have clouds politely spell out one cheerful pun each morning",
            "talk to neighborhood cats (though they still ignore half of what you say)",
            "fast-forward through awkward small talk with zero consequences",
            "have every blanket stay at the exact ideal cozy temperature forever"
        ]
        let a = subjectsA.randomElement() ?? subjectsA[0]
        let b = subjectsB.randomElement() ?? subjectsB[0]
        return WouldYouRatherPrompt(
            id: "proc-\(UUID().uuidString.prefix(8))",
            category: absurdity >= 4 ? .absurd : .chill,
            absurdityLevel: min(max(absurdity, 1), 5),
            optionA: a.prefix(1).uppercased() + a.dropFirst(),
            optionB: b.prefix(1).uppercased() + b.dropFirst(),
            buddyReactionA: "Solid choice — honestly that's top-tier everyday superpower design.",
            buddyReactionB: "I respect that pick so much. Comfort + magic is an undefeated combo."
        )
    }
}
