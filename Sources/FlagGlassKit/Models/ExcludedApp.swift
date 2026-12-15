/// An app that hides the overlay while it is frontmost.
public struct ExcludedApp: Codable, Hashable, Identifiable, Sendable {
    public let bundleID: String
    public let name: String

    public var id: String { bundleID }

    public init(bundleID: String, name: String) {
        self.bundleID = bundleID
        self.name = name
    }
}
