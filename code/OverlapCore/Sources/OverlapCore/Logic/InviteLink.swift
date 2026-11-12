import Foundation

public enum InviteLink {
    public static func url(code: String) -> URL {
        let normalizedCode = SessionCode.normalize(code) ?? code
        var components = URLComponents()
        components.scheme = "overlap"
        components.host = "join"
        components.queryItems = [URLQueryItem(name: "code", value: normalizedCode)]
        return components.url!
    }

    public static func code(from url: URL) -> String? {
        guard url.scheme?.lowercased() == "overlap",
              url.host?.lowercased() == "join" else {
            return nil
        }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              let rawCode = queryItems.first(where: { $0.name == "code" })?.value else {
            return nil
        }
        return SessionCode.normalize(rawCode)
    }

    public static func message(eventName: String, code: String) -> String {
        let normalizedCode = SessionCode.normalize(code) ?? code
        return """
        Join "\(eventName)" on Overlap!
        Session code: \(normalizedCode)
        Or open: overlap://join?code=\(normalizedCode)
        """
    }
}
