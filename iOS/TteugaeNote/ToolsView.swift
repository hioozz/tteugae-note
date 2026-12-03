import SwiftUI

/// 홈의 ‘도구’ 칩에서 여는 보조 기능 모음.
/// 새 도구가 생기면 Tool에 하나 더하고 아래 목록에 줄을 하나 더 넣으면 돼요.
struct ToolsView: View {
    enum Tool { case quickCounter }

    @Environment(\.dismiss) private var dismiss
    @AppStorage("quickRow") private var quickRow = 0

    /// 고른 도구 (도구 화면을 닫은 뒤 홈에서 열어요)
    let onPick: (Tool) -> Void

    /// 도구 화면 안에서 여는 계산 도구
    private enum Page: Hashable { case incDec, gauge, glossary, needleTable }
    @State private var path: [Page] = []
    @State private var detent: PresentationDetent = .medium

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 10) {
                    toolRow(mark: "#",
                            title: "빠른 카운터",
                            detail: "작품 없이 단수만 바로 세기",
                            trailing: quickRow > 0 ? "\(quickRow)단" : nil) {
                        onPick(.quickCounter)
                        dismiss()
                    }
                    toolRow(mark: "±", title: "코 늘림·줄임 계산기",
                            detail: "한 단에서 고르게 늘리고 줄이는 방법", trailing: nil) {
                        path.append(.incDec)
                    }
                    toolRow(mark: "cm", title: "게이지 계산기",
                            detail: "크기로 코·단 구하기, 도안 게이지 맞추기", trailing: nil) {
                        path.append(.gauge)
                    }
                    toolRow(mark: "Aa", title: "뜨개 용어 사전",
                            detail: "영어 도안 약어를 한국어로 (k2tog, sc …)", trailing: nil) {
                        path.append(.glossary)
                    }
                    toolRow(mark: "mm", title: "바늘 호수 변환표",
                            detail: "호수 · mm · 미국 사이즈 한눈에 보기", trailing: nil) {
                        path.append(.needleTable)
                    }
                }
                .padding(16)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("도구")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
            }
            .navigationDestination(for: Page.self) { page in
                switch page {
                case .incDec: IncDecCalculatorView()
                case .gauge: GaugeCalculatorView()
                case .glossary: GlossaryView()
                case .needleTable: NeedleSizeTableView()
                }
            }
        }
        // 계산 도구를 열면 시트를 크게 펼쳐요
        .onChange(of: path) { _, p in if !p.isEmpty { detent = .large } }
        .presentationDetents([.medium, .large], selection: $detent)
        .presentationBackground(Theme.bg)
    }

    private func toolRow(mark: String, title: String, detail: String, trailing: String?,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(mark)
                    .appFont(size: 19, relativeTo: .body)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(Theme.accentText)
                    .frame(width: 30, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).appFont(.body)
                    Text(detail).appFont(.caption).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing).appFont(.subheadline).monospacedDigit().foregroundStyle(Theme.accentText)
                }
                Image(lucide: "chevron.right").iconSize(14).foregroundStyle(Theme.muted)
            }
            .foregroundStyle(Theme.text)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(trailing.map { "\(title), \($0)" } ?? title)
    }
}

/// 칩 안의 아이콘 + 글자 (기본 Label보다 간격을 좁혀 홈 칩 네 개가 한 줄에 들어가게)
struct ChipLabel: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 5) {
            Image(lucide: icon).iconSize(16)
            Text(title)
        }
    }
}
