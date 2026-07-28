import Foundation

enum WordBank {
    /// Returns today's word, deterministic for a given Eastern-Time date.
    /// Picks a random word length first, then a random word of that length,
    /// so every length has equal probability.
    static func dailyWord() -> String {
        let dateString = todayET()
        let seed = stableHash(dateString)

        let grouped = Dictionary(grouping: words, by: { $0.count })
        let lengths = grouped.keys.sorted()

        let lengthIndex = Int(seed % UInt64(lengths.count))
        let chosenLength = lengths[lengthIndex]

        let wordsOfLength = grouped[chosenLength]!
        let wordSeed = stableHash(dateString + "word")
        let wordIndex = Int(wordSeed % UInt64(wordsOfLength.count))
        return wordsOfLength[wordIndex]
    }

    /// Eastern-Time date string "yyyy-MM-dd" — new word releases at midnight ET.
    static func todayET() -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: "America/New_York")!
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    private static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 5381
        for byte in string.utf8 {
            hash = hash &* 33 &+ UInt64(byte)
        }
        return hash
    }

    private static let words: [String] = allWords.filter { (5...10).contains($0.count) }

    // MARK: - Word List

    private static let allWords: [String] = [
        // 5 letters
        "APPLE", "BEACH", "BRAVE", "CABIN", "CANDY",
        "CHARM", "CHASE", "CHIEF", "CLIFF", "CLIMB",
        "CLOUD", "COACH", "CORAL", "CRANE", "CRASH",
        "CREAM", "CROWN", "DANCE", "DEMON", "DRAFT",
        "DRAIN", "DRAMA", "DREAM", "DRIFT", "DRINK",
        "DRIVE", "EAGLE", "EARTH", "EMBER", "EXTRA",
        "FABLE", "FEAST", "FIELD", "FLAME", "FLASH",
        "FLOAT", "FLOOD", "FORCE", "FORGE", "FRESH",
        "FROST", "FRUIT", "GHOST", "GIANT", "GLEAM",
        "GLOBE", "GRACE", "GRAIN", "GRAPE", "GRASP",
        "GREED", "GREEN", "GRIND", "GUARD", "GUIDE",
        "HAVEN", "HEART", "HORSE", "HOUSE", "HUMAN",
        "IVORY", "JEWEL", "JOKER", "JUDGE", "JUICE",
        "KNIFE", "KNEEL", "KNOCK", "LATCH", "LEMON",
        "LIGHT", "LODGE", "LOGIC", "LUNAR", "LUNCH",
        "MAGIC", "MANOR", "MAPLE", "MARCH", "MARSH",
        "MATCH", "MEDAL", "MELON", "METAL", "MINOR",
        "MODEL", "MONEY", "MONTH", "MOOSE", "MOUNT",
        "NERVE", "NIGHT", "NOBLE", "NOISE", "NORTH",
        "NOVEL", "NURSE", "OCEAN", "OLIVE", "OPERA",
        "ORBIT", "ORDER", "OTTER", "PAINT", "PANEL",
        "PANIC", "PASTE", "PATCH", "PAUSE", "PEACE",
        "PEARL", "PHASE", "PHONE", "PIANO", "PILOT",
        "PITCH", "PIXEL", "PIZZA", "PLACE", "PLAIN",
        "PLANE", "PLANT", "PLATE", "PLUMB", "POINT",
        "POWER", "PRESS", "PRICE", "PRIDE", "PRIME",
        "PRINT", "PRISM", "PRIZE", "PROOF", "PROUD",
        "PULSE", "PUNCH", "QUEEN", "QUEST", "QUIET",
        "RADAR", "RADIO", "RANGE", "REALM", "RIDGE",
        "RIVER", "ROBIN", "ROBOT", "ROCKY", "ROGUE",
        "ROUND", "ROUTE", "ROVER", "ROYAL", "SCALE",
        "SCENE", "SCOPE", "SCORE", "SCOUT", "SHADE",
        "SHAKE", "SHAPE", "SHARK", "SHARP", "SHELF",
        "SHELL", "SHIFT", "SHINE", "SHOCK", "SHORE",
        "SIGHT", "SIREN", "SKULL", "SLATE", "SLEEP",
        "SLICE", "SLOPE", "SMART", "SMELL", "SMILE",
        "SMOKE", "SNACK", "SNAKE", "SOLAR", "SOLID",
        "SOLVE", "SOUND", "SOUTH", "SPACE", "SPARK",
        "SPEAK", "SPEED", "SPICE", "SPINE", "SPOKE",
        "SPOON", "SPORT", "SPRAY", "STAGE", "STAIN",
        "STAIR", "STAKE", "STAND", "STARE", "START",
        "STATE", "STEAM", "STEEL", "STONE", "STORE",
        "STORM", "STORY", "STOVE", "STRAW", "STYLE",
        "SUGAR", "SURGE", "SWAMP", "SWEEP", "SWEET",
        "SWIFT", "SWING", "SWIRL", "SWORD", "TABLE",
        "THORN", "THROW", "TIGER", "TOAST", "TOKEN",
        "TORCH", "TOTAL", "TOUCH", "TOWER", "TOXIC",
        "TRACE", "TRACK", "TRADE", "TRAIL", "TRAIN",
        "TRAIT", "TRASH", "TREAT", "TREND", "TRICK",
        "TRUCK", "TRUST", "TULIP", "TWIST", "ULTRA",
        "UNCLE", "UNDER", "UNION", "UNITY", "UPPER",
        "URBAN", "VALID", "VALUE", "VALVE", "VAPOR",
        "VAULT", "VIDEO", "VIGOR", "VINYL", "VIPER",
        "VIVID", "VOCAL", "VOICE", "VOTER", "WAGON",
        "WASTE", "WATCH", "WATER", "WHEAT", "WHEEL",
        "WHOLE", "WIDTH", "WITCH", "WOMAN", "WORLD",
        "WORRY", "WORSE", "WORTH", "WOUND", "WRATH",
        "WRITE", "YACHT", "YIELD", "YOUNG", "YOUTH",
        "ZEBRA",

        // 6 letters
        "ANCHOR", "ARCTIC", "AUTUMN", "BANANA", "BREEZE",
        "BRIDGE", "BRONZE", "BUBBLE", "BUTTON", "CANDLE",
        "CANYON", "CASTLE", "CELLAR", "CIRCLE", "COBALT",
        "COFFEE", "COPPER", "CRADLE", "DANGER", "DESERT",
        "DINNER", "DRAGON", "EMPIRE", "ENGINE", "FALCON",
        "FIGURE", "FLOWER", "FOREST", "FROZEN", "GARDEN",
        "GLOBAL", "GOLDEN", "GOSSIP", "HAMMER", "HARBOR",
        "HERMIT", "HOLLOW", "HUNTER", "IMPACT", "INSECT",
        "ISLAND", "JACKET", "JIGSAW", "JUNGLE", "KITTEN",
        "LEADER", "LEGEND", "LIZARD", "MARBLE", "MIRROR",
        "MONKEY", "MUSEUM", "NAPKIN", "NECTAR", "NOODLE",
        "ORPHAN", "OYSTER", "PALACE", "PARROT", "PEPPER",
        "PICKLE", "PIRATE", "PLANET", "PLUNGE", "POISON",
        "POWDER", "PUZZLE", "QUARTZ", "RABBIT", "RANGER",
        "RIBBON", "ROCKET", "RUBBER", "SADDLE", "SAILOR",
        "SALMON", "SHIELD", "SIGNAL", "SILVER", "SOCKET",
        "SPLASH", "SPONGE", "SUNSET", "TEMPLE", "TIMBER",
        "TROPHY", "TUNNEL", "VELVET", "VIOLET", "WALNUT",
        "WANDER", "WINDOW", "WINTER", "WONDER", "ZOMBIE",

        // 7 letters
        "BALANCE", "BALLOON", "BATTERY", "BLANKET", "BLOSSOM",
        "BOULDER", "CABINET", "CAPTAIN", "CASCADE", "CHANNEL",
        "CHAPTER", "CHIMNEY", "CIRCUIT", "CLIMATE", "CLUSTER",
        "COCONUT", "COMPASS", "CONNECT", "CONTROL", "COURAGE",
        "CRYSTAL", "CURTAIN", "CYCLONE", "DIAMOND", "DOLPHIN",
        "ECLIPSE", "ELEMENT", "FANTASY", "FEATHER", "FIREFLY",
        "FLANNEL", "FORTUNE", "FREEDOM", "GATEWAY", "GIRAFFE",
        "GLITTER", "GRANITE", "HARMONY", "HARVEST", "HORIZON",
        "IMPULSE", "JOURNAL", "JUNIPER", "KETCHUP", "KINGDOM",
        "LANTERN", "LIBERTY", "MANSION", "MISSION", "MONSTER",
        "MYSTERY", "NATURAL", "NETWORK", "NOTHING", "OBVIOUS",
        "OCTOPUS", "PANTHER", "PATTERN", "PENGUIN", "PILGRIM",
        "POPCORN", "PRETZEL", "PROBLEM", "QUARTER", "RAINBOW",
        "ROOSTER", "SHELTER", "SPARKLE", "STOMACH", "SUNRISE",
        "THUNDER", "TOASTER", "TRACTOR", "UNICORN", "UPGRADE",
        "VAMPIRE", "VOLCANO", "WARRIOR", "WEATHER",

        // 8 letters
        "ABSOLUTE", "AIRPLANE", "BACKBONE", "BATHROOM", "BLUEBIRD",
        "BOOKWORM", "BROCCOLI", "CALENDAR", "CAMPFIRE", "COCKTAIL",
        "COMPUTER", "CONTRACT", "CREATURE", "CROSSBOW", "CURTAINS",
        "DARKNESS", "DATABASE", "DINOSAUR", "DOCUMENT", "ELEPHANT",
        "ENVELOPE", "EXERCISE", "EXPLORER", "FIREWORK", "FOOTNOTE",
        "GOLDFISH", "HANDBOOK", "HOMEWORK", "ILLUSION", "JEALOUSY",
        "KEYBOARD", "KNOCKOUT", "LAVENDER", "MAGAZINE", "MAHOGANY",
        "MIDNIGHT", "NAVIGATE", "NOTEBOOK", "OBSTACLE", "PARADISE",
        "PASSPORT", "PLATFORM", "PYRAMIDS", "QUESTION", "RAILROAD",
        "SANDWICH", "SKELETON", "SNOWBALL", "STARFISH", "SURPRISE",
        "TOGETHER", "TREASURE", "UMBRELLA", "UNIVERSE", "VACATION",
        "WILDFIRE", "YEARBOOK",

        // 9 letters
        "ADVENTURE", "ALLIGATOR", "BEAUTIFUL", "BLACKBIRD", "BLUEPRINT",
        "BUTTERFLY", "CARDBOARD", "CHOCOLATE", "CROCODILE", "DANDELION",
        "DESPERATE", "EDUCATION", "EVERGREEN", "EXPLOSION", "FIREPLACE",
        "FLASHBACK", "FRAMEWORK", "FURNITURE", "GRATITUDE", "HAPPINESS",
        "HORSEBACK", "IMAGINARY", "JELLYFISH", "KNOWLEDGE", "LANDSCAPE",
        "LIGHTNING", "MARKETING", "MOONLIGHT", "NEWSPAPER", "NIGHTMARE",
        "OPERATION", "PINEAPPLE", "QUICKSAND", "RECTANGLE", "SAXOPHONE",
        "SPACESHIP", "STRUCTURE", "TELEPHONE", "UNDERMINE", "VEGETABLE",
        "WATERFALL", "WHIRLPOOL", "YESTERDAY",

        // 10 letters
        "BASKETBALL", "BIRTHPLACE", "BLACKBERRY", "CAMOUFLAGE", "CHANCELLOR",
        "DECORATION", "EARTHQUAKE", "EVERYTHING", "FLASHLIGHT", "GENERATION",
        "GRAPEFRUIT", "HELICOPTER", "IMPOSSIBLE", "JOURNALISM", "LEADERSHIP",
        "NEWSLETTER", "PLAYGROUND", "QUARANTINE", "REVOLUTION", "SCOREBOARD",
        "SKYSCRAPER", "SOUNDTRACK", "STRAWBERRY", "TRAMPOLINE", "UNDERSTAND",
        "VOLLEYBALL", "WATERMELON",
    ]
}
