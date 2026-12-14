import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let srcPath = "/Users/Admin/.agent-theme/backup-original-design/bg.jpg"
let outDir = "/Users/Admin/.agent-theme/themes/custom"
let huePresets: [Double] = [0, 38, 115, 155, 190, 250, 310]

func loadRGBA(_ path: String) -> (width: Int, height: Int, data: [UInt8])? {
    let url = URL(fileURLWithPath: path)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let cgImg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        return nil
    }
    let w = cgImg.width
    let h = cgImg.height
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &buf,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    ctx.draw(cgImg, in: CGRect(x: 0, y: 0, width: w, height: h))
    return (w, h, buf)
}

func saveJPEG(_ buf: [UInt8], width: Int, height: Int, path: String) -> Bool {
    let cs = CGColorSpaceCreateDeviceRGB()
    var mutableBuf = buf
    guard let ctx = CGContext(
        data: &mutableBuf,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ), let cgImg = ctx.makeImage() else { return false }
    let url = URL(fileURLWithPath: path)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
        return false
    }
    let opts: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.92]
    CGImageDestinationAddImage(dest, cgImg, opts as CFDictionary)
    return CGImageDestinationFinalize(dest)
}

func savePNG(_ buf: [UInt8], width: Int, height: Int, path: String) -> Bool {
    let cs = CGColorSpaceCreateDeviceRGB()
    var mutableBuf = buf
    guard let ctx = CGContext(
        data: &mutableBuf,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ), let cgImg = ctx.makeImage() else { return false }
    let url = URL(fileURLWithPath: path)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        return false
    }
    CGImageDestinationAddImage(dest, cgImg, nil)
    return CGImageDestinationFinalize(dest)
}

@inline(__always)
func rgbToHsv(_ r: Double, _ g: Double, _ b: Double) -> (h: Double, s: Double, v: Double) {
    let mx = max(r, max(g, b))
    let mn = min(r, min(g, b))
    let d = mx - mn
    let v = mx
    let s = mx > 1e-6 ? d / mx : 0.0
    var h = 0.0
    if d > 1e-6 {
        if mx == r {
            h = ((g - b) / d).truncatingRemainder(dividingBy: 6.0)
        } else if mx == g {
            h = (b - r) / d + 2.0
        } else {
            h = (r - g) / d + 4.0
        }
        h *= 60.0
        if h < 0 { h += 360.0 }
    }
    return (h, s, v)
}

@inline(__always)
func hsvToRgb(_ h: Double, _ s: Double, _ v: Double) -> (r: Double, g: Double, b: Double) {
    let hh = ((h.truncatingRemainder(dividingBy: 360.0)) + 360.0).truncatingRemainder(dividingBy: 360.0) / 60.0
    let c = v * s
    let x = c * (1.0 - abs(hh.truncatingRemainder(dividingBy: 2.0) - 1.0))
    let m = v - c
    let (r1, g1, b1): (Double, Double, Double)
    switch Int(hh) {
    case 0: (r1, g1, b1) = (c, x, 0)
    case 1: (r1, g1, b1) = (x, c, 0)
    case 2: (r1, g1, b1) = (0, c, x)
    case 3: (r1, g1, b1) = (0, x, c)
    case 4: (r1, g1, b1) = (x, 0, c)
    default: (r1, g1, b1) = (c, 0, x)
    }
    return (r1 + m, g1 + m, b1 + m)
}

@inline(__always)
func smoothstep(_ e0: Double, _ e1: Double, _ x: Double) -> Double {
    let t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)
}

@inline(__always)
func mapYellowHue(_ h: Double) -> Double {
    var d = h - 250.0
    if d > 180.0 { d -= 360.0 }
    if d < -180.0 { d += 360.0 }
    return 48.0 + max(-8.0, min(6.0, d * 0.14))
}

guard let img = loadRGBA(srcPath) else {
    fputs("Failed to load \(srcPath)\n", stderr)
    exit(1)
}
let W = img.width
let H = img.height
let src = img.data

// 1. Detect Gemini 4-pointed star center in [0.38..0.49] x [0.24..0.44]
var sumX = 0.0
var sumY = 0.0
var sumW = 0.0
let xMin = Int(Double(W) * 0.38)
let xMax = Int(Double(W) * 0.49)
let yMin = Int(Double(H) * 0.24)
let yMax = Int(Double(H) * 0.44)
for y in yMin...yMax {
    for x in xMin...xMax {
        let i = (y * W + x) * 4
        let lum = (0.299 * Double(src[i]) + 0.587 * Double(src[i+1]) + 0.114 * Double(src[i+2])) / 255.0
        if lum > 0.88 {
            let wt = pow(lum - 0.88, 2.0)
            sumX += Double(x) * wt
            sumY += Double(y) * wt
            sumW += wt
        }
    }
}
let starX = sumW > 0 ? sumX / sumW : Double(W) * 0.435
let starY = sumW > 0 ? sumY / sumW : Double(H) * 0.350
print(String(format: "Detected star center: (%.1f, %.1f) in %dx%d", starX, starY, W, H))

for hueDeg in huePresets {
    var out = [UInt8](repeating: 255, count: W * H * 4)

    for y in 0..<H {
        let ny = Double(y) / Double(H)
        for x in 0..<W {
            let nx = Double(x) / Double(W)
            let i = (y * W + x) * 4

            let r0 = Double(src[i]) / 255.0
            let g0 = Double(src[i + 1]) / 255.0
            let b0 = Double(src[i + 2]) / 255.0
            let hsv = rgbToHsv(r0, g0, b0)

            // Skin & face protection mask (only in girl region nx >= 0.40)
            var skinMask = 0.0
            if nx >= 0.40 {
                let inWarmHue = (hsv.h <= 50.0 || hsv.h >= 312.0)
                if inWarmHue && hsv.v >= 0.38 && hsv.s >= 0.015 && hsv.s <= 0.58 && r0 >= g0 * 0.94 && r0 >= b0 * 0.86 {
                    let vWeight = smoothstep(0.38, 0.56, hsv.v)
                    let sWeight = 1.0 - smoothstep(0.40, 0.58, hsv.s)
                    let xWeight = smoothstep(0.40, 0.43, nx)
                    skinMask = vWeight * sWeight * xWeight
                }
                // Extra face/neck/eyes warm protection
                if nx >= 0.52 && nx <= 0.66 && ny >= 0.14 && ny <= 0.36 {
                    if (hsv.h <= 58.0 || hsv.h >= 302.0) && hsv.v >= 0.28 && hsv.s <= 0.64 && r0 >= g0 * 0.92 {
                        skinMask = max(skinMask, 0.96)
                    }
                }
            }

            // Hue-rotated cosmic color
            var rRot = r0
            var gRot = g0
            var bRot = b0
            if hueDeg == 190.0 {
                let targetH = mapYellowHue(hsv.h)
                let satBoost = min(1.0, hsv.s * 1.15)
                let valLift = min(1.0, pow(hsv.v, 0.92))
                let rgbRot = hsvToRgb(targetH, satBoost, valLift)
                rRot = rgbRot.r
                gRot = rgbRot.g
                bRot = rgbRot.b
            } else if hueDeg != 0.0 {
                let satBoost = min(1.0, hsv.s * 1.08)
                let rgbRot = hsvToRgb(hsv.h + hueDeg, satBoost, hsv.v)
                rRot = rgbRot.r
                gRot = rgbRot.g
                bRot = rgbRot.b
            }

            // Fair/white skin lift (unrotated + slightly brighter & cleaner)
            var skinLiftedR = min(1.0, r0 * 1.04 + 0.015)
            var skinLiftedG = min(1.0, g0 * 1.045 + 0.014)
            var skinLiftedB = min(1.0, b0 * 1.045 + 0.014)
            if hueDeg == 190.0 {
                let skinLum = 0.299 * r0 + 0.587 * g0 + 0.114 * b0
                let whiteStrength = 1.0 - smoothstep(0.28, 0.44, hsv.s)
                let wR = min(1.0, (0.68 * r0 + 0.32 * skinLum) * 1.085 + 0.042)
                let wG = min(1.0, (0.68 * g0 + 0.32 * skinLum) * 1.085 + 0.042)
                let wB = min(1.0, (0.68 * b0 + 0.32 * skinLum) * 1.085 + 0.042)
                skinLiftedR = skinLiftedR * (1.0 - whiteStrength) + wR * whiteStrength
                skinLiftedG = skinLiftedG * (1.0 - whiteStrength) + wG * whiteStrength
                skinLiftedB = skinLiftedB * (1.0 - whiteStrength) + wB * whiteStrength
            }

            let r = rRot * (1.0 - skinMask) + skinLiftedR * skinMask
            let g = gRot * (1.0 - skinMask) + skinLiftedG * skinMask
            let b = bRot * (1.0 - skinMask) + skinLiftedB * skinMask

            out[i] = UInt8(max(0, min(255, Int((r * 255.0).rounded()))))
            out[i + 1] = UInt8(max(0, min(255, Int((g * 255.0).rounded()))))
            out[i + 2] = UInt8(max(0, min(255, Int((b * 255.0).rounded()))))
            out[i + 3] = 255
        }
    }

    let outPath = "\(outDir)/bg_hue_\(Int(hueDeg)).jpg"
    if saveJPEG(out, width: W, height: H, path: outPath) {
        print("Saved \(outPath)")
    } else {
        fputs("Failed to save \(outPath)\n", stderr)
        exit(1)
    }
}

// Pixel-exact connected-component extraction of the original Gemini star from bg.jpg
let bx0 = 1005
let bx1 = 1220
let by0 = 390
let by1 = 632
let bw = bx1 - bx0 + 1
let bh = by1 - by0 + 1

let sCx = 1106.0
let sCy = 496.0
let theta = -10.8 * Double.pi / 180.0
let cosT = cos(theta)
let sinT = sin(theta)

@inline(__always)
func inStarEnvelope(_ x: Int, _ y: Int) -> Bool {
    let dx = Double(x) - sCx
    let dy = Double(y) - sCy
    let u = dx * cosT + dy * sinT
    let v = -dx * sinT + dy * cosT
    if abs(u) > 102.0 || abs(v) > 130.0 { return false }
    let val = pow(abs(u) / 102.0, 0.58) + pow(abs(v) / 130.0, 0.58)
    return val <= 1.02
}

var cand = [Bool](repeating: false, count: bw * bh)
for ly in 0..<bh {
    let y = by0 + ly
    for lx in 0..<bw {
        let x = bx0 + lx
        if !inStarEnvelope(x, y) { continue }
        let i = (y * W + x) * 4
        let r0 = Double(src[i]) / 255.0
        let g0 = Double(src[i + 1]) / 255.0
        let b0 = Double(src[i + 2]) / 255.0
        let origLum = 0.299 * r0 + 0.587 * g0 + 0.114 * b0
        let hsv = rgbToHsv(r0, g0, b0)
        if (origLum > 0.64 && hsv.s < 0.44) || origLum > 0.74 {
            cand[ly * bw + lx] = true
        }
    }
}

// 4-connected BFS flood-fill from star center (1106, 496)
var visited = [Bool](repeating: false, count: bw * bh)
var queue = [(Int, Int)]()
queue.reserveCapacity(bw * bh)
let seedLx = 1106 - bx0
let seedLy = 496 - by0
if cand[seedLy * bw + seedLx] {
    visited[seedLy * bw + seedLx] = true
    queue.append((seedLx, seedLy))
}
var head = 0
let dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
while head < queue.count {
    let (cx, cy) = queue[head]
    head += 1
    for (dx, dy) in dirs {
        let nx = cx + dx
        let ny = cy + dy
        if nx >= 0 && nx < bw && ny >= 0 && ny < bh {
            let idx = ny * bw + nx
            if cand[idx] && !visited[idx] {
                visited[idx] = true
                queue.append((nx, ny))
            }
        }
    }
}

// Interior hole fill via border BFS on !visited
var outside = [Bool](repeating: false, count: bw * bh)
var outQ = [(Int, Int)]()
outQ.reserveCapacity(bw * bh)
for lx in 0..<bw {
    for ly in [0, bh - 1] {
        let idx = ly * bw + lx
        if !visited[idx] && !outside[idx] {
            outside[idx] = true
            outQ.append((lx, ly))
        }
    }
}
for ly in 0..<bh {
    for lx in [0, bw - 1] {
        let idx = ly * bw + lx
        if !visited[idx] && !outside[idx] {
            outside[idx] = true
            outQ.append((lx, ly))
        }
    }
}
var outHead = 0
while outHead < outQ.count {
    let (cx, cy) = outQ[outHead]
    outHead += 1
    for (dx, dy) in dirs {
        let nx = cx + dx
        let ny = cy + dy
        if nx >= 0 && nx < bw && ny >= 0 && ny < bh {
            let idx = ny * bw + nx
            if !visited[idx] && !outside[idx] {
                outside[idx] = true
                outQ.append((nx, ny))
            }
        }
    }
}

var starSolid = [Bool](repeating: false, count: bw * bh)
for idx in 0..<(bw * bh) {
    starSolid[idx] = !outside[idx]
}

// Dilate starSolid by 2 pixels for anti-aliased edge zone
var starEdgeZone = [Bool](repeating: false, count: bw * bh)
for ly in 0..<bh {
    for lx in 0..<bw {
        if starSolid[ly * bw + lx] { continue }
        var near = false
        for dy in -2...2 {
            for dx in -2...2 {
                let nx = lx + dx
                let ny = ly + dy
                if nx >= 0 && nx < bw && ny >= 0 && ny < bh && starSolid[ny * bw + nx] {
                    near = true
                    break
                }
            }
            if near { break }
        }
        if near { starEdgeZone[ly * bw + lx] = true }
    }
}

var starAlpha = [Double](repeating: 0.0, count: bw * bh)
for ly in 0..<bh {
    let y = by0 + ly
    for lx in 0..<bw {
        let x = bx0 + lx
        let lIdx = ly * bw + lx
        if starSolid[lIdx] {
            starAlpha[lIdx] = 1.0
        } else if starEdgeZone[lIdx] {
            let i = (y * W + x) * 4
            let origLum = (0.299 * Double(src[i]) + 0.587 * Double(src[i + 1]) + 0.114 * Double(src[i + 2])) / 255.0
            starAlpha[lIdx] = smoothstep(0.54, 0.68, origLum)
        }
    }
}

// Separable Gaussian blur (sigma = 15.0, radius = 45) for subtle star-shaped halo
let pad = 64
let hx0 = max(0, bx0 - pad)
let hx1 = min(W - 1, bx1 + pad)
let hy0 = max(0, by0 - pad)
let hy1 = min(H - 1, by1 + pad)
let hw = hx1 - hx0 + 1
let hh = hy1 - hy0 + 1

var haloSrc = [Double](repeating: 0.0, count: hw * hh)
for ly in 0..<bh {
    let y = by0 + ly
    let hy = y - hy0
    for lx in 0..<bw {
        let x = bx0 + lx
        let hx = x - hx0
        haloSrc[hy * hw + hx] = starAlpha[ly * bw + lx]
    }
}

let sigma = 15.0
let radius = 45
var kernel = [Double](repeating: 0.0, count: radius * 2 + 1)
var kSum = 0.0
for k in -radius...radius {
    let w = exp(-(Double(k * k)) / (2.0 * sigma * sigma))
    kernel[k + radius] = w
    kSum += w
}
for idx in 0..<kernel.count { kernel[idx] /= kSum }

var haloTmp = [Double](repeating: 0.0, count: hw * hh)
for hy in 0..<hh {
    for hx in 0..<hw {
        var acc = 0.0
        for k in -radius...radius {
            let sx = max(0, min(hw - 1, hx + k))
            acc += haloSrc[hy * hw + sx] * kernel[k + radius]
        }
        haloTmp[hy * hw + hx] = acc
    }
}
var haloMap = [Double](repeating: 0.0, count: hw * hh)
for hy in 0..<hh {
    for hx in 0..<hw {
        var acc = 0.0
        for k in -radius...radius {
            let sy = max(0, min(hh - 1, hy + k))
            acc += haloTmp[sy * hw + hx] * kernel[k + radius]
        }
        haloMap[hy * hw + hx] = acc
    }
}

// Extract the two orbital rings around the Gemini star (excluding hair/sleeve/arm/skin)
let rx0 = 840
let rx1 = 1350
let ry0 = 255
let ry1 = 790
let rw = rx1 - rx0 + 1
let rh = ry1 - ry0 + 1

let t1 = -21.0 * Double.pi / 180.0
let cos1 = cos(t1)
let sin1 = sin(t1)
let t2 = 68.0 * Double.pi / 180.0
let cos2 = cos(t2)
let sin2 = sin(t2)

var ringAlpha = [Double](repeating: 0.0, count: rw * rh)
for ry in 0..<rh {
    let y = ry0 + ry
    let lowerT = smoothstep(530.0, 650.0, Double(y))
    let lumLo = 0.24 - 0.04 * lowerT
    let lumHi = 0.56 - 0.12 * lowerT
    let brLo = 0.95 + 0.13 * lowerT
    let brHi = 1.08 + 0.16 * lowerT
    for rx in 0..<rw {
        let x = rx0 + rx
        let rightFade = 1.0 - smoothstep(1275.0, 1335.0, Double(x))
        let topHairFade = 1.0 - smoothstep(1235.0, 1295.0, Double(x)) * (1.0 - smoothstep(420.0, 480.0, Double(y)))
        let sleeveFade = 1.0 - smoothstep(1225.0, 1285.0, Double(x)) * smoothstep(575.0, 650.0, Double(y))
        let bottomFade = 1.0 - smoothstep(710.0, 765.0, Double(y))

        let dx1 = Double(x) - 1092.0
        let dy1 = Double(y) - 502.0
        let u1 = dx1 * cos1 + dy1 * sin1
        let v1 = -dx1 * sin1 + dy1 * cos1
        let e1 = sqrt((u1 / 232.0) * (u1 / 232.0) + (v1 / 74.0) * (v1 / 74.0))
        let band1 = 1.0 - smoothstep(0.11, 0.24, abs(e1 - 1.0))

        let dx2 = Double(x) - 1098.0
        let dy2 = Double(y) - 504.0
        let u2 = dx2 * cos2 + dy2 * sin2
        let v2 = -dx2 * sin2 + dy2 * cos2
        let e2 = sqrt((u2 / 228.0) * (u2 / 228.0) + (v2 / 122.0) * (v2 / 122.0))
        let band2 = 1.0 - smoothstep(0.11, 0.25, abs(e2 - 1.0))

        let ringBand = max(band1, band2) * rightFade * topHairFade * sleeveFade * bottomFade
        if ringBand <= 0.002 { continue }

        let i = (y * W + x) * 4
        let r0 = Double(src[i]) / 255.0
        let g0 = Double(src[i + 1]) / 255.0
        let b0 = Double(src[i + 2]) / 255.0
        let origLum = 0.299 * r0 + 0.587 * g0 + 0.114 * b0
        let hsv = rgbToHsv(r0, g0, b0)
        let nx = Double(x) / Double(W)
        if nx >= 0.40 && (hsv.h <= 52.0 || hsv.h >= 310.0) && hsv.v >= 0.35 && r0 >= b0 * 0.96 {
            continue
        }
        let brRatio = b0 / max(0.01, r0)
        let coolMask = smoothstep(brLo, brHi, brRatio)
        ringAlpha[ry * rw + rx] = min(0.92, smoothstep(lumLo, lumHi, origLum) * coolMask * ringBand)
    }
}

// Fast 2-pass separable Gaussian blur (sigma = 6.0, radius = 18) for orbital ring glow
let rSigma = 6.0
let rRad = 18
var rKernel = [Double](repeating: 0.0, count: rRad * 2 + 1)
var rkSum = 0.0
for k in -rRad...rRad {
    let w = exp(-(Double(k * k)) / (2.0 * rSigma * rSigma))
    rKernel[k + rRad] = w
    rkSum += w
}
for idx in 0..<rKernel.count { rKernel[idx] /= rkSum }

var ringTmp = [Double](repeating: 0.0, count: rw * rh)
for ry in 0..<rh {
    for rx in 0..<rw {
        var acc = 0.0
        for k in -rRad...rRad {
            let sx = max(0, min(rw - 1, rx + k))
            acc += ringAlpha[ry * rw + sx] * rKernel[k + rRad]
        }
        ringTmp[ry * rw + rx] = acc
    }
}
var ringHaloMap = [Double](repeating: 0.0, count: rw * rh)
for ry in 0..<rh {
    for rx in 0..<rw {
        var acc = 0.0
        for k in -rRad...rRad {
            let sy = max(0, min(rh - 1, ry + k))
            acc += ringTmp[sy * rw + rx] * rKernel[k + rRad]
        }
        ringHaloMap[ry * rw + rx] = acc
    }
}

let ux0 = min(hx0, rx0)
let ux1 = max(hx1, rx1)
let uy0 = min(hy0, ry0)
let uy1 = max(hy1, ry1)

var verifyLeftStar: [UInt8]? = nil
var verifyRightStar: [UInt8]? = nil

for hueDeg in huePresets {
    var starBuf = [UInt8](repeating: 0, count: W * H * 4)
    let haloRgb = hueDeg == 190.0
        ? hsvToRgb(48.0, 0.72, 1.0)
        : hsvToRgb(220.0 + hueDeg, 0.55, 1.0)

    for y in uy0...uy1 {
        for x in ux0...ux1 {
            var sA = 0.0
            if x >= bx0 && x <= bx1 && y >= by0 && y <= by1 {
                sA = starAlpha[(y - by0) * bw + (x - bx0)]
            }
            var shA = 0.0
            if x >= hx0 && x <= hx1 && y >= hy0 && y <= hy1 {
                shA = min(0.30, haloMap[(y - hy0) * hw + (x - hx0)] * 0.34)
            }
            var rA = 0.0
            var rhA = 0.0
            if x >= rx0 && x <= rx1 && y >= ry0 && y <= ry1 {
                let rIdx = (y - ry0) * rw + (x - rx0)
                if sA < 0.99 {
                    rA = ringAlpha[rIdx]
                }
                rhA = min(0.20, ringHaloMap[rIdx] * 0.26)
            }
            let hA = max(shA, rhA)
            if sA <= 0.0 && rA <= 0.0 && hA <= 0.002 { continue }

            let i = (y * W + x) * 4
            let r0 = Double(src[i]) / 255.0
            let g0 = Double(src[i + 1]) / 255.0
            let b0 = Double(src[i + 2]) / 255.0
            let hsv = rgbToHsv(r0, g0, b0)
            let hRot = hueDeg == 190.0 ? mapYellowHue(hsv.h) : (hsv.h + hueDeg)

            var rr = 1.0, rg = 1.0, rb = 1.0
            if rA > 0.0 {
                let vRing = min(1.0, pow(hsv.v, 0.56) * 1.12)
                let sRing = hueDeg == 190.0 ? min(1.0, hsv.s * 0.95) : min(1.0, hsv.s * 0.88)
                let ringRgb = hsvToRgb(hRot, sRing, vRing)
                rr = ringRgb.r; rg = ringRgb.g; rb = ringRgb.b
            }

            var sr = 1.0, sg = 1.0, sb = 1.0
            if sA > 0.0 {
                let vCrystal = min(1.0, pow(hsv.v, 0.58) * 1.08)
                let sCrystal = hueDeg == 190.0 ? min(1.0, hsv.s * 0.95) : min(1.0, hsv.s * 0.85)
                let cRgb = hsvToRgb(hRot, sCrystal, vCrystal)
                sr = cRgb.r; sg = cRgb.g; sb = cRgb.b
            }

            // Composite back-to-front (premultiplied): halo -> ring -> star
            var outA = hA
            var outR = haloRgb.r * hA
            var outG = haloRgb.g * hA
            var outB = haloRgb.b * hA

            if rA > 0.0 {
                outR = rr * rA + outR * (1.0 - rA)
                outG = rg * rA + outG * (1.0 - rA)
                outB = rb * rA + outB * (1.0 - rA)
                outA = rA + outA * (1.0 - rA)
            }
            if sA > 0.0 {
                outR = sr * sA + outR * (1.0 - sA)
                outG = sg * sA + outG * (1.0 - sA)
                outB = sb * sA + outB * (1.0 - sA)
                outA = sA + outA * (1.0 - sA)
            }

            starBuf[i] = UInt8(max(0, min(255, Int((outR * 255.0).rounded()))))
            starBuf[i + 1] = UInt8(max(0, min(255, Int((outG * 255.0).rounded()))))
            starBuf[i + 2] = UInt8(max(0, min(255, Int((outB * 255.0).rounded()))))
            starBuf[i + 3] = UInt8(max(0, min(255, Int((outA * 255.0).rounded()))))
        }
    }

    if Int(hueDeg) == 0 { verifyLeftStar = starBuf }
    if Int(hueDeg) == 190 { verifyRightStar = starBuf }

    let starOutPath = "\(outDir)/star_hue_\(Int(hueDeg)).png"
    if savePNG(starBuf, width: W, height: H, path: starOutPath) {
        print("Saved \(starOutPath)")
    } else {
        fputs("Failed to save \(starOutPath)\n", stderr)
        exit(1)
    }
}

// Side-by-side verification image (1120x540): Left = hue 0 (blue), Right = hue 190 (golden-yellow)
if let bg0 = loadRGBA("\(outDir)/bg_hue_0.jpg")?.data,
   let bg190 = loadRGBA("\(outDir)/bg_hue_190.jpg")?.data,
   let st0 = verifyLeftStar,
   let st190 = verifyRightStar {
    let vPanel = 580
    let vDiv = 40
    let vOutW = vPanel * 2 + vDiv
    let vOutH = vPanel
    let vCropX0 = 1095 - vPanel / 2
    let vCropY0 = 508 - vPanel / 2
    var verifyBuf = [UInt8](repeating: 255, count: vOutW * vOutH * 4)
    for y in 0..<vOutH {
        for x in 0..<vOutW {
            let vi = (y * vOutW + x) * 4
            verifyBuf[vi] = 5; verifyBuf[vi + 1] = 7; verifyBuf[vi + 2] = 18; verifyBuf[vi + 3] = 255
        }
    }
    func dimBg(_ buf: [UInt8], _ si: Int) -> (Double, Double, Double) {
        var dr = (Double(buf[si]) / 255.0) * 0.68
        var dg = (Double(buf[si + 1]) / 255.0) * 0.68
        var db = (Double(buf[si + 2]) / 255.0) * 0.68
        dr = dr * 0.78 + (6.0 / 255.0) * 0.22
        dg = dg * 0.78 + (8.0 / 255.0) * 0.22
        db = db * 0.78 + (22.0 / 255.0) * 0.22
        dr = dr * 0.40 + (8.0 / 255.0) * 0.60
        dg = dg * 0.40 + (11.0 / 255.0) * 0.60
        db = db * 0.40 + (26.0 / 255.0) * 0.60
        return (dr, dg, db)
    }
    for py in 0..<vPanel {
        let sy = max(0, min(H - 1, vCropY0 + py))
        for px in 0..<vPanel {
            let sx = max(0, min(W - 1, vCropX0 + px))
            let si = (sy * W + sx) * 4

            let (lDr, lDg, lDb) = dimBg(bg0, si)
            let lA = Double(st0[si + 3]) / 255.0
            let lr = lDr * (1.0 - lA) + Double(st0[si]) / 255.0
            let lg = lDg * (1.0 - lA) + Double(st0[si + 1]) / 255.0
            let lb = lDb * (1.0 - lA) + Double(st0[si + 2]) / 255.0
            let li = (py * vOutW + px) * 4
            verifyBuf[li] = UInt8(max(0, min(255, Int((lr * 255.0).rounded()))))
            verifyBuf[li + 1] = UInt8(max(0, min(255, Int((lg * 255.0).rounded()))))
            verifyBuf[li + 2] = UInt8(max(0, min(255, Int((lb * 255.0).rounded()))))
            verifyBuf[li + 3] = 255

            let (rDr, rDg, rDb) = dimBg(bg190, si)
            let rA = Double(st190[si + 3]) / 255.0
            let rr = rDr * (1.0 - rA) + Double(st190[si]) / 255.0
            let rg = rDg * (1.0 - rA) + Double(st190[si + 1]) / 255.0
            let rb = rDb * (1.0 - rA) + Double(st190[si + 2]) / 255.0
            let ri = (py * vOutW + (vPanel + vDiv + px)) * 4
            verifyBuf[ri] = UInt8(max(0, min(255, Int((rr * 255.0).rounded()))))
            verifyBuf[ri + 1] = UInt8(max(0, min(255, Int((rg * 255.0).rounded()))))
            verifyBuf[ri + 2] = UInt8(max(0, min(255, Int((rb * 255.0).rounded()))))
            verifyBuf[ri + 3] = 255
        }
    }
    let verifyPath = "/Users/Admin/.gemini/antigravity/brain/d3a40b47-cf00-4234-b85e-fcb2ea759c0f/scratch/star_verify.png"
    if savePNG(verifyBuf, width: vOutW, height: vOutH, path: verifyPath) {
        print("Saved \(verifyPath)")
    }
}
