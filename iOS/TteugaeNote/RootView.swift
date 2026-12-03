import SwiftUI

/// 앱의 맨 바깥 화면: 아래 탭 네 개 (작품 · 도안함 · 보관함 · 완성작)
/// 도구와 설정은 작품 탭 맨 위 오른쪽에 있어요.
struct RootView: View {
    enum AppTab: Hashable { case projects, library, stash, done }

    @State private var tab: AppTab = .projects
    /// 다른 탭에서 작품을 시작하면, 작품 탭으로 넘어가서 그 작품을 열어요
    @State private var openProjectID: String?

    var body: some View {
        TabView(selection: $tab) {
            ProjectListView(openRequest: $openProjectID)
                .tabItem { Label("작품", lucide: "yarn") }
                .tag(AppTab.projects)

            PatternLibraryView { id in
                openProjectID = id
                tab = .projects
            }
            .tabItem { Label("도안함", lucide: "book") }
            .tag(AppTab.library)

            StashView(asTab: true)
                .tabItem { Label("보관함", lucide: "shippingbox") }
                .tag(AppTab.stash)

            DoneProjectsView()
                .tabItem { Label("완성작", lucide: "checkmark.seal") }
                .tag(AppTab.done)
        }
    }
}
