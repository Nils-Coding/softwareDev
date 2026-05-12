import AVFoundation
import Foundation
import SSLAM

enum SSLAMModelCatalog {
    static let name = "SSLAM_AS2M_Finetuned"
    static let downloadURL = URL(
        string: "https://s3.endlesssource.org/uploads/2026/05/09/595c5f6c-86f6-4545-9f79-e22a1e7a237b-SSLAMModel-FP16/SSLAMModel-FP16.mlpackage.zip"
    )!
}

struct SSLAMClassificationOutput {
    let predictions: [(label: String, score: Float)]

    var topPredictions: [(label: String, score: Float)] {
        Array(predictions.prefix(5))
    }
}

final class SSLAMDetectionBackend {
    private let classifier: SSLAMClassifier

    init(classifier: SSLAMClassifier) {
        self.classifier = classifier
    }

    static func isModelInstalled() async -> Bool {
        await SSLAMClassifier.modelURL(SSLAMModelCatalog.name) != nil
    }

    static func loadInstalledModel() async throws -> SSLAMDetectionBackend {
        let classifier = try await SSLAMClassifier.loadModel(SSLAMModelCatalog.name)
        return SSLAMDetectionBackend(classifier: classifier)
    }

    func classify(samples: [Float]) async throws -> SSLAMClassificationOutput {
        let buffer = try Self.makePCMBuffer(samples: samples)
        let results = try await classifier.classify(buffer, topK: 527)
        return SSLAMClassificationOutput(
            predictions: results.map { ($0.label, $0.confidence) }
        )
    }

    private static func makePCMBuffer(samples: [Float]) throws -> AVAudioPCMBuffer {
        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 16_000,
            channels: 1,
            interleaved: false
        ) else {
            throw SSLAMDetectionBackendError.formatUnavailable
        }

        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: AVAudioFrameCount(samples.count)
        ) else {
            throw SSLAMDetectionBackendError.bufferUnavailable
        }

        buffer.frameLength = AVAudioFrameCount(samples.count)
        guard let channel = buffer.floatChannelData?[0] else {
            throw SSLAMDetectionBackendError.channelDataUnavailable
        }

        samples.withUnsafeBufferPointer { source in
            if let baseAddress = source.baseAddress {
                channel.update(from: baseAddress, count: source.count)
            }
        }

        return buffer
    }
}

enum SSLAMDetectionBackendError: LocalizedError {
    case formatUnavailable
    case bufferUnavailable
    case channelDataUnavailable

    var errorDescription: String? {
        switch self {
        case .formatUnavailable:
            return "Could not create the SSLAM audio format."
        case .bufferUnavailable:
            return "Could not create the SSLAM audio buffer."
        case .channelDataUnavailable:
            return "Could not access SSLAM audio samples."
        }
    }
}
