import Foundation

public enum WeirdFactsCatalog {
    public static let all: [WeirdFact] = [
        // Space
        WeirdFact(id: "f-space-1", category: .space, headline: "A day on Venus is longer than its year.", detail: "Venus takes 243 Earth days to rotate once on its axis, but only 225 Earth days to orbit the Sun — and it spins backward compared to most planets.", discussionHook: "Imagine celebrating New Year's Day before sunset!"),
        WeirdFact(id: "f-space-2", category: .space, headline: "Neutron stars are unimaginably dense.", detail: "A single teaspoon of neutron star matter would weigh around 4 billion tons on Earth — roughly equivalent to a mountain compressed into a sugar cube.", discussionHook: "Gravity at that scale bends light right around the star."),
        WeirdFact(id: "f-space-3", category: .space, headline: "Saturn's moon Titan has liquid methane lakes and rain.", detail: "At -179°C, methane behaves like water on Earth — forming clouds, rivers, lakes, and soft rainy afternoons beneath an orange haze.", discussionHook: "Would you visit Titan in a heated submarine?"),
        WeirdFact(id: "f-space-4", category: .space, headline: "There are more trees on Earth than stars in the Milky Way.", detail: "Earth is home to roughly 3 trillion trees, while the Milky Way contains an estimated 100 to 400 billion stars.", discussionHook: "Makes our planet feel extra rare, doesn't it?"),

        // Animals
        WeirdFact(id: "f-anim-1", category: .animals, headline: "Octopuses have three hearts and blue blood.", detail: "Two hearts pump blood to the gills and a third pumps it to the rest of the body. Their blood uses copper-based hemocyanin, which stays efficient in cold deep oceans.", discussionHook: "Plus, two-thirds of their neurons are in their arms!"),
        WeirdFact(id: "f-anim-2", category: .animals, headline: "Sea otters hold hands while sleeping.", detail: "Otters wrap themselves in kelp and link paws in groups called rafts so ocean currents don't drift them apart overnight.", discussionHook: "Easily one of nature's coziest survival tricks."),
        WeirdFact(id: "f-anim-3", category: .animals, headline: "Wombats produce cube-shaped droppings.", detail: "Their uniquely elastic intestines shape cubes that don't roll off rocks and logs, helping them mark territory cleanly.", discussionHook: "Nature literally invented geometric packaging."),
        WeirdFact(id: "f-anim-4", category: .animals, headline: "Crows recognize individual human faces for years.", detail: "Experiments show wild crows remember helpful or unfriendly humans and even pass that warning to younger crows in the flock.", discussionHook: "Always be polite to neighborhood crows!"),

        // Human Biology
        WeirdFact(id: "f-bio-1", category: .humanBiology, headline: "Your stomach gets a brand-new lining every few days.", detail: "Special mucus-producing cells regenerate rapidly so your strong digestive acids break down lunch instead of your stomach wall.", discussionHook: "Quiet maintenance working 24/7 behind the scenes."),
        WeirdFact(id: "f-bio-2", category: .humanBiology, headline: "Human brains generate enough electricity to power a tiny LED.", detail: "Roughly 86 billion neurons firing together use around 20 watts of power — about the same as a dim lightbulb, while outperforming supercomputers at everyday perception.", discussionHook: "And it runs on snacks and water!"),
        WeirdFact(id: "f-bio-3", category: .humanBiology, headline: "Your nose can distinguish over a trillion scents.", detail: "Research suggests human olfactory receptors combine signals like musical chords, unlocking far more scent combinations than the old 10,000-scent myth.", discussionHook: "That's why one whiff of rain or cinnamon instantly triggers memories."),
        WeirdFact(id: "f-bio-4", category: .humanBiology, headline: "Corneas have no blood vessels.", detail: "The clear front surface of your eye gets oxygen directly from the air and tears so blood vessels never blur your vision.", discussionHook: "Clever biological engineering right there."),

        // Physics
        WeirdFact(id: "f-phys-1", category: .physics, headline: "Time ticks slightly faster at the top of a mountain.", detail: "According to Einstein's general relativity, weaker gravity at higher elevations makes clocks tick a tiny fraction of a nanosecond faster — GPS satellites actually correct for this daily.", discussionHook: "Relativity is quietly running inside your phone's maps!"),
        WeirdFact(id: "f-phys-2", category: .physics, headline: "Hot water can sometimes freeze faster than cold water.", detail: "Known as the Mpemba effect, under specific conditions like evaporation and convection currents, warmer water reaches freezing before cooler water.", discussionHook: "Physicists still debate every mechanism behind it."),
        WeirdFact(id: "f-phys-3", category: .physics, headline: "Glass is an amorphous solid, not a slow-flowing liquid.", detail: "Old cathedral windows are thicker at the bottom because medieval glassmakers installed the heavier edge downward — glass molecules stay locked in place at room temperature.", discussionHook: "One of the most famous physics myths debunked!"),
        WeirdFact(id: "f-phys-4", category: .physics, headline: "Sound travels more than four times faster in water than in air.", detail: "Because water molecules are packed closer together, whales can communicate across hundreds of miles of open ocean.", discussionHook: "The ocean has its own acoustic highway."),

        // Nature
        WeirdFact(id: "f-nat-1", category: .nature, headline: "Pando is a single aspen forest sharing one root system.", detail: "Located in Utah, Pando covers over 100 acres with tens of thousands of genetically identical trunks connected underground — one of the heaviest living organisms on Earth.", discussionHook: "An entire forest that is secretly one giant tree."),
        WeirdFact(id: "f-nat-2", category: .nature, headline: "Some mushrooms glow green in the dark.", detail: "Over 80 species of bioluminescent fungi emit eerie emerald light via luciferin reactions, possibly attracting night insects to spread their spores.", discussionHook: "Real-life fantasy forest lighting!"),
        WeirdFact(id: "f-nat-3", category: .nature, headline: "Petrichor — the scent of rain — comes from soil bacteria.", detail: "Microbes called actinomycetes release a molecule called geosmin; humans can detect it at concentrations as low as 5 parts per trillion.", discussionHook: "Our ancestors evolved to smell distant rainstorms."),
        WeirdFact(id: "f-nat-4", category: .nature, headline: "Bananas are botanically berries, while strawberries are not.", detail: "In botany, berries grow from a single flower with one ovary and seeds inside — meaning bananas, kiwis, and watermelons count, while strawberries are accessory fruits.", discussionHook: "Smoothie taxonomy will never feel the same."),

        // Technology
        WeirdFact(id: "f-tech-1", category: .technology, headline: "The first computer 'bug' was a real moth.", detail: "In 1947, engineers working on the Harvard Mark II computer found an actual moth stuck in a relay and taped it into the logbook with the note 'First actual case of bug being found.'", discussionHook: "Still preserved in the Smithsonian today!"),
        WeirdFact(id: "f-tech-2", category: .technology, headline: "Apollo 11 landed on the Moon with ~72 KB of ROM.", detail: "The Apollo Guidance Computer had less memory than a single modern smartphone icon, yet reliably guided astronauts to the lunar surface and home again.", discussionHook: "Software craftsmanship at its absolute finest."),
        WeirdFact(id: "f-tech-3", category: .technology, headline: "Wi-Fi isn't actually an acronym.", detail: "A branding firm coined 'Wi-Fi' as a catchy play on 'Hi-Fi' (high fidelity) because 'IEEE 802.11b Direct Sequence' didn't exactly roll off the tongue.", discussionHook: "Marketing definitely saved us on that one."),
        WeirdFact(id: "f-tech-4", category: .technology, headline: "Undersea fiber-optic cables carry over 95% of global internet traffic.", detail: "Hundreds of hair-thin glass strands armored against ocean currents connect continents along the seafloor — satellites carry only a tiny fraction.", discussionHook: "Your web searches literally travel across the ocean floor."),

        // History
        WeirdFact(id: "f-hist-1", category: .history, headline: "Oxford University is older than the Aztec Empire.", detail: "Teaching began at Oxford around 1096 CE, whereas Tenochtitlan — the Aztec capital — was founded more than 200 years later in 1325 CE.", discussionHook: "History timelines always mess with our sense of era!"),
        WeirdFact(id: "f-hist-2", category: .history, headline: "Cleopatra lived closer in time to the iPhone than to the Great Pyramid.", detail: "The Great Pyramid of Giza was built around 2560 BCE, Cleopatra lived around 30 BCE (2,530 years later), and the first iPhone launched in 2007 (2,037 years after Cleopatra).", discussionHook: "Ancient Egypt was ancient even to ancient Egyptians."),
        WeirdFact(id: "f-hist-3", category: .history, headline: "The shortest war in recorded history lasted under 45 minutes.", detail: "The Anglo-Zanzibar War of 1896 began at 9:02 AM and ended with a ceasefire around 9:40 AM the same morning.", discussionHook: "Shorter than an average sitcom episode."),
        WeirdFact(id: "f-hist-4", category: .history, headline: "Ancient Romans used crushed volcanic ash to make self-healing concrete.", detail: "Seawater reacts with lime clasts in Roman harbor concrete to crystallize and fill tiny cracks, making 2,000-year-old piers stronger over centuries.", discussionHook: "Modern engineers are still adapting that ancient recipe."),

        // Psychology
        WeirdFact(id: "f-psy-1", category: .psychology, headline: "The 'doorway effect' makes you forget why you walked into a room.", detail: "Psychologists found your brain treats crossing a doorway as an 'event boundary,' archiving the previous room's short-term context to make space for the new one.", discussionHook: "So walking into the kitchen and forgetting why is just a normal brain bookmark!"),
        WeirdFact(id: "f-psy-2", category: .psychology, headline: "The Tetris Effect reshapes what you notice after focused play.", detail: "Spending hours stacking shapes or spotting patterns causes your brain to mentally fit real-world objects — like cereal boxes or clouds — into matching grids.", discussionHook: "Shows how rapidly human visual memory adapts."),
        WeirdFact(id: "f-psy-3", category: .psychology, headline: "Music can trigger genuine 'frisson' (skin chills).", detail: "When a song builds tension and resolves unexpectedly, your brain's reward and auditory networks release a burst of dopamine that produces goosebumps.", discussionHook: "What song gives you chills every single time?"),
        WeirdFact(id: "f-psy-4", category: .psychology, headline: "Naming an emotion calmly reduces its intensity.", detail: "Neuroscience calls this 'affect labeling' — simply putting words like 'I feel overwhelmed right now' engages the prefrontal cortex and softens the stress alarm.", discussionHook: "That's why talking things out actually works!")
    ]

    public static func facts(in category: FactCategory?) -> [WeirdFact] {
        guard let category else { return all }
        return all.filter { $0.category == category }
    }
}
