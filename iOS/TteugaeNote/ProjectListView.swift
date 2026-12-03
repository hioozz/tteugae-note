import SwiftUI
import UniformTypeIdentifiers

struct ProjectListView: View {
    @Environment(Store.self) private var store
    @Environment(ToastCenter.self) private var toast

    /// 다른 탭(도안함 등)에서 시작한 작품을 여기서 열어 달라는 요청
    @Binding var openRequest: String?

    @State private var path: [String] = []
    @State private var showNew = false
    @State private var newProjectID: String?
    @State private var showSettings = false
    @State private var showQuick = false
    @State private var showTools = false
    @State private var pickedTool: ToolsView.Tool?
    @State private var settingsAction: SettingsAction?
    private enum SettingsAction { case export, `import` }
    @AppStorage("lastBackupAt") private var lastBackupAt: Double = 0       // 마지막으로 백업 파일을 저장한 시각 (ms)
    @AppStorage("backupSnoozeUntil") private var backupSnoozeUntil: Double = 0  // ‘나중에’를 누르면 이때까지 알림을 숨겨요
    @State private var showImporter = false
    @State private var showExporter = false
    @State private var exportDoc: BackupDocument?
    @State private var pendingImport: [Project]?
    @State private var pendingStash: Stash?
    @State private var pendingPatterns: [SavedPattern] = []

    /// 뜨는 중인 작품 (잠시 멈춘 작품은 아래쪽에)
    private var knitting: [Project] {
        store.projects.filter { !$0.isDone }.sorted {
            $0.isPaused != $1.isPaused ? !$0.isPaused : $0.updatedAt > $1.updatedAt
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            list
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("뜨개노트")
            .toolbar(.hidden, for: .navigationBar)   // 웹처럼 화면 안에 머리말을 그려요
            .navigationDestination(for: String.self) {
                CounterView(projectID: $0).toolbar(.hidden, for: .tabBar)   // 뜨는 동안은 탭을 숨겨요
            }
            .fileExporter(isPresented: $showExporter,
                          document: exportDoc,
                          contentType: .json,
                          defaultFilename: "뜨개노트-백업-\(Store.todayKey())") { result in
                if case .success = result {
                    lastBackupAt = Store.nowMs
                    toast.show("백업 파일을 저장했어요")
                }
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { handleImport($0) }
        .sheet(isPresented: $showNew, onDismiss: openNewProject) {
            ProjectFormView(project: nil) { newProjectID = $0 }
        }
        .sheet(isPresented: $showSettings, onDismiss: runSettingsAction) {
            SettingsView(onExport: { settingsAction = .export }, onImport: { settingsAction = .import })
        }
        .sheet(isPresented: $showTools, onDismiss: openPickedTool) {
            ToolsView { pickedTool = $0 }
        }
        .fullScreenCover(isPresented: $showQuick, onDismiss: openNewProject) {
            QuickCounterView { newProjectID = $0 }
        }
        .onAppear(perform: takeOpenRequest)
        .onChange(of: openRequest) { takeOpenRequest() }
        .alert("\(importSummary)를 가져올까요?", isPresented: importAlertShown) {
            Button("취소", role: .cancel) {}
            Button("가져오기") {
                if let list = pendingImport {
                    let summary = importSummary
                    store.merge(list, stash: pendingStash, patterns: pendingPatterns)
                    toast.show("\(summary)를 가져왔어요")
                }
            }
        } message: {
            Text("이미 있는 같은 항목은 백업 내용으로 바뀌어요.")
        }
    }

    // MARK: 화면 조각

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header

                if store.projects.isEmpty {
                    EmptyStateView(title: "첫 작품을 시작해 보세요",
                                   message: "단수를 세고, 반복 작업을 알려주고,\n실과 바늘 정보도 함께 기억해 둘게요.",
                                   buttonTitle: "새 작품 만들기",
                                   action: { showNew = true })
                        .padding(.top, 40)
                } else if knitting.isEmpty {
                    EmptyStateView(title: "지금 뜨는 작품이 없어요",
                                   message: "새 작품을 시작하거나\n도안함에 저장해 둔 도안으로 바로 시작해 보세요.",
                                   buttonTitle: "새 작품 만들기",
                                   action: { showNew = true })
                        .padding(.top, 40)
                } else {
                    ForEach(knitting) { p in
                        NavigationLink(value: p.id) { ProjectCard(project: p) }
                            .buttonStyle(.plain)
                    }
                }

                if backupDue { backupReminder.padding(.top, 12) }
            }
            .padding(16)
        }
    }

    /// 로고 + 제목 + 오늘 뜬 단 + 새 작품 버튼 (웹과 같은 모양)
    private var header: some View {
        HStack(spacing: 12) {
            Image("YarnLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("뜨개노트").appFont(size: 26, relativeTo: .title)
                let today = store.rowsToday()
                Text(today > 0 ? "오늘 \(today)단 떴어요" : "오늘도 한 단씩")
                    .appFont(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            if !store.projects.isEmpty {
                Button { showNew = true } label: {
                    ChipLabel(title: "새 작품", icon: "plus")
                        .appFont(.subheadline)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 12)
                        .frame(height: 40)
                }
                .buttonStyle(PressStyle(bg: Theme.accent, fg: Theme.accentInk, radius: 20))
            }
            HStack(spacing: 0) {
                headerIcon("line.3.horizontal", label: "도구") { showTools = true }
                headerIcon("gearshape", label: "설정") { showSettings = true }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    /// 머리말 오른쪽의 작은 아이콘 버튼 (도구 · 설정)
    private func headerIcon(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(lucide: icon)
                .iconSize(22)
                .frame(width: 38, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.muted)
        .accessibilityLabel(label)
    }

    // MARK: 백업 알림

    private static let dayMs: Double = 86_400_000
    private static let backupEveryDays: Double = 14

    /// 백업이 필요한지: 작품이 있고, 마지막 백업(없으면 첫 작품을 만든 날)에서 2주가 지났으면
    private var backupDue: Bool {
        guard !store.projects.isEmpty, Store.nowMs >= backupSnoozeUntil else { return false }
        let since = lastBackupAt > 0 ? lastBackupAt : (store.projects.map(\.createdAt).min() ?? Store.nowMs)
        return Store.nowMs - since >= Self.backupEveryDays * Self.dayMs
    }

    private var backupDaysAgo: Int? { BackupClock.daysAgo(lastBackupAt) }

    private var backupReminder: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(lucide: "square.and.arrow.down").iconSize(18).foregroundStyle(Theme.accentText)
                Text(backupDaysAgo.map { "백업한 지 \($0)일 지났어요" } ?? "아직 백업한 적이 없어요")
                    .appFont(.body)
                    .foregroundStyle(Theme.text)
            }
            Text("휴대폰을 바꾸거나 앱을 지우면 기록이 사라질 수 있어요. 백업 파일을 iCloud Drive에 저장해 두면 언제든 다시 가져올 수 있어요.")
                .appFont(.footnote)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button { startExport() } label: {
                    Label("지금 백업하기", lucide: "square.and.arrow.down")
                        .appFont(.subheadline)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                }
                .buttonStyle(PressStyle(bg: Theme.accent, fg: Theme.accentInk, radius: 19))
                Button("나중에") {
                    withAnimation { backupSnoozeUntil = Store.nowMs + 7 * Self.dayMs }
                }
                .buttonStyle(ChipStyle())
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func startExport() {
        exportDoc = BackupDocument(data: store.exportData())
        // 파일 내용이 먼저 들어간 다음에 저장 화면을 열어야 첫 번째 탭에서도 열려요
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showExporter = true }
    }

    // MARK: 동작

    /// 도구 화면에서 고른 도구를 도구 화면이 닫힌 뒤에 열어요
    private func openPickedTool() {
        switch pickedTool {
        case .quickCounter: showQuick = true
        case nil: break
        }
        pickedTool = nil
    }

    private func runSettingsAction() {
        switch settingsAction {
        case .export: startExport()
        case .import: DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { showImporter = true }
        case nil: break
        }
        settingsAction = nil
    }

    /// 다른 탭에서 시작한 작품을 열어요 (열려 있던 화면은 닫고)
    private func takeOpenRequest() {
        guard let id = openRequest else { return }
        openRequest = nil
        path = [id]
    }

    private func openNewProject() {
        if let id = newProjectID {
            path.append(id)
            newProjectID = nil
        }
    }

    /// 예: 작품 2개, 실·바늘 3개, 도안 1개
    private var importSummary: String {
        let tools = (pendingStash?.yarns.count ?? 0) + (pendingStash?.needles.count ?? 0)
        let count = pendingImport?.count ?? 0
        var parts: [String] = []
        if count > 0 || (tools == 0 && pendingPatterns.isEmpty) { parts.append("작품 \(count)개") }
        if tools > 0 { parts.append("실·바늘 \(tools)개") }
        if !pendingPatterns.isEmpty { parts.append("도안 \(pendingPatterns.count)개") }
        return parts.joined(separator: ", ")
    }

    private var importAlertShown: Binding<Bool> {
        Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } })
    }

    private func handleImport(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            pendingImport = try Store.decodeBackup(data)
            pendingStash = Store.decodeStash(data)
            pendingPatterns = Store.decodePatterns(data)
        } catch {
            toast.show("백업 파일을 읽을 수 없어요")
        }
    }
}

struct ProjectCard: View {
    let project: Project

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let ph = project.photos.last {
                PhotoThumb(fileName: ph.fileName, size: 64)
            }
            info
        }
        .card(stroke: .clear)
        .shadow(color: Color.black.opacity(0.05), radius: 10, y: 4)
        .contentShape(Rectangle())
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(project.name)
                    .appFont(.headline)
                    .foregroundStyle(Theme.text)
                Spacer(minLength: 8)
                if project.isDone {
                    Pill(text: "완성", fg: Theme.sage, bg: Theme.sageSoft)
                } else if project.isPaused {
                    Pill(text: "\(project.row)단에서 멈춤", fg: Theme.warnInk, bg: Theme.warnBg)
                } else {
                    Pill(text: "\(project.row)단")
                }
            }
            if !project.meta.isEmpty {
                Text(project.meta).appFont(.subheadline).foregroundStyle(Theme.muted)
            }
            if project.isPaused && !project.resumeNote.isEmpty {
                Text("“\(project.resumeNote)”").appFont(.subheadline).foregroundStyle(Theme.warnInk).lineLimit(2)
            }
            if let pr = project.progress {
                ProgressBar(value: pr).padding(.top, 8)
                Text("\(project.row) / \(project.targetRows)단 · \(Int((pr * 100).rounded()))%")
                    .appFont(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            Text("\(project.updatedDate, format: .relative(presentation: .named)) 수정")
                .appFont(.caption)
                .foregroundStyle(Theme.muted)
                .padding(.top, 2)
        }
    }
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// 마지막 백업 시각을 사람이 읽기 쉬운 말로
enum BackupClock {
    /// 며칠 전인지 (오늘이면 0, 한 번도 안 했으면 nil)
    static func daysAgo(_ ms: Double) -> Int? {
        guard ms > 0 else { return nil }
        let cal = Calendar.current
        let then = cal.startOfDay(for: Date(timeIntervalSince1970: ms / 1000))
        return cal.dateComponents([.day], from: then, to: cal.startOfDay(for: Date())).day ?? 0
    }

    static func text(_ ms: Double) -> String {
        switch daysAgo(ms) {
        case nil: return "아직 백업한 적이 없어요"
        case 0: return "마지막 백업: 오늘"
        case 1: return "마지막 백업: 어제"
        case let d?: return "마지막 백업: \(d)일 전"
        }
    }
}
