// 앱 아이콘 PNG 셋 생성. 웹 favicon.svg 의 자동차를 같은 좌표로 그림
// 실행: swift ios/Tools/AppIcon.swift ios/OdoLog/Assets.xcassets/AppIcon.appiconset
import AppKit
import CoreGraphics

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

/// favicon 의 32 단위 좌표를 아이콘 한가운데로. 차가 폭의 62% 를 차지
let unit = CGFloat(size) * 0.62 / 28
func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    // 차의 가운데(16, 18) 를 캔버스 가운데로. CoreGraphics 는 y 가 위로
    CGPoint(x: CGFloat(size) / 2 + (x - 16) * unit, y: CGFloat(size) / 2 - (y - 18) * unit)
}
func polygon(_ points: [(CGFloat, CGFloat)]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: points.map { point($0.0, $0.1) })
    path.closeSubpath()
    return path
}
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
    let c = point(x, y)
    return CGPath(ellipseIn: CGRect(x: c.x - r * unit, y: c.y - r * unit, width: 2 * r * unit, height: 2 * r * unit), transform: nil)
}

/// 바탕 없는 자동차 한 장. 창문·바퀴 둘레는 투명하게 파냄
func render(background: CGColor?, car: CGColor) -> CGImage {
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(car)
    context.addPath(polygon([(2, 20), (2, 15), (8, 13.5), (12, 8), (20, 8), (24, 13.5), (30, 15), (30, 20)]))
    context.fillPath()

    context.setBlendMode(.clear)
    context.addPath(polygon([(13, 10), (19, 10), (22, 14), (10, 14)]))
    context.addPath(circle(9, 23, 5))
    context.addPath(circle(23, 23, 5))
    context.fillPath()

    context.setBlendMode(.normal)
    context.addPath(circle(9, 23, 3))
    context.addPath(circle(23, 23, 3))
    context.fillPath()

    // 바탕은 차 뒤에. 파낸 자리로 바탕이 보임
    if let background {
        context.setBlendMode(.destinationOver)
        context.setFillColor(background)
        context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    }
    return context.makeImage()!
}

func save(_ image: CGImage, _ name: String) {
    let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
}

let ink = CGColor(srgbRed: 0x17 / 255, green: 0x17 / 255, blue: 0x1A / 255, alpha: 1)
let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)

// 라이트: favicon 그대로(어두운 바탕에 흰 차). 다크: 바탕은 시스템이 깔아 투명. 틴트: 흰 차를 시스템이 물들임
save(render(background: ink, car: white), "AppIcon.png")
save(render(background: nil, car: white), "AppIcon-Dark.png")
save(render(background: nil, car: white), "AppIcon-Tinted.png")
