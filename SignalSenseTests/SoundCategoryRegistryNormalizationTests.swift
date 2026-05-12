import XCTest
@testable import SignalSense

final class SoundCategoryRegistryNormalizationTests: XCTestCase {

    func testNormalizationCollapsesSSLAMLabelsIntoOneCategory() {
        let predictions: [(label: String, score: Float)] = [
            ("Speech", 0.41),
            ("Female speech, woman speaking", 0.87),
            ("Doorbell", 0.22),
        ]

        let result = SoundCategoryRegistry.normalize(predictions: predictions, topK: 3)

        XCTAssertEqual(result.topPredictions.first?.category.id, "speech")
        XCTAssertEqual(result.topPredictions.first?.label, "Speech")
        XCTAssertEqual(result.categoryScores["speech"] ?? 0, 0.87, accuracy: 0.0001)
        XCTAssertEqual(result.topPredictions.filter { $0.category.id == "speech" }.count, 1)
    }

    func testNormalizationCollapsesMultipleLabelsIntoOneCategory() {
        let predictions: [(label: String, score: Float)] = [
            ("Speech", 0.41),
            ("Female speech, woman speaking", 0.87),
        ]

        let result = SoundCategoryRegistry.normalize(predictions: predictions, topK: 3)

        XCTAssertEqual(result.topPredictions.first?.category.id, "speech")
        XCTAssertEqual(result.topPredictions.first?.label, "Speech")
        XCTAssertEqual(result.categoryScores["speech"] ?? 0, 0.87, accuracy: 0.0001)
        XCTAssertEqual(result.topPredictions.filter { $0.category.id == "speech" }.count, 1)
    }

    func testNormalizationPicksHighestCategoryScoreAcrossDifferentCategories() {
        let predictions: [(label: String, score: Float)] = [
            ("Speech", 0.52),
            ("Doorbell", 0.91),
        ]

        let result = SoundCategoryRegistry.normalize(predictions: predictions, topK: 2)

        XCTAssertEqual(result.topPredictions.first?.category.id, "doorbell")
        XCTAssertEqual(result.topPredictions.first?.label, "Doorbell")
        XCTAssertEqual(result.categoryScores["speech"] ?? 0, 0.52, accuracy: 0.0001)
        XCTAssertEqual(result.categoryScores["doorbell"] ?? 0, 0.91, accuracy: 0.0001)
    }

    func testNormalizationOmitsUnmappedLabels() {
        let predictions: [(label: String, score: Float)] = [
            ("Unmapped synthetic label", 0.95),
        ]

        let result = SoundCategoryRegistry.normalize(predictions: predictions, topK: 3)

        XCTAssertTrue(result.topPredictions.isEmpty)
        XCTAssertTrue(result.categoryScores.isEmpty)
    }
}
