import SwiftUI

@main
struct CouponRedeemerApp: App {
    @StateObject private var store = CouponStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
