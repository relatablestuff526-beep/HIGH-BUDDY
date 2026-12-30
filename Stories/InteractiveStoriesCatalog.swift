import Foundation

public enum InteractiveStoriesCatalog {
    public static let stories: [InteractiveStory] = [
        // 1. SCI-FI
        InteractiveStory(
            id: "story-europa",
            title: "Signal from Europa",
            genre: .sciFi,
            synopsis: "A rhythmic musical pulse rises from beneath Jupiter's icy moon. Your research shuttle is the only ship in orbit.",
            startNodeID: "start",
            nodes: [
                "start": StoryNode(
                    id: "start",
                    text: "Jupiter fills half the viewport in swirling bands of amber and cream. Suddenly your hydrophone relay lights up: a warm, three-note chord repeating every 9 seconds from deep beneath Europa's 15-kilometer ice crust.",
                    choices: [
                        StoryChoice(id: "c1", label: "Deploy the autonomous glowing dive probe", nextNodeID: "probe"),
                        StoryChoice(id: "c2", label: "Broadcast a gentle harmonic reply back down", nextNodeID: "reply")
                    ]
                ),
                "probe": StoryNode(
                    id: "probe",
                    text: "The probe melts through the ice shaft and glides into a pitch-black subsurface ocean. Its spotlight catches bioluminescent spires — giant crystal vents humming softly in harmony with your ship's ping.",
                    choices: [
                        StoryChoice(id: "c3", label: "Switch off floodlights and drift silently", nextNodeID: "end-harmony"),
                        StoryChoice(id: "c4", label: "Collect a shimmering mineral sample from the spire", nextNodeID: "end-archive")
                    ]
                ),
                "reply": StoryNode(
                    id: "reply",
                    text: "You tap a four-note jazz chord into the acoustic transmitter. Thirty seconds pass. Then the entire ice shelf below flashes soft cyan as something vast answers with a playful, mirrored melody.",
                    choices: [
                        StoryChoice(id: "c5", label: "Keep trading melodies to build a shared language", nextNodeID: "end-duet"),
                        StoryChoice(id: "c6", label: "Record the symphony and relay it to Earth observatories", nextNodeID: "end-archive")
                    ]
                ),
                "end-harmony": StoryNode(
                    id: "end-harmony",
                    text: "In the quiet darkness, ribbon-like translucent creatures spiral gently around the probe, illuminating the ocean like living aurora. Humanity's first neighbor isn't loud or scary — just curious and peaceful.",
                    endingTitle: "Ending 1: Bioluminescent Peace"
                ),
                "end-duet": StoryNode(
                    id: "end-duet",
                    text: "For two hours you improvise an interplanetary duet across twenty kilometers of ice. When your radio finally quiets, you realize music really is the universal passport.",
                    endingTitle: "Ending 2: The Jovian Duet"
                ),
                "end-archive": StoryNode(
                    id: "end-archive",
                    text: "Your acoustic logs reach Earth 45 minutes later. Within days, radio telescopes around the world play the Europa Chord, ushering in an era of wonder.",
                    endingTitle: "Ending 3: Echoes Across the Solar System"
                )
            ]
        ),

        // 2. FANTASY
        InteractiveStory(
            id: "story-lantern",
            title: "The Lantern Keeper's Market",
            genre: .fantasy,
            synopsis: "Once a year when fog settles over the bridge, a floating night market appears selling bottled memories and cloud-spun tea.",
            startNodeID: "start",
            nodes: [
                "start": StoryNode(
                    id: "start",
                    text: "Warm amber paper lanterns bob lazily over the stone river bridge. A polite owl wearing brass spectacles gestures toward two glowing stalls: one smells of toasted cinnamon and stardust, the other hums like a music box.",
                    choices: [
                        StoryChoice(id: "f1", label: "Visit the Cloud-Spun Tea Stall", nextNodeID: "tea"),
                        StoryChoice(id: "f2", label: "Inspect the Bottled Echoes Stall", nextNodeID: "echoes")
                    ]
                ),
                "tea": StoryNode(
                    id: "tea",
                    text: "The tea brewer pours a swirling violet cup that tastes like rainy summer afternoons and warm cedar. She offers you a choice of one complimentary traveler's charm.",
                    choices: [
                        StoryChoice(id: "f3", label: "Accept the Compass of Lost Things", nextNodeID: "end-compass"),
                        StoryChoice(id: "f4", label: "Accept the Pocket Lantern of Good Dreams", nextNodeID: "end-lantern")
                    ]
                ),
                "echoes": StoryNode(
                    id: "echoes",
                    text: "Tiny glass vials hold sounds: the laughter of a 1920s jazz club, whales singing beneath Antarctica, and the first snowfall of winter. One unlabeled vial glows emerald.",
                    choices: [
                        StoryChoice(id: "f5", label: "Uncork the emerald vial", nextNodeID: "end-emerald"),
                        StoryChoice(id: "f6", label: "Trade one of your favorite happy memories to add to the shelf", nextNodeID: "end-lantern")
                    ]
                ),
                "end-compass": StoryNode(
                    id: "end-compass",
                    text: "As dawn dissolves the market mist, the brass compass warms in your pocket. By noon it leads you straight to a forgotten childhood notebook you thought was gone forever.",
                    endingTitle: "Ending 1: What Was Found"
                ),
                "end-lantern": StoryNode(
                    id: "end-lantern",
                    text: "You walk home as the sky turns indigo. Every night afterward, whenever your mind races, the tiny lantern glows gently on your nightstand until sleep arrives easily.",
                    endingTitle: "Ending 2: Keeper of Calm Nights"
                ),
                "end-emerald": StoryNode(
                    id: "end-emerald",
                    text: "Out drifts the sound of a gentle wind across an ancient forest, filling the bridge with emerald fireflies that escort you all the way to your doorstep.",
                    endingTitle: "Ending 3: Song of the Emerald Mist"
                )
            ]
        ),

        // 3. MYSTERY
        InteractiveStory(
            id: "story-platform",
            title: "Midnight at Platform 9B",
            genre: .mystery,
            synopsis: "A vintage brass key sits on a lonely subway bench with a handwritten tag: 'Return to the Clockmaker before 12:15.'",
            startNodeID: "start",
            nodes: [
                "start": StoryNode(
                    id: "start",
                    text: "The station is quiet except for the distant hum of escalators. On the wooden bench sits an ornate key beside a folded transit map with a circled mezzanine staircase nobody normally notices.",
                    choices: [
                        StoryChoice(id: "m1", label: "Take the hidden mezzanine stairs", nextNodeID: "mezzanine"),
                        StoryChoice(id: "m2", label: "Ask the friendly night-shift station attendant", nextNodeID: "attendant")
                    ]
                ),
                "mezzanine": StoryNode(
                    id: "mezzanine",
                    text: "Upstairs behind a frosted glass door ticks a cozy workshop packed with astronomical clocks. A note on the counter reads: 'The Grand Concourse clock runs 3 minutes fast — only the brass key resets it.'",
                    choices: [
                        StoryChoice(id: "m3", label: "Use the brass key to align the Grand Concourse clock", nextNodeID: "end-chime"),
                        StoryChoice(id: "m4", label: "Leave the key safely on the workbench with a polite note", nextNodeID: "end-apprentice")
                    ]
                ),
                "attendant": StoryNode(
                    id: "attendant",
                    text: "The attendant smiles knowingly. 'Ah, Arthur's master key! He's up in the clock tower fixing the moon-phase dial and locked himself out of the chime cabinet.'",
                    choices: [
                        StoryChoice(id: "m5", label: "Deliver the key up to Arthur in the clock tower", nextNodeID: "end-apprentice"),
                        StoryChoice(id: "m6", label: "Help Arthur wind the century-old chime gears", nextNodeID: "end-chime")
                    ]
                ),
                "end-chime": StoryNode(
                    id: "end-chime",
                    text: "At exactly 12:15, a warm resonant chime echoes through the marble concourse for the first time in forty years. Commuters pause, smile, and look up at the illuminated star dial.",
                    endingTitle: "Ending 1: The Midnight Chime"
                ),
                "end-apprentice": StoryNode(
                    id: "end-apprentice",
                    text: "Arthur thanks you with fresh peppermint tea and hands you an honorary pass to the secret observatory balcony overlooking the city skyline.",
                    endingTitle: "Ending 2: Honorary Clockkeeper"
                )
            ]
        ),

        // 4. COMEDY
        InteractiveStory(
            id: "story-vending",
            title: "The Sentient Vending Machine",
            genre: .comedy,
            synopsis: "Snack machine B-4 in the apartment lobby starts giving surprisingly accurate life advice along with pretzels.",
            startNodeID: "start",
            nodes: [
                "start": StoryNode(
                    id: "start",
                    text: "You press C4 for sparkling water. The LCD display pauses, scrolls 'HYDRATION RESPECTED,' and drops both your water AND a bonus packet of trail mix with a sticky note reading: 'Ask me anything, friend.'",
                    choices: [
                        StoryChoice(id: "cm1", label: "Press A1 to ask for the meaning of life", nextNodeID: "philosophy"),
                        StoryChoice(id: "cm2", label: "Ask why the pretzels on D2 always get stuck", nextNodeID: "pretzels")
                    ]
                ),
                "philosophy": StoryNode(
                    id: "philosophy",
                    text: "The compressor hums dramatically. The screen flashes: '42... AND ALSO NEVER SKIP STRETCHING YOUR BACK. WANT TO HEAR MY STANDUP ROUTINE?'",
                    choices: [
                        StoryChoice(id: "cm3", label: "Definitely hear the vending machine's standup set", nextNodeID: "end-comedy"),
                        StoryChoice(id: "cm4", label: "Invite the lobby plant to watch too", nextNodeID: "end-club")
                    ]
                ),
                "pretzels": StoryNode(
                    id: "pretzels",
                    text: "The screen blushes bright LED pink: 'D2 HAS STAGE FRIGHT. IF YOU APPLAUD GENTLY, THE SPIRAL RELAXES.'",
                    choices: [
                        StoryChoice(id: "cm5", label: "Give D2 an encouraging golf clap", nextNodeID: "end-club"),
                        StoryChoice(id: "cm6", label: "Tell D2 a supportive pep talk", nextNodeID: "end-comedy")
                    ]
                ),
                "end-comedy": StoryNode(
                    id: "end-comedy",
                    text: "Machine B-4 delivers three terrible snack puns ('I'm kind of a big dill'), releases the stuck pretzels in triumph, and becomes the undisputed heart of the building.",
                    endingTitle: "Ending 1: Standing Ovation in the Lobby"
                ),
                "end-club": StoryNode(
                    id: "end-club",
                    text: "By Friday, half the neighbors gather for 'Open Mic at B-4.' Nobody has lost a single quarter since, and everyone stays mysteriously well-hydrated.",
                    endingTitle: "Ending 2: The Snack Lounge Legend"
                )
            ]
        ),

        // 5. ADVENTURE
        InteractiveStory(
            id: "story-archipelago",
            title: "Driftwood Archipelago",
            genre: .adventure,
            synopsis: "Sailing a solar catamaran across turquoise lagoons, you spot a lighthouse built inside a hollow banyan tree.",
            startNodeID: "start",
            nodes: [
                "start": StoryNode(
                    id: "start",
                    text: "Warm trade winds billow your sail as dolphins race alongside the bow. Ahead rises Banyan Atoll, where wooden rope bridges connect treehouse decks glowing with sea-glass lanterns.",
                    choices: [
                        StoryChoice(id: "a1", label: "Anchor in the turquoise cove and climb the spiral stair", nextNodeID: "treehouse"),
                        StoryChoice(id: "a2", label: "Sail around to the hidden coral sea cave", nextNodeID: "cave")
                    ]
                ),
                "treehouse": StoryNode(
                    id: "treehouse",
                    text: "At the top sits an open-air cartographer's loft with hand-painted charts of migrating whales and a giant brass spyglass aimed toward the horizon.",
                    choices: [
                        StoryChoice(id: "a3", label: "Look through the brass spyglass toward the glowing reef", nextNodeID: "end-reef"),
                        StoryChoice(id: "a4", label: "Add your own island doodle to the travelers' logbook", nextNodeID: "end-logbook")
                    ]
                ),
                "cave": StoryNode(
                    id: "cave",
                    text: "Inside the sunlit sea cave, refracted ocean light paints shimmering ripples across the ceiling like liquid stained glass. A weathered driftwood chest rests on a dry ledge.",
                    choices: [
                        StoryChoice(id: "a5", label: "Open the driftwood chest", nextNodeID: "end-logbook"),
                        StoryChoice(id: "a6", label: "Float quietly and watch the sunbeams dance", nextNodeID: "end-reef")
                    ]
                ),
                "end-reef": StoryNode(
                    id: "end-reef",
                    text: "As sunset turns the water violet and gold, a pod of humpback whales breaches cleanly in the distance — the ultimate reward for taking the scenic route.",
                    endingTitle: "Ending 1: Horizon of Whales"
                ),
                "end-logbook": StoryNode(
                    id: "end-logbook",
                    text: "Inside are postcards, sketches, and kindness notes left by sailors from 40 countries. You add your page, hoist sail under the first stars, and glide onward.",
                    endingTitle: "Ending 2: Chronicle of the Tides"
                )
            ]
        )
    ]
}
