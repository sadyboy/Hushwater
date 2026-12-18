import Foundation

// MARK: - Fish

enum Temper: String {
    case bold = "Bold"
    case curious = "Curious"
    case wary = "Wary"

    var advice: String {
        switch self {
        case .bold: return "Comes to most baits, even with a little noise."
        case .curious: return "Give the bait one small twitch, then hold still."
        case .wary: return "Only approaches when the water is perfectly quiet."
        }
    }

    /// How calm the water must be before this fish will approach.
    var calmNeeded: CGFloat {
        switch self {
        case .bold: return 0.4
        case .curious: return 0.55
        case .wary: return 0.82
        }
    }
}

struct Species {
    let id: String
    let name: String
    let latin: String
    let depth: ClosedRange<Double>      // metres
    let length: ClosedRange<Double>     // centimetres
    let pull: Double                    // 0...1
    let temper: Temper
    let night: Bool                     // needs the lighthouse
    let worth: Int
    let rarity: Double                  // spawn weight
    var releaseOnly = false
    let fact: String
}

// MARK: - Rods

struct Rod {
    let id: Int
    let name: String
    let line: Double        // metres
    let strength: Double    // tension divisor
    let hush: Double        // noise multiplier, lower is quieter
    let reel: Double        // speed multiplier
    let cost: Int
    let note: String
}

// MARK: - Town

struct Place {
    let id: String
    let name: String
    let line: String
    let ruinLine: String
    let verb: String
    let image: String
    let costs: [Int]        // empty when the place is open from the start
}

// MARK: - Tasks

struct TownTask {
    let id: String
    let from: String
    let text: String
    let target: Int
    let reward: Int
    let progress: (SaveData) -> Int
}

// MARK: - Lessons

enum Demo {
    case still, bands, strike, lean, knot, weather, hands, tidy
}

struct Lesson {
    let id: String
    let title: String
    let summary: String
    let demo: Demo
    let pages: [String]
    let question: String
    let answers: [String]
    let correct: Int
    let because: String
}

struct Badge {
    let name: String
    let how: String
    let icon: String
    let earned: (SaveData) -> Bool
}

enum Catalog {

    static let species: [Species] = [
        Species(id: "bleak", name: "Bleak", latin: "Alburnus alburnus", depth: 0.6...2.4, length: 9...18,
                pull: 0.15, temper: .bold, night: false, worth: 8, rarity: 1.0,
                fact: "Its scales were once ground into a shimmering paste used to coat imitation pearls."),
        Species(id: "roach", name: "Roach", latin: "Rutilus rutilus", depth: 1.0...4.0, length: 14...34,
                pull: 0.22, temper: .curious, night: false, worth: 12, rarity: 1.0,
                fact: "Look for the red eye. Roach and bream sometimes spawn together and leave hybrids that confuse anglers."),
        Species(id: "perch", name: "Perch", latin: "Perca fluviatilis", depth: 1.4...5.0, length: 15...42,
                pull: 0.35, temper: .bold, night: false, worth: 16, rarity: 0.9,
                fact: "Young perch hunt in striped packs. Older ones tend to hunt alone."),
        Species(id: "crucian", name: "Crucian Carp", latin: "Carassius carassius", depth: 2.0...5.5, length: 14...38,
                pull: 0.3, temper: .wary, night: false, worth: 20, rarity: 0.7,
                fact: "It can survive a winter under ice with almost no oxygen by turning stored energy into alcohol."),
        Species(id: "ruffe", name: "Ruffe", latin: "Gymnocephalus cernua", depth: 3.0...6.5, length: 8...18,
                pull: 0.2, temper: .bold, night: false, worth: 14, rarity: 0.8,
                fact: "When alarmed it raises every spine it has, which makes it a very awkward mouthful."),
        Species(id: "tench", name: "Tench", latin: "Tinca tinca", depth: 4.0...8.0, length: 22...56,
                pull: 0.5, temper: .wary, night: false, worth: 30, rarity: 0.6,
                fact: "Old folk tales call it the doctor fish and say its slime heals other fish. It does not, but the name stuck."),
        Species(id: "pike", name: "Pike", latin: "Esox lucius", depth: 3.2...8.5, length: 45...110,
                pull: 0.75, temper: .curious, night: false, worth: 46, rarity: 0.4,
                fact: "A pike can hang motionless among weeds for a long time, then strike in a fraction of a second."),
        Species(id: "bream", name: "Bream", latin: "Abramis brama", depth: 5.0...10.0, length: 25...62,
                pull: 0.45, temper: .curious, night: false, worth: 34, rarity: 0.7,
                fact: "Its mouth slides forward into a tube, so it can vacuum food out of soft mud."),
        Species(id: "zander", name: "Zander", latin: "Sander lucioperca", depth: 7.5...14.0, length: 38...90,
                pull: 0.65, temper: .wary, night: true, worth: 58, rarity: 0.6,
                fact: "A reflective layer behind the eye helps it hunt in dim water, and makes its eyes shine in lamplight."),
        Species(id: "eel", name: "European Eel", latin: "Anguilla anguilla", depth: 7.0...15.0, length: 45...95,
                pull: 0.6, temper: .curious, night: true, worth: 52, rarity: 0.4, releaseOnly: true,
                fact: "It crosses the Atlantic to spawn in the Sargasso Sea. It is critically endangered, so here it always goes back."),
        Species(id: "burbot", name: "Burbot", latin: "Lota lota", depth: 11.0...19.0, length: 30...80,
                pull: 0.55, temper: .bold, night: true, worth: 66, rarity: 0.6,
                fact: "A freshwater cousin of the cod. It loves the cold and spawns in winter, often under ice."),
        Species(id: "catfish", name: "Wels Catfish", latin: "Silurus glanis", depth: 14.0...21.5, length: 90...210,
                pull: 0.95, temper: .wary, night: true, worth: 120, rarity: 0.35,
                fact: "One of the largest freshwater fish in Europe. It finds food in the dark with six sensitive barbels.")
    ]

    static func fish(_ id: String) -> Species {
        species.first { $0.id == id } ?? species[0]
    }

    static let rods: [Rod] = [
        Rod(id: 1, name: "Driftwood Pole", line: 4, strength: 1.0, hush: 1.0, reel: 1.0, cost: 0,
            note: "Found under the pier. Honest and short."),
        Rod(id: 2, name: "Reed Whisper", line: 7, strength: 1.15, hush: 0.75, reel: 1.15, cost: 90,
            note: "So light that small fish barely notice it."),
        Rod(id: 3, name: "Plum Runner", line: 11, strength: 1.35, hush: 0.8, reel: 1.5, cost: 260,
            note: "A quick reel for fish that change their mind."),
        Rod(id: 4, name: "Harbour Blue", line: 16, strength: 1.65, hush: 0.7, reel: 1.75, cost: 520,
            note: "Bends a long way before it complains."),
        Rod(id: 5, name: "Night Keeper", line: 22, strength: 2.0, hush: 0.55, reel: 2.1, cost: 950,
            note: "Made for the cold floor, where catfish sleep.")
    ]

    static func rod(_ id: Int) -> Rod {
        rods.first { $0.id == id } ?? rods[0]
    }

    static let places: [Place] = [
        Place(id: "hammock", name: "The Hammock", line: "Breathe with the float and let the day go by.",
              ruinLine: "", verb: "Rest a while", image: "b_hammock", costs: []),
        Place(id: "school", name: "Little Pier School", line: "Short lessons that work on real water too.",
              ruinLine: "", verb: "Take a lesson", image: "b_school", costs: []),
        Place(id: "board", name: "Notice Board", line: "Neighbours leave notes when they need a hand.",
              ruinLine: "", verb: "Read notes", image: "b_board", costs: []),
        Place(id: "cabin", name: "Keeper's Cabin", line: "Your logbook, your hats and your settings.",
              ruinLine: "", verb: "Go inside", image: "b_cabin", costs: []),
        Place(id: "tackle", name: "Tackle Shed", line: "Longer lines reach deeper fish.",
              ruinLine: "", verb: "See the rods", image: "b_tackle", costs: []),
        Place(id: "library", name: "Fish Library", line: "Every fish you meet gets a place by depth.",
              ruinLine: "", verb: "Browse fish", image: "b_library", costs: []),
        Place(id: "tea", name: "Steam Tea House", line: "Warm hands. The water settles faster after each move.",
              ruinLine: "Rebuild it and the water will settle faster while you fish.", verb: "Restored", image: "b_tea", costs: [60, 120]),
        Place(id: "loft", name: "Net Loft", line: "Steady help. You get more time to strike at a bite.",
              ruinLine: "Rebuild it and you get more time to strike at a bite.", verb: "Restored", image: "b_loft", costs: [110, 220]),
        Place(id: "light", name: "Old Lighthouse", line: "The lamp is lit. Night fish rise to look at it.",
              ruinLine: "Rebuild it to light the deep and meet the night fish.", verb: "Restored", image: "b_light", costs: [180, 360])
    ]

    static let tasks: [TownTask] = [
        TownTask(id: "t1", from: "Odile, the teacher", text: "Catch any fish. I will ring the bell for you.",
                 target: 1, reward: 20) { $0.totalCatches },
        TownTask(id: "t2", from: "Marlow, next door", text: "Finish one lesson at the pier school.",
                 target: 1, reward: 20) { $0.lessons.count },
        TownTask(id: "t3", from: "Pim, age seven", text: "Let three fish go home to their families.",
                 target: 3, reward: 30) { $0.released },
        TownTask(id: "t4", from: "Nurse Adeyemi", text: "Rest in the hammock for three minutes in total.",
                 target: 3, reward: 30) { $0.restMinutes },
        TownTask(id: "t5", from: "Bruno, the cook", text: "Show me two perch. I only want to draw them.",
                 target: 2, reward: 35) { $0.catches["perch"]?.count ?? 0 },
        TownTask(id: "t6", from: "Harbour council", text: "Finish the first building. Any one will do.",
                 target: 1, reward: 60) { $0.restoredCount },
        TownTask(id: "t7", from: "Odile, the teacher", text: "Meet five different species for the library.",
                 target: 5, reward: 60) { $0.catches.count },
        TownTask(id: "t8", from: "Tackle shed", text: "Bring up a fish from below six metres.",
                 target: 6, reward: 50) { Int($0.deepest) },
        TownTask(id: "t9", from: "Marlow, next door", text: "There is a pike under my kitchen. Prove it.",
                 target: 1, reward: 70) { $0.catches["pike"]?.count ?? 0 },
        TownTask(id: "t10", from: "Pim, age seven", text: "Finish five lessons, then teach me one.",
                 target: 5, reward: 70) { $0.lessons.count },
        TownTask(id: "t11", from: "Nurse Adeyemi", text: "Ten quiet minutes in the hammock. Doctor's orders.",
                 target: 10, reward: 80) { $0.restMinutes },
        TownTask(id: "t12", from: "River watch", text: "Release fifteen fish so the stock stays healthy.",
                 target: 15, reward: 90) { $0.released },
        TownTask(id: "t13", from: "Lamp keeper's note", text: "Restore all three ruins. The town will look whole.",
                 target: 3, reward: 150) { $0.restoredCount },
        TownTask(id: "t14", from: "Unsigned", text: "Something old sleeps near the floor. Find a wels catfish.",
                 target: 1, reward: 200) { $0.catches["catfish"]?.count ?? 0 }
    ]

    static let lessons: [Lesson] = [
        Lesson(id: "still", title: "The art of staying still", summary: "Why quiet water catches more", demo: .still,
               pages: ["Fish feel movement through the lateral line, a row of sensors along each side of the body. A sudden jerk of the bait reaches them as a warning.",
                       "Set your bait, then wait. Count slowly to ten before you move again. On a pier, soft steps matter too, because wood carries sound into the water.",
                       "In Hushwater, watch the hush line at the bottom of the screen. When it lies flat, wary fish begin to trust you."],
               question: "What does the lateral line sense?",
               answers: ["Colour", "Movement in the water", "The taste of bait"], correct: 1,
               because: "It picks up vibration and pressure changes nearby."),
        Lesson(id: "bands", title: "Fish live in layers", summary: "Pick a depth before you pick a bait", demo: .bands,
               pages: ["Most species have a favourite depth. Bleak feed near the surface, bream work along the bottom, and perch patrol in between.",
                       "Depth changes with the day. In hot sun many fish drop to cooler water. At dusk they often rise to feed.",
                       "Start shallow and go down one metre at a time. Stay long enough at each level to give it a fair chance."],
               question: "It is a hot, bright noon. Where would you try first?",
               answers: ["Right at the surface", "Deeper, cooler water", "It makes no difference"], correct: 1,
               because: "Bright, hot water often sends fish deeper."),
        Lesson(id: "strike", title: "Nibble or bite?", summary: "Wait for the float to commit", demo: .strike,
               pages: ["A nibble is a question. The float trembles, but the fish has not taken the hook yet. Pull now and you pull it away.",
                       "A bite is an answer. The float slides under and stays there. That is the moment to lift.",
                       "Lift with a short, smooth movement. A huge swing can tear the hook free or break light line."],
               question: "The float trembles twice. What do you do?",
               answers: ["Strike hard", "Reel in to check", "Wait for it to go under"], correct: 2,
               because: "A trembling float usually means the fish is only testing."),
        Lesson(id: "lean", title: "Let the rod do the work", summary: "Side pressure and tired fish", demo: .lean,
               pages: ["A rod is a spring. Keep it bent and the fish pulls against the bend, not against your line.",
                       "When the fish runs left, lean right. Side pressure turns its head, and a fish swims where its head points.",
                       "Give line when it surges and take line when it rests. Most line breaks happen when we refuse to wait."],
               question: "The fish makes a strong run. What is safest?",
               answers: ["Pause and let it run", "Reel faster", "Point the rod at the fish"], correct: 0,
               because: "Letting it run keeps the tension below breaking point."),
        Lesson(id: "knot", title: "The improved clinch knot", summary: "One knot that holds most hooks", demo: .knot,
               pages: ["Pass the end through the hook eye and leave about fifteen centimetres to work with.",
                       "Wrap the end around the standing line five times. Pass it back through the small loop beside the eye, then through the big loop you just made.",
                       "Wet the knot before you tighten it. Dry line heats up from friction and gets weaker. Pull slowly, then trim the end."],
               question: "Why wet the knot before tightening?",
               answers: ["To make it visible", "To reduce friction heat", "To attract fish"], correct: 1,
               because: "Friction weakens dry line as the knot closes."),
        Lesson(id: "weather", title: "Reading the sky", summary: "Wind, cloud and knowing when to leave", demo: .weather,
               pages: ["A light breeze is a friend. Ripples break up the light, hide your outline and push food toward one bank.",
                       "Overcast days can be good all day long, because soft light makes many fish less cautious.",
                       "Thunder means stop. A rod is a long pointed object held over open water. Put it down and get indoors until well after the last thunder."],
               question: "You hear distant thunder. What now?",
               answers: ["One last cast", "Leave the water at once", "Move under a lone tree"], correct: 1,
               because: "If you can hear thunder, you are close enough to be struck."),
        Lesson(id: "hands", title: "Kind hands", summary: "How to release a fish well", demo: .hands,
               pages: ["Wet your hands first. Dry skin rubs off the slime that protects fish from infection.",
                       "Keep the fish low, over water or a wet mat. Support the belly, and never squeeze it or hold it by the gills.",
                       "Be quick. Hold it upright in the water and wait until it kicks away by itself."],
               question: "What should you do before touching the fish?",
               answers: ["Dry your hands", "Put on wool gloves", "Wet your hands"], correct: 2,
               because: "Wet hands protect the slime layer."),
        Lesson(id: "tidy", title: "Leave only ripples", summary: "Line, litter and local rules", demo: .tidy,
               pages: ["Lost line lasts for many years and tangles birds, turtles and fish. Pick up every piece, even if it is not yours.",
                       "Cut old line into short lengths before you bin it, or use a line recycling tube if your pier has one.",
                       "Check the local rules before you go. Licences, closed seasons and size limits exist so there are fish next year."],
               question: "What is the best thing to do with old line?",
               answers: ["Cut it short and bin or recycle it", "Sink it with a stone", "Leave it coiled on the pier"], correct: 0,
               because: "Short pieces cannot tangle wildlife.")
    ]

    static let badges: [Badge] = [
        Badge(name: "First Ripple", how: "Catch one fish", icon: "i_line") { $0.totalCatches >= 1 },
        Badge(name: "Good Pupil", how: "Finish all 8 lessons", icon: "i_star") { $0.lessons.count >= 8 },
        Badge(name: "Open Hands", how: "Release 10 fish", icon: "i_leaf") { $0.released >= 10 },
        Badge(name: "Slow Clock", how: "Rest 15 minutes", icon: "i_clock") { $0.restMinutes >= 15 },
        Badge(name: "Town Maker", how: "Restore 3 ruins", icon: "i_check") { $0.restoredCount >= 3 },
        Badge(name: "Full Shelf", how: "Meet all 12 species", icon: "i_scale") { $0.catches.count >= 12 }
    ]
}
