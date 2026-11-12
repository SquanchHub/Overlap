import Foundation

public struct Session: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var code: String
    public var hostId: String
    public var participantIds: [String]
    public var grid: GridSpec
    public var createdAt: Date
    public var finalSlot: Int?
    public var finalizedAt: Date?

    public init(
        id: String,
        name: String,
        code: String,
        hostId: String,
        participantIds: [String],
        grid: GridSpec,
        createdAt: Date,
        finalSlot: Int? = nil,
        finalizedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.code = code
        self.hostId = hostId
        self.participantIds = participantIds
        self.grid = grid
        self.createdAt = createdAt
        self.finalSlot = finalSlot
        self.finalizedAt = finalizedAt
    }
}
