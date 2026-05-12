import Accelerate
import Foundation

final class AudioDenoiser {

    static let energyGateRMS: Float = 0.0008

    static let agcTargetRMS: Float = 0.10

    static let agcMaxGain: Float = 30.0

    static let agcMinGain: Float = 1.0

    private static let agcUpdateRate: Float = 0.08

    private let b0: Float, b1: Float, b2: Float
    private let a1: Float, a2: Float

    private var x1: Float = 0
    private var x2: Float = 0
    private var y1: Float = 0
    private var y2: Float = 0

    private(set) var currentGain: Float = 1.0

    private(set) var lastInputRMS: Float = 0

    init(sampleRate: Float = 16_000, cutoffHz: Float = 100, q: Float = 0.7071) {
        let w0 = 2 * .pi * cutoffHz / sampleRate
        let cosW = cos(w0)
        let alpha = sin(w0) / (2 * q)

        let b0r =  (1 + cosW) / 2
        let b1r = -(1 + cosW)
        let b2r =  (1 + cosW) / 2
        let a0r =  1 + alpha
        let a1r = -2 * cosW
        let a2r =  1 - alpha

        self.b0 = b0r / a0r
        self.b1 = b1r / a0r
        self.b2 = b2r / a0r
        self.a1 = a1r / a0r
        self.a2 = a2r / a0r
    }

    func reset() {
        x1 = 0; x2 = 0; y1 = 0; y2 = 0
        currentGain = 1.0
        lastInputRMS = 0
    }

    func filterInPlace(_ samples: inout [Float]) {
        var lx1 = x1, lx2 = x2, ly1 = y1, ly2 = y2
        let lb0 = b0, lb1 = b1, lb2 = b2, la1 = a1, la2 = a2
        for i in 0..<samples.count {
            let x = samples[i]
            let y = lb0 * x + lb1 * lx1 + lb2 * lx2 - la1 * ly1 - la2 * ly2
            lx2 = lx1; lx1 = x
            ly2 = ly1; ly1 = y
            samples[i] = y
        }
        x1 = lx1; x2 = lx2; y1 = ly1; y2 = ly2
    }

    func applyAGC(_ samples: inout [Float]) {
        let raw = AudioDenoiser.rms(samples)
        lastInputRMS = raw

        if raw > AudioDenoiser.energyGateRMS {
            let desired = max(
                AudioDenoiser.agcMinGain,
                min(AudioDenoiser.agcMaxGain, AudioDenoiser.agcTargetRMS / max(raw, 1e-6))
            )
            currentGain += (desired - currentGain) * AudioDenoiser.agcUpdateRate
        }

        var g = currentGain
        samples.withUnsafeMutableBufferPointer { buf in
            vDSP_vsmul(buf.baseAddress!, 1, &g, buf.baseAddress!, 1, vDSP_Length(buf.count))
        }
    }

    static func rms(_ samples: [Float]) -> Float {
        var meanSq: Float = 0
        vDSP_measqv(samples, 1, &meanSq, vDSP_Length(samples.count))
        return sqrt(meanSq)
    }
}
