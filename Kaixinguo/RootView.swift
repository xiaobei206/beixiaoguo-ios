import KaixinguoKit
import SwiftUI

/// RootView is the app's tabs: a tab bar on iPhone, a sidebar on iPad.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("beixiaoguo.handoff.receiveEnabled") private var handoffReceiveEnabled = false
    @State private var handoffReceiver = PhoneHandoffReceiver()
    @State private var launching = true // until the first frame is up

    var body: some View {
        @Bindable var router = router
        @Bindable var player = model.player
        TabView(selection: $router.tab) {
            Tab("推荐", systemImage: "house", value: Router.Tab.discover) {
                stack(.discover) { DiscoverView() }
            }
            Tab("排行榜", systemImage: "chart.bar", value: Router.Tab.rank) {
                stack(.rank) { RankView() }
            }
            Tab("新剧", systemImage: "calendar", value: Router.Tab.new) {
                stack(.new) { NewReleasesView() }
            }
            Tab("我的", systemImage: "star", value: Router.Tab.mine) {
                stack(.mine) { MineView() }
            }
            Tab(value: Router.Tab.search, role: .search) {
                stack(.search) { SearchView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .fullScreenCover(isPresented: Binding(get: { player.isPresented }, set: { if !$0 { player.leave() } })) {
            PlayerScreen()
                .environment(model)
                .environment(router)
        }
        // A player the app opens again where it was left is there from the
        // start, rather than sliding up over the page under it.
        .transaction { if launching { $0.disablesAnimations = true } }
        .task { launching = false }
        .onAppear { syncHandoffReceiver() }
        .onChange(of: scenePhase) { _, _ in syncHandoffReceiver() }
        .onChange(of: handoffReceiveEnabled) { _, _ in syncHandoffReceiver() }
    }

    private func stack(_ tab: Router.Tab, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(tab)) {
            root().navigationDestination(for: Route.self) { route in
                switch route {
                case .series(let id):
                    SeriesView(id: id)
                }
            }
        }
    }

    private func syncHandoffReceiver() {
        handoffReceiver.onPlay = { request, completion in
            Task { @MainActor in
                model.player.play(request.seriesID, request.episode, start: Double(request.positionMs) / 1000.0)
                for _ in 0..<300 {
                    switch model.player.state {
                    case .playing:
                        completion(true, "电视已开始播放第 \(request.episode) 集")
                        return
                    case .failed(let message):
                        completion(false, message)
                        return
                    default:
                        break
                    }
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
                completion(false, "播放启动超时，电视未确认开始播放")
            }
        }
        handoffReceiver.onError = { message in NSLog("接力服务启动失败：%@", message) }
        if scenePhase == .active && handoffReceiveEnabled { handoffReceiver.start() }
        else { handoffReceiver.stop() }
    }
}
