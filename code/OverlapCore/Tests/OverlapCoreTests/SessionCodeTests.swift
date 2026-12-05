// AI assistance: docs/ai-assistance/2026-11-18-zachary-fitzpatrick-t19-session-models-tests.md.

import Foundation
import Testing
@testable import OverlapCore

struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed }
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

@Test func generatedCodeLengthAndAlphabet() {
    let code = SessionCode.generate()
    #expect(code.count == 6)
    let alphabetSet = Set(SessionCode.alphabet)
    // Verify all characters in generated code belong to the allowed unambiguous alphabet
    #expect(code.allSatisfy { alphabetSet.contains($0) })
}

@Test func seededRNGReproducibility() {
    var rng1 = SeededRNG(seed: 12345)
    var rng2 = SeededRNG(seed: 12345)
    let code1 = SessionCode.generate(using: &rng1)
    let code2 = SessionCode.generate(using: &rng2)
    #expect(code1 == code2)
}

@Test func sessionCodeNormalization() {
    // Verify normalization uppercases codes and strips spaces and hyphens
    #expect(SessionCode.normalize("k7m q2x") == "K7MQ2X")
    #expect(SessionCode.normalize("K7M-Q2X") == "K7MQ2X")

    // Verify rejection of ambiguous or incorrectly sized codes
    #expect(SessionCode.normalize("O0O0O0") == nil)
    #expect(SessionCode.normalize("K7MQ2") == nil)
    #expect(SessionCode.normalize("K7MQ2XX") == nil)
    #expect(SessionCode.normalize("K7M@2X") == nil)
    #expect(SessionCode.normalize("") == nil)
    #expect(SessionCode.normalize("   -  ") == nil)
}
