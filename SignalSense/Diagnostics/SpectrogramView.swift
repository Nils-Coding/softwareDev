#if DEBUG
import SwiftUI

struct SpectrogramView: View {

    let data: [Float]

    private let frames = 96
    private let bands  = 64

    var body: some View {
        GeometryReader { geo in
            if let img = makeImage(width: frames, height: bands) {
                Image(decorative: img, scale: 1, orientation: .up)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    private func makeImage(width: Int, height: Int) -> CGImage? {
        guard data.count == width * height else { return nil }

        var minVal = data[0], maxVal = data[0]
        for v in data {
            if v < minVal { minVal = v }
            if v > maxVal { maxVal = v }
        }
        let range = maxVal - minVal
        let scale = range > 0 ? 1.0 / range : 1.0

        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for t in 0..<width {
            for f in 0..<height {
                let srcIdx  = t * height + f
                let norm    = (data[srcIdx] - minVal) * scale
                let (r, g, b) = viridis(norm)

                let dstRow  = height - 1 - f
                let dstIdx  = (dstRow * width + t) * 4
                pixels[dstIdx + 0] = r
                pixels[dstIdx + 1] = g
                pixels[dstIdx + 2] = b
                pixels[dstIdx + 3] = 255
            }
        }

        let ctx = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        return ctx?.makeImage()
    }

    private func viridis(_ t: Float) -> (UInt8, UInt8, UInt8) {
        let t = max(0, min(1, t))
        let stops: [(Float, Float, Float, Float)] = [
            (0.00, 0.001, 0.000, 0.014),
            (0.15, 0.122, 0.047, 0.283),
            (0.30, 0.332, 0.060, 0.440),
            (0.45, 0.550, 0.114, 0.384),
            (0.60, 0.735, 0.216, 0.264),
            (0.75, 0.891, 0.392, 0.100),
            (0.90, 0.981, 0.644, 0.039),
            (1.00, 0.988, 0.998, 0.645),
        ]
        var lo = stops[0], hi = stops[1]
        for i in 0..<stops.count - 1 {
            if t >= stops[i].0 && t <= stops[i + 1].0 {
                lo = stops[i]; hi = stops[i + 1]; break
            }
        }
        let f = lo.0 == hi.0 ? 0 : (t - lo.0) / (hi.0 - lo.0)
        let r = lo.1 + f * (hi.1 - lo.1)
        let g = lo.2 + f * (hi.2 - lo.2)
        let b = lo.3 + f * (hi.3 - lo.3)
        return (UInt8(r * 255), UInt8(g * 255), UInt8(b * 255))
    }
}
#endif
