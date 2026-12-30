import Vision
import NaturalLanguage

enum LocalReader {
    static func scan(_ image: CGImage) async throws -> [Segment] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0.004
        if #available(macOS 13, *) {
            request.automaticallyDetectsLanguage = true
        } else {
            let supported = try request.supportedRecognitionLanguages()
            request.recognitionLanguages = supported.filter { $0.hasPrefix("zh") } + supported.filter { !$0.hasPrefix("zh") }
        }
        try VNImageRequestHandler(cgImage: image).perform([request])
        var items: [Segment] = []
        for observation in request.results ?? [] {
            try Task.checkCancellation()
            guard let line = observation.topCandidates(1).first else { continue }
            let text = line.string
            let spans = ranges(in: text)
            let parts = spans.compactMap { range -> Segment? in
                guard let box = try? line.boundingBox(for: range)?.boundingBox else { return nil }
                return segment(String(text[range]), box, confident: line.confidence >= 0.4)
            }
            if parts.count == spans.count {
                items += parts
            } else if let whole = segment(text, observation.boundingBox, confident: false) {
                items.append(whole)
            }
        }
        return items
    }

    // Keep punctuation with its phrase, and split on script changes such as 中文 / English.
    private static func ranges(in text: String) -> [Range<String.Index>] {
        let tagger = NLTagger(tagSchemes: [.script])
        tagger.string = text
        var starts = [text.startIndex]
        var previous: NLTag?
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .script,
                             options: [.omitWhitespace, .omitPunctuation]) { tag, range in
            if let tag {
                if let previous, tag != previous { starts.append(range.lowerBound) }
                previous = tag
            }
            return true
        }
        return zip(starts, starts.dropFirst() + [text.endIndex]).compactMap { start, end in
            var upper = end
            while upper > start && text[text.index(before: upper)].isWhitespace { text.formIndex(before: &upper) }
            return start < upper ? start..<upper : nil
        }
    }

    private static func segment(_ text: String, _ box: CGRect, confident: Bool) -> Segment? {
        let rect = CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !rect.isEmpty else { return nil }
        var language = "待确认"
        if !text.contains(where: { $0.isLetter }) {
            language = "数字或符号"
        } else if confident {
            let recognizer = NLLanguageRecognizer()
            recognizer.processString(text)
            if let (best, score) = recognizer.languageHypotheses(withMaximum: 1).first,
               score >= 0.45, best != .undetermined {
                language = Locale(identifier: "zh_CN").localizedString(forLanguageCode: best.rawValue) ?? language
            }
        }
        return Segment(text: text, language: language, rect: rect)
    }
}
