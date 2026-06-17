import SwiftUI

struct AppRootView: View {
    @StateObject private var viewModel = AppViewModel(store: JSONEchoStateStore())

    var body: some View {
        ZStack {
            EchoBackground()
            switch viewModel.loadState {
            case .loading:
                ProgressView("Loading your path...")
                    .tint(EchoColor.cyan)
                    .foregroundStyle(.white)
            case .failed(let message):
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(EchoColor.gold)
                    Text(message)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                    EchoButton(title: "Try Again", systemImage: "arrow.clockwise") {
                        viewModel.retryLoad()
                    }
                }
                .padding(28)
            case .ready:
                RootTabsView()
                    .environmentObject(viewModel)
            }
        }
        .task {
            viewModel.load()
        }
        .alert("Echo Path", isPresented: Binding(
            get: { viewModel.bannerMessage != nil },
            set: { if !$0 { viewModel.bannerMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.bannerMessage = nil }
        } message: {
            Text(viewModel.bannerMessage ?? "")
        }
    }
}

struct RootTabsView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var selectedTab: EchoTab = .pathTree

    var body: some View {
        TabView(selection: $selectedTab) {
            PathTreeScreen(selectedTab: $selectedTab)
                .tabItem {
                    Label("Path Tree", systemImage: "point.3.connected.trianglepath.dotted")
                }
                .tag(EchoTab.pathTree)

            InnerCircleScreen()
                .tabItem {
                    Label("Inner Circle", systemImage: "person.2")
                }
                .tag(EchoTab.innerCircle)

            EvolutionScreen()
                .tabItem {
                    Label("Evolution", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(EchoTab.evolution)
        }
        .tint(EchoColor.cyan)
        .preferredColorScheme(.dark)
    }
}

enum EchoTab: Hashable {
    case pathTree
    case innerCircle
    case evolution
}
