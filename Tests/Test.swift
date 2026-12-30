import AppKit

@main struct LocalTest {
    static func main() async throws {
        guard let image = NSImage(contentsOfFile: "Tests/sample.png")?
            .cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ScanError("无法载入 Tests/sample.png")
        }
        let segments = try await LocalReader.scan(image)
        let expected = [
            ("欢迎光临", "中文", 141, 62),
            ("Welcome back", "英语", 712, 59),
            ("おはようございます", "日语", 248, 175),
            ("안녕하세요", "韩语", 662, 179),
            ("Bon voyage !", "法语", 181, 294),
            ("Buenos días", "西班牙语", 691, 289),
            ("下一站", "中文", 119, 417),
            ("Next stop", "英语", 301, 418),
            ("次の駅", "日语", 504, 417),
            ("Guten Morgen", "德语", 757, 418)
        ]
        for s in segments { print(s.language, s.text) }
        var passed = segments.count == expected.count
        for (text, language, x, y) in expected {
            let center = CGPoint(x: Double(x) / Double(image.width), y: Double(y) / Double(image.height))
            guard segments.contains(where: {
                $0.text.filter { !$0.isWhitespace } == text.filter { !$0.isWhitespace }
                    && $0.language == language && $0.rect.contains(center)
            }) else {
                print("未通过", language, text)
                passed = false
                continue
            }
        }
        if !passed { exit(1) }
        print("本机识别通过，7 种语言，10 段原文及定位。")
    }
}
