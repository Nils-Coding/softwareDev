import Foundation
import SwiftData

enum AlertLevel: String, CaseIterable, Identifiable, Codable {
    case critical = "Critical"
    case warning = "Warning"
    case info = "Info"
    case low = "Low"

    var id: String { rawValue }

    var sortOrder: Int {
        switch self {
        case .critical: return 0
        case .warning: return 1
        case .info: return 2
        case .low: return 3
        }
    }
}

struct DetectionProfile: Hashable {

    let windowFrames: Int

    let triggerFrames: Int

    let minScore: Float

    static let transient = DetectionProfile(windowFrames: 12, triggerFrames: 2, minScore: 0.35)

    static let sustained = DetectionProfile(windowFrames: 20, triggerFrames: 8, minScore: 0.30)

    static let intermittent = DetectionProfile(windowFrames: 40, triggerFrames: 4, minScore: 0.30)

    static let criticalAlert = DetectionProfile(windowFrames: 16, triggerFrames: 3, minScore: 0.20)

    static let responsive = DetectionProfile(windowFrames: 8, triggerFrames: 3, minScore: 0.30)
}

struct SoundCategory: Identifiable, Hashable {
    let id: String
    let displayName: String
    let sfSymbol: String
    let alertLevel: AlertLevel
    let shortDescription: String

    let audioSetLabels: Set<String>

    let detectionProfile: DetectionProfile

    init(
        id: String,
        displayName: String,
        sfSymbol: String,
        alertLevel: AlertLevel,
        shortDescription: String,
        audioSetLabels: Set<String>,
        detectionProfile: DetectionProfile = .sustained
    ) {
        self.id = id
        self.displayName = displayName
        self.sfSymbol = sfSymbol
        self.alertLevel = alertLevel
        self.shortDescription = shortDescription
        self.audioSetLabels = audioSetLabels
        self.detectionProfile = detectionProfile
    }
}

struct NormalizedCategoryPrediction: Equatable {
    let category: SoundCategory
    let label: String
    let score: Float
}

struct NormalizedClassificationResult {
    let topPredictions: [NormalizedCategoryPrediction]
    let categoryScores: [String: Float]
}

enum SoundCategoryRegistry {

    static let allCategories: [SoundCategory] = [

        SoundCategory(
            id: "smoke_alarm", displayName: "Smoke Alarm",
            sfSymbol: "flame.fill", alertLevel: .critical,
            shortDescription: "Potential fire or smoke hazard",
            audioSetLabels: ["Smoke detector, smoke alarm", "Fire alarm"],
            detectionProfile: .criticalAlert
        ),
        SoundCategory(
            id: "glass_breaking", displayName: "Glass Breaking",
            sfSymbol: "exclamationmark.triangle.fill", alertLevel: .critical,
            shortDescription: "Possible break-in or accident",
            audioSetLabels: ["Glass", "Chink, clink", "Shatter", "Breaking", "Smash, crash", "Crack", "Splinter"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "siren", displayName: "Siren",
            sfSymbol: "light.beacon.max.fill", alertLevel: .critical,
            shortDescription: "Emergency vehicle or alarm",
            audioSetLabels: [
                "Emergency vehicle", "Police car (siren)", "Ambulance (siren)",
                "Fire engine, fire truck (siren)", "Siren", "Civil defense siren"
            ],
            detectionProfile: .criticalAlert
        ),
        SoundCategory(
            id: "gunshot", displayName: "Gunshot",
            sfSymbol: "shield.lefthalf.filled.trianglebadge.exclamationmark", alertLevel: .critical,
            shortDescription: "Possible gunfire detected",
            audioSetLabels: ["Gunshot, gunfire", "Machine gun", "Fusillade", "Artillery fire", "Cap gun"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "explosion", displayName: "Explosion",
            sfSymbol: "burst.fill", alertLevel: .critical,
            shortDescription: "Loud blast or detonation",
            audioSetLabels: ["Explosion", "Fireworks", "Firecracker", "Burst, pop", "Eruption", "Boom", "Bang"],
            detectionProfile: .transient
        ),

        SoundCategory(
            id: "baby_crying", displayName: "Baby Crying",
            sfSymbol: "face.smiling.inverse", alertLevel: .warning,
            shortDescription: "Infant needs attention",
            audioSetLabels: ["Baby cry, infant cry", "Crying, sobbing", "Wail, moan"]
        ),
        SoundCategory(
            id: "screaming", displayName: "Screaming",
            sfSymbol: "megaphone.fill", alertLevel: .warning,
            shortDescription: "Person yelling or screaming",
            audioSetLabels: ["Shout", "Bellow", "Whoop", "Yell", "Battle cry", "Children shouting", "Screaming"]
        ),
        SoundCategory(
            id: "doorbell", displayName: "Doorbell",
            sfSymbol: "bell.fill", alertLevel: .warning,
            shortDescription: "Front door or visitor alert",
            audioSetLabels: ["Doorbell", "Ding-dong"],
            detectionProfile: .intermittent
        ),
        SoundCategory(
            id: "knocking", displayName: "Knocking",
            sfSymbol: "hand.raised.fill", alertLevel: .warning,
            shortDescription: "Someone at the door",
            audioSetLabels: ["Door", "Slam", "Knock", "Tap"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "car_alarm", displayName: "Car Alarm",
            sfSymbol: "car.badge.gearshape.fill", alertLevel: .warning,
            shortDescription: "Vehicle alarm triggered",
            audioSetLabels: ["Car alarm"]
        ),

        SoundCategory(
            id: "dog_barking", displayName: "Dog Barking",
            sfSymbol: "dog.fill", alertLevel: .info,
            shortDescription: "Pet activity or distress",
            audioSetLabels: ["Dog", "Bark", "Yip", "Howl", "Bow-wow", "Growling", "Whimper (dog)", "Canidae, dogs, wolves"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "cat", displayName: "Cat",
            sfSymbol: "cat.fill", alertLevel: .info,
            shortDescription: "Cat vocalisation detected",
            audioSetLabels: ["Cat", "Purr", "Meow", "Hiss", "Caterwaul"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "car_horn", displayName: "Car Horn",
            sfSymbol: "car.fill", alertLevel: .info,
            shortDescription: "Vehicle honking nearby",
            audioSetLabels: ["Vehicle horn, car horn, honking", "Toot", "Air horn, truck horn", "Honk"],
            detectionProfile: .transient
        ),
        SoundCategory(
            id: "alarm_clock", displayName: "Timer / Alarm",
            sfSymbol: "alarm.fill", alertLevel: .info,
            shortDescription: "Kitchen timer or alarm clock",
            audioSetLabels: ["Alarm", "Alarm clock", "Buzzer", "Beep, bleep", "Ping", "Ding"],
            detectionProfile: .intermittent
        ),
        SoundCategory(
            id: "telephone", displayName: "Telephone",
            sfSymbol: "phone.fill", alertLevel: .info,
            shortDescription: "Phone ringing",
            audioSetLabels: ["Telephone", "Telephone bell ringing", "Ringtone", "Telephone dialing, DTMF", "Dial tone", "Busy signal"],
            detectionProfile: .intermittent
        ),
        SoundCategory(
            id: "speech", displayName: "Speech",
            sfSymbol: "person.wave.2.fill", alertLevel: .info,
            shortDescription: "Human voice detected",
            audioSetLabels: [
                "Speech", "Male speech, man speaking", "Female speech, woman speaking",
                "Child speech, kid speaking", "Conversation", "Narration, monologue",
                "Babbling", "Speech synthesizer", "Whispering", "Chatter", "Hubbub, speech noise, speech babble"
            ]
        ),

        SoundCategory(
            id: "running_water", displayName: "Running Water",
            sfSymbol: "drop.fill", alertLevel: .low,
            shortDescription: "Faucet or possible leak",
            audioSetLabels: [
                "Water", "Rain", "Raindrop", "Rain on surface", "Stream", "Waterfall",
                "Ocean", "Waves, surf", "Gurgling", "Water tap, faucet", "Sink (filling or washing)",
                "Bathtub (filling or washing)", "Splash, splatter", "Slosh", "Drip",
                "Pour", "Trickle, dribble", "Gush", "Fill (with liquid)", "Spray", "Pump (liquid)"
            ]
        ),
        SoundCategory(
            id: "appliance", displayName: "Appliance",
            sfSymbol: "washer.fill", alertLevel: .low,
            shortDescription: "Household appliance running",
            audioSetLabels: [
                "Microwave oven", "Blender", "Hair dryer", "Toilet flush", "Toothbrush",
                "Electric toothbrush", "Vacuum cleaner", "Electric shaver, electric razor",
                "Mechanical fan", "Air conditioning", "Printer", "Camera", "Sewing machine"
            ]
        ),
        SoundCategory(
            id: "background_noise", displayName: "Background Noise",
            sfSymbol: "speaker.wave.1.fill", alertLevel: .low,
            shortDescription: "Silence, ambient hum, or unwanted background sound",
            audioSetLabels: [
                "Silence", "Inside, small room", "Inside, large room or hall", "Inside, public space",
                "Outside, urban or manmade", "Outside, rural or natural", "Reverberation", "Echo",
                "Noise", "Environmental noise", "Static", "Mains hum", "Distortion", "Cacophony",
                "White noise", "Pink noise", "Throbbing", "Vibration", "Wind", "Wind noise (microphone)"
            ]
        ),
        SoundCategory(
            id: "music", displayName: "Music",
            sfSymbol: "music.note", alertLevel: .low,
            shortDescription: "Music playing",
            audioSetLabels: [
                "Music", "Musical instrument", "Singing", "Choir", "Rapping", "Humming",
                "Guitar", "Piano", "Drum", "Bell", "Pop music", "Hip hop music", "Rock music",
                "Heavy metal", "Punk rock", "Rhythm and blues", "Soul music", "Reggae",
                "Country", "Jazz", "Classical music", "Opera", "Electronic music",
                "House music", "Techno", "Dubstep", "Ambient music", "Blues", "Song",
                "Background music", "Theme music", "Jingle (music)", "Soundtrack music",
                "Dance music", "Happy music", "Sad music"
            ],
            detectionProfile: .responsive
        ),
    ]

    static let labelToCategory: [String: SoundCategory] = {
        var map: [String: SoundCategory] = [:]
        for cat in allCategories {
            for label in cat.audioSetLabels {
                map[label] = cat
            }
        }
        return map
    }()

    static func normalize(predictions: [(label: String, score: Float)], topK: Int = 5) -> NormalizedClassificationResult {
        var labelScores: [String: Float] = [:]
        for prediction in predictions {
            labelScores[prediction.label] = max(labelScores[prediction.label] ?? 0, prediction.score)
        }

        var categoryScores: [String: Float] = [:]

        for category in allCategories {
            let bestScore = category.audioSetLabels.reduce(Float.zero) { partial, label in
                max(partial, labelScores[label] ?? 0)
            }

            if bestScore > 0 {
                categoryScores[category.id] = bestScore
            }
        }

        let topPredictions = categoryScores
            .compactMap { categoryID, score -> NormalizedCategoryPrediction? in
                guard let category = category(forID: categoryID) else { return nil }
                return NormalizedCategoryPrediction(
                    category: category,
                    label: category.displayName,
                    score: score
                )
            }
            .sorted { lhs, rhs in
                if lhs.score == rhs.score {
                    return lhs.category.displayName < rhs.category.displayName
                }
                return lhs.score > rhs.score
            }

        return NormalizedClassificationResult(
            topPredictions: Array(topPredictions.prefix(topK)),
            categoryScores: categoryScores
        )
    }

    static func bestMatch(
        from predictions: [(label: String, score: Float)],
        minimumScore: Float = 0.15
    ) -> (category: SoundCategory, score: Float)? {
        let normalized = normalize(predictions: predictions, topK: 1)
        if let top = normalized.topPredictions.first, top.score >= minimumScore {
            return (top.category, top.score)
        }
        return nil
    }

    static func category(forID id: String) -> SoundCategory? {
        allCategories.first { $0.id == id }
    }
}

@Model
final class SoundEventRecord {
    var categoryID: String
    var yamnetLabel: String
    var confidence: Double
    var timestamp: Date
    var isAcknowledged: Bool

    init(categoryID: String, yamnetLabel: String, confidence: Double, timestamp: Date = .now, isAcknowledged: Bool = false) {
        self.categoryID = categoryID
        self.yamnetLabel = yamnetLabel
        self.confidence = confidence
        self.timestamp = timestamp
        self.isAcknowledged = isAcknowledged
    }

    var category: SoundCategory? {
        SoundCategoryRegistry.category(forID: categoryID)
    }

    var displayName: String {
        category?.displayName ?? yamnetLabel
    }

    var sfSymbol: String {
        category?.sfSymbol ?? "waveform"
    }

    var alertLevel: AlertLevel {
        category?.alertLevel ?? .info
    }

    var confidenceLabel: String {
        if confidence >= 0.9 { return "Very High" }
        if confidence >= 0.75 { return "High" }
        if confidence >= 0.5 { return "Medium" }
        return "Low"
    }

    var relativeTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: timestamp, relativeTo: .now)
    }
}

@Model
final class SoundCategoryRecord {
    @Attribute(.unique) var categoryID: String
    var isEnabled: Bool

    init(categoryID: String, isEnabled: Bool) {
        self.categoryID = categoryID
        self.isEnabled = isEnabled
    }

    var category: SoundCategory? {
        SoundCategoryRegistry.category(forID: categoryID)
    }

    var displayName: String {
        category?.displayName ?? categoryID
    }

    var sfSymbol: String {
        category?.sfSymbol ?? "waveform"
    }

    var alertLevel: AlertLevel {
        category?.alertLevel ?? .info
    }

    var shortDescription: String {
        category?.shortDescription ?? ""
    }
}

@Model
final class AlertPreferenceRecord {
    @Attribute(.unique) var key: String
    var title: String
    var subtitle: String
    var sfSymbol: String
    var isEnabled: Bool

    init(key: String, title: String, subtitle: String, sfSymbol: String, isEnabled: Bool) {
        self.key = key
        self.title = title
        self.subtitle = subtitle
        self.sfSymbol = sfSymbol
        self.isEnabled = isEnabled
    }
}
