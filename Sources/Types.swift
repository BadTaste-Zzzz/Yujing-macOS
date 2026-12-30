import AppKit

struct Segment: Identifiable {
    let id = UUID()
    var text: String
    var language: String
    // Unit coordinates, origin at the top left of the screenshot.
    var rect: CGRect
}

struct ScanError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}
