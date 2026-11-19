import Foundation

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t20-service-contracts.md.
enum SessionError: Error, Equatable, Sendable {
  case notFound, offline, full, codeGenerationFailed
  case unauthenticated, unavailable, invalidInput, noAccess, malformedData
}
