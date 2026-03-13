import SwiftUI

struct ContentView: View {
    @State private var viewModel = VoiceMemoryViewModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(viewModel: viewModel)
                .tabItem { Label("首页", systemImage: "mic.fill") }
                .tag(0)

            HistoryView(viewModel: viewModel)
                .tabItem { Label("历史", systemImage: "clock.fill") }
                .tag(1)

            ProfileView()
                .tabItem { Label("我的", systemImage: "person.fill") }
                .tag(2)
        }
        .tint(Color(red: 0.4, green: 0.3, blue: 0.9))
        .alert("提示", isPresented: $viewModel.showError) {
            Button("好的") {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .syncResultAlert(viewModel: viewModel)
    }
}

// MARK: - Sync Result Alert Modifier

struct SyncResultAlertModifier: ViewModifier {
    @Bindable var viewModel: VoiceMemoryViewModel

    func body(content: Content) -> some View {
        content
            .alert(
                viewModel.syncResultSuccess ? "同步成功" : "同步失败",
                isPresented: $viewModel.showSyncResult
            ) {
                Button("好的") {}
            } message: {
                Text(viewModel.syncResultMessage)
            }
    }
}

extension View {
    func syncResultAlert(viewModel: VoiceMemoryViewModel) -> some View {
        modifier(SyncResultAlertModifier(viewModel: viewModel))
    }
}
