import SwiftUI

/// 작품을 만들지 않고 바로 단수만 세는 카운터.
/// 값은 기기에만 저장되고, 원하면 그대로 새 작품으로 옮길 수 있어요.
struct QuickCounterView: View {
    @Environment(Store.self) private var store
    @Environment(ToastCenter.self) private var toast
    @Environment(\.dismiss) private var dismiss
    @AppStorage("quickRow") private var row = 0
    @AppStorage("keepAwake") private var keepAwake = true

    let onSaved: (String) -> Void

    @State private var showSave = false
    @State private var showReset = false
    @State private var name = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer(minLength: 12)
                Text("빠른 카운터")
                    .appFont(.subheadline)
                    .foregroundStyle(Theme.muted)
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text("\(row)")
                        .appFont(size: 120, relativeTo: .largeTitle)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(row)))
                    Text("단")
                        .appFont(.title2)
                        .foregroundStyle(Theme.muted)
                }
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(row)단")

                Text("작품을 만들지 않고 단수만 세요. 앱을 닫아도 숫자는 남아 있어요.")
                    .appFont(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                HStack(spacing: 12) {
                    Button { change(-1) } label: {
                        Image(lucide: "minus").iconSize(36).frame(width: 96, height: 128)
                    }
                    .buttonStyle(PressStyle(bg: Theme.surface2, fg: Theme.text))
                    .disabled(row == 0)
                    .accessibilityLabel("1단 빼기")

                    Button { change(1) } label: {
                        Text("+1단")
                            .appFont(size: 32, relativeTo: .title)
                            .frame(maxWidth: .infinity)
                            .frame(height: 128)
                    }
                    .buttonStyle(PressStyle(bg: Theme.accent, fg: Theme.accentInk))
                    .shadow(color: Theme.accent.opacity(0.3), radius: 12, y: 6)
                    .accessibilityLabel("1단 더하기")
                }
                .padding(.top, 28)

                HStack(spacing: 8) {
                    Button { showReset = true } label: {
                        Label("0으로", lucide: "arrow.counterclockwise")
                    }
                    .disabled(row == 0)
                    Button {
                        name = ""
                        showSave = true
                    } label: {
                        Label("작품으로 저장", lucide: "plus")
                    }
                    .disabled(row == 0)
                }
                .buttonStyle(ChipStyle())
                .padding(.top, 16)

                Spacer(minLength: 24)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
            }
            .onAppear { UIApplication.shared.isIdleTimerDisabled = keepAwake }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .confirmationDialog("\(row)단을 0으로 돌릴까요?", isPresented: $showReset, titleVisibility: .visible) {
                Button("0으로 돌리기", role: .destructive) {
                    withAnimation(.snappy(duration: 0.2)) { row = 0 }
                    Haptics.light()
                }
                Button("취소", role: .cancel) {}
            }
            .alert("작품으로 저장", isPresented: $showSave) {
                TextField("작품 이름", text: $name)
                Button("취소", role: .cancel) {}
                Button("저장") { saveAsProject() }
            } message: {
                Text("지금까지 센 \(row)단에서 이어서 셀 수 있어요.")
            }
        }
    }

    private func change(_ delta: Int) {
        let next = max(0, row + delta)
        guard next != row else { return }
        withAnimation(.snappy(duration: 0.2)) { row = next }
        if delta > 0 { Haptics.tap() } else { Haptics.light() }
    }

    private func saveAsProject() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = store.saveProject(Project(name: trimmed.isEmpty ? "새 작품" : trimmed, row: row))
        row = 0
        toast.show("작품으로 저장했어요")
        dismiss()
        onSaved(id)
    }
}
