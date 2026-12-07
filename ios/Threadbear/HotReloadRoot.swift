import SwiftUI

extension View {
    func hotReloadable() -> some View {
        #if DEBUG && HOT_RELOAD
        HotReloadRoot { self }
        #else
        self
        #endif
    }
}

#if DEBUG && HOT_RELOAD
struct HotReloadRoot<Content: View>: View {
    @State private var revision = 0
    @ViewBuilder var content: () -> Content

    var body: some View {
        AnyView(content())
            .id(revision)
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("INJECTION_BUNDLE_NOTIFICATION"))) { _ in
                revision += 1
            }
    }
}
#endif
