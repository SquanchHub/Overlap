import SwiftUI

@main
struct OverlapApp: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 16) {
                Image(systemName: "square.on.square").font(.system(size: 44))
                Text("Overlap").font(.largeTitle.bold())
                Text("Find a time that works for everyone.").foregroundStyle(.secondary)
            }.padding()
        }
    }
}
