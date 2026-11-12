import Foundation

public enum SessionCode {
    public static let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
    public static let length = 6

    public static func generate<R: RandomNumberGenerator>(using rng: inout R) -> String {
        var code = ""
        code.reserveCapacity(length)
        for _ in 0..<length {
            let char = alphabet.randomElement(using: &rng)!
            code.append(char)
        }
        return code
    }

    public static func generate() -> String {
        var rng = SystemRandomNumberGenerator()
        return generate(using: &rng)
    }

    public static func normalize(_ input: String) -> String? {
        let upper = input.uppercased()
        let cleaned = upper.filter { $0 != " " && $0 != "-" }
        guard cleaned.count == length else { return nil }
        let alphabetSet = Set(alphabet)
        guard cleaned.allSatisfy({ alphabetSet.contains($0) }) else { return nil }
        return cleaned
    }
}
