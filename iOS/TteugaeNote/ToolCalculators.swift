import SwiftUI

// MARK: - 코 늘림·줄임 계산

/// 한 단에서 코를 고르게 늘리거나 줄이는 방법.
/// 늘림: 지금 코를 n칸으로 나누고 칸마다 1코 늘리기
/// 줄임: 2코 모아뜨기에 쓰는 코를 뺀 나머지를 n칸으로 나누고 칸마다 2코 모아뜨기
/// 평면뜨기는 양 끝에서 늘리거나 줄이지 않게 칸을 하나 더 두고 마지막에 남은 코를 떠요.
struct StitchSpread: Equatable {
    struct Group: Equatable {
        let plain: Int   // 그냥 뜨는 코
        let times: Int   // 몇 번 되풀이
    }
    let increase: Bool
    let count: Int        // 늘리거나 줄이는 코 수
    let groups: [Group]
    let tail: Int         // 평면뜨기: 마지막에 그냥 뜨는 코 (원형뜨기는 0)

    var action: String { increase ? "1코 늘리기" : "2코 모아뜨기" }

    enum Problem: Equatable { case same, tooManyIncreases, tooManyDecreases }

    static func make(current c: Int, target t: Int, round: Bool) -> Result<StitchSpread, ProblemError> {
        let n = abs(t - c)
        let inc = t > c
        if n == 0 { return .failure(ProblemError(.same)) }
        if inc && n > c { return .failure(ProblemError(.tooManyIncreases)) }
        if !inc && 2 * n > c { return .failure(ProblemError(.tooManyDecreases)) }
        let plainTotal = inc ? c : c - 2 * n
        let gaps = round ? n : n + 1
        let g = plainTotal / gaps, r = plainTotal % gaps
        let groups = [Group(plain: g + 1, times: r), Group(plain: g, times: n - r)].filter { $0.times > 0 }
        return .success(StitchSpread(increase: inc, count: n, groups: groups, tail: round ? 0 : g))
    }

    struct ProblemError: Error, Equatable {
        let problem: Problem
        init(_ p: Problem) { problem = p }
        var message: String {
            switch problem {
            case .same: return "지금 코 수와 만들 코 수가 같아요."
            case .tooManyIncreases: return "한 단에서 지금 코 수보다 많이 늘릴 수는 없어요. 두 단에 나눠서 늘려 보세요."
            case .tooManyDecreases: return "한 단에서 줄일 수 있는 건 지금 코 수의 절반까지예요. 두 단에 나눠서 줄여 보세요."
            }
        }
    }

    /// 예: "5코 뜨고 1코 늘리기"
    func stepText(_ g: Group) -> String {
        g.plain > 0 ? "\(g.plain)코 뜨고 \(action)" : action
    }
}

struct IncDecCalculatorView: View {
    @AppStorage("calcCurrent") private var current = 0
    @AppStorage("calcTarget") private var target = 0
    @AppStorage("calcRound") private var round = true

    var body: some View {
        AppForm {
            FormSection(title: "코 수") {
                InlineNumberRow(label: "지금 코 수", placeholder: "예: 60", value: $current, suffix: "코")
                FormDivider()
                InlineNumberRow(label: "만들 코 수", placeholder: "예: 72", value: $target, suffix: "코")
            }
            FormSection(title: "뜨는 방법") {
                ChoiceChips(selection: $round, options: [(true, "원형뜨기"), (false, "평면뜨기")], fill: true)
            }
            result
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("코 늘림·줄임")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private var result: some View {
        if current > 0 && target > 0 {
            switch StitchSpread.make(current: current, target: target, round: round) {
            case .success(let s): resultCard(s)
            case .failure(let e):
                Text(e.message)
                    .appFont(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        } else {
            Text("지금 코 수와 만들 코 수를 넣으면 한 단에서 고르게 \(target >= current ? "늘리는" : "줄이는") 방법을 알려 줘요.")
                .appFont(.footnote)
                .foregroundStyle(Theme.muted)
        }
    }

    private func resultCard(_ s: StitchSpread) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(s.count)코 \(s.increase ? "늘리기" : "줄이기") · \(current)코 → \(target)코")
                .appFont(.headline)
                .foregroundStyle(Theme.accentText)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(s.groups.enumerated()), id: \.offset) { i, g in
                    step(number: i + 1, text: "\(s.stepText(g)) × \(g.times)번")
                }
                if s.tail > 0 {
                    step(number: s.groups.count + 1, text: "마지막 \(s.tail)코 뜨기")
                }
            }
            Text(s.increase
                 ? "늘리기는 코와 코 사이에서 1코 만들기(M1)나 한 코에 2번 뜨기 중 편한 방법으로 하세요."
                 : "2코 모아뜨기는 대바늘이면 왼코 겹쳐 2코 모아뜨기(k2tog), 코바늘이면 짧은뜨기 2코 모아뜨기로 하면 돼요.")
                .appFont(.caption)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func step(number: Int, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .appFont(.caption)
                .monospacedDigit()
                .foregroundStyle(Theme.accentText)
                .frame(width: 22, height: 22)
                .background(Theme.surface, in: Circle())
            Text(text)
                .appFont(.body)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 게이지 계산

/// 10cm 게이지로 크기 ↔ 코·단을 바꾸고, 도안 게이지와 내 게이지가 다를 때 코·단 수를 맞춰요.
enum GaugeMath {
    /// cm → 코(단) 수: cm × (10cm당 코 수) ÷ 10
    static func count(cm: Double, per10: Double) -> Double { cm * per10 / 10 }
    /// 코(단) 수 → cm
    static func cm(count: Double, per10: Double) -> Double { count * 10 / per10 }
    /// 도안 코 수를 내 게이지로: 도안 코 × 내 게이지 ÷ 도안 게이지
    static func convert(_ n: Double, from pattern: Double, to mine: Double) -> Double { n * mine / pattern }

    static func rounded(_ x: Double) -> Int { Int(x.rounded()) }
    /// 소수 한 자리까지, 끝 0은 떼고 (예: 45.0 → 45, 45.25 → 45.3)
    static func text(_ x: Double) -> String {
        let r = (x * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r)
    }
}

/// 왼쪽 이름 + 오른쪽 소수 칸 한 줄
struct InlineDecimalRow: View {
    let label: String
    let placeholder: String
    @Binding var value: Double
    var suffix: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            Text(label).appFont(.body)
            Spacer()
            DecimalField(placeholder: placeholder, value: $value)
                .multilineTextAlignment(.trailing)
                .frame(width: 84)
                .fieldBox(vertical: 8)
            if let suffix { Text(suffix).appFont(.body).foregroundStyle(Theme.muted).lineLimit(1).fixedSize().frame(minWidth: 26, alignment: .leading) }
        }
    }
}

struct GaugeCalculatorView: View {
    @AppStorage("gaugeMode") private var convertMode = false
    @AppStorage("gaugeSts") private var sts = 0.0          // 내 게이지: 10cm당 코
    @AppStorage("gaugeRows") private var rows = 0.0        // 내 게이지: 10cm당 단
    @AppStorage("gaugeWidth") private var width = 0.0      // 만들 폭 (cm)
    @AppStorage("gaugeLength") private var length = 0.0    // 만들 길이 (cm)
    @AppStorage("gaugePatSts") private var patSts = 0.0    // 도안 게이지: 10cm당 코
    @AppStorage("gaugePatRows") private var patRows = 0.0  // 도안 게이지: 10cm당 단
    @AppStorage("gaugePatCount") private var patCount = 0.0   // 도안의 코 수
    @AppStorage("gaugePatRowCount") private var patRowCount = 0.0 // 도안의 단 수

    var body: some View {
        AppForm {
            ChoiceChips(selection: $convertMode, options: [(false, "크기로 코·단 구하기"), (true, "도안 게이지 맞추기")], fill: true)
            FormSection(title: "내 게이지", footer: "10cm × 10cm 안에 들어가는 코 수와 단 수예요.") {
                InlineDecimalRow(label: "코 수", placeholder: "예: 22", value: $sts, suffix: "코")
                FormDivider()
                InlineDecimalRow(label: "단 수", placeholder: "예: 30", value: $rows, suffix: "단")
            }
            if convertMode {
                FormSection(title: "도안 게이지") {
                    InlineDecimalRow(label: "코 수", placeholder: "예: 20", value: $patSts, suffix: "코")
                    FormDivider()
                    InlineDecimalRow(label: "단 수", placeholder: "예: 28", value: $patRows, suffix: "단")
                }
                FormSection(title: "도안에 적힌 수") {
                    InlineDecimalRow(label: "코 수", placeholder: "예: 100", value: $patCount, suffix: "코")
                    FormDivider()
                    InlineDecimalRow(label: "단 수", placeholder: "선택", value: $patRowCount, suffix: "단")
                }
            } else {
                FormSection(title: "만들 크기") {
                    InlineDecimalRow(label: "폭", placeholder: "예: 50", value: $width, suffix: "cm")
                    FormDivider()
                    InlineDecimalRow(label: "길이", placeholder: "선택", value: $length, suffix: "cm")
                }
            }
            result
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("게이지 계산기")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// (제목, 큰 값, 설명) 줄들
    private var lines: [(String, String, String)] {
        var out: [(String, String, String)] = []
        if convertMode {
            if sts > 0, patSts > 0, patCount > 0 {
                let n = GaugeMath.convert(patCount, from: patSts, to: sts)
                out.append(("코 수", "\(GaugeMath.rounded(n))코",
                            "도안 \(GaugeMath.text(patCount))코 · 폭 약 \(GaugeMath.text(GaugeMath.cm(count: patCount, per10: patSts)))cm"))
            }
            if rows > 0, patRows > 0, patRowCount > 0 {
                let n = GaugeMath.convert(patRowCount, from: patRows, to: rows)
                out.append(("단 수", "\(GaugeMath.rounded(n))단",
                            "도안 \(GaugeMath.text(patRowCount))단 · 길이 약 \(GaugeMath.text(GaugeMath.cm(count: patRowCount, per10: patRows)))cm"))
            }
        } else {
            if sts > 0, width > 0 {
                out.append(("폭 \(GaugeMath.text(width))cm", "\(GaugeMath.rounded(GaugeMath.count(cm: width, per10: sts)))코",
                            "정확히는 \(GaugeMath.text(GaugeMath.count(cm: width, per10: sts)))코"))
            }
            if rows > 0, length > 0 {
                out.append(("길이 \(GaugeMath.text(length))cm", "\(GaugeMath.rounded(GaugeMath.count(cm: length, per10: rows)))단",
                            "정확히는 \(GaugeMath.text(GaugeMath.count(cm: length, per10: rows)))단"))
            }
        }
        return out
    }

    @ViewBuilder private var result: some View {
        if lines.isEmpty {
            Text(convertMode
                 ? "내 게이지, 도안 게이지, 도안에 적힌 코 수를 넣으면 내가 떠야 할 코 수를 알려 줘요."
                 : "내 게이지와 만들 크기를 넣으면 몇 코를 잡고 몇 단을 떠야 하는지 알려 줘요.")
                .appFont(.footnote)
                .foregroundStyle(Theme.muted)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(lines.indices, id: \.self) { i in
                    let l = lines[i]
                    HStack(alignment: .firstTextBaseline) {
                        Text(l.0).appFont(.body).foregroundStyle(Theme.text)
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(l.1).appFont(size: 24, relativeTo: .title2).monospacedDigit().foregroundStyle(Theme.accentText)
                            Text(l.2).appFont(.caption).monospacedDigit().foregroundStyle(Theme.muted)
                        }
                    }
                    if i < lines.count - 1 { FormDivider() }
                }
                Text("반올림한 값이에요. 무늬 반복이 있으면 반복 단위에 맞게 조금 늘리거나 줄이세요.")
                    .appFont(.caption)
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

// MARK: - 뜨개 용어 사전

struct GlossaryTerm: Identifiable {
    enum Kind { case knit, crochet, both }
    let kind: Kind
    let abbr: String
    let en: String
    let ko: String
    let note: String
    var id: String { "\(kind)-\(abbr)" }

    func matches(_ q: String) -> Bool {
        let q = q.lowercased().trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return true }
        return [abbr, en, ko, note].contains { $0.lowercased().contains(q) }
    }

    /// 영어 도안에서 자주 보는 약어 (미국식 기준)
    static let all: [GlossaryTerm] = [
        GlossaryTerm(kind: .knit, abbr: "k", en: "knit", ko: "겉뜨기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "p", en: "purl", ko: "안뜨기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "st(s)", en: "stitch(es)", ko: "코", note: ""),
        GlossaryTerm(kind: .knit, abbr: "CO", en: "cast on", ko: "코잡기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "BO", en: "bind off", ko: "코막음", note: "덮어씌워 코막음이 기본이에요"),
        GlossaryTerm(kind: .knit, abbr: "RS / WS", en: "right side / wrong side", ko: "겉면 / 안면", note: ""),
        GlossaryTerm(kind: .knit, abbr: "rnd", en: "round", ko: "원형뜨기의 단(바퀴)", note: ""),
        GlossaryTerm(kind: .knit, abbr: "rep", en: "repeat", ko: "반복", note: "* 사이나 ( ) 안을 되풀이해요"),
        GlossaryTerm(kind: .knit, abbr: "k2tog", en: "knit 2 together", ko: "왼코 겹쳐 2코 모아뜨기", note: "오른쪽으로 기울어요"),
        GlossaryTerm(kind: .knit, abbr: "ssk", en: "slip, slip, knit", ko: "오른코 겹쳐 2코 모아뜨기", note: "왼쪽으로 기울어요"),
        GlossaryTerm(kind: .knit, abbr: "p2tog", en: "purl 2 together", ko: "안뜨기 2코 모아뜨기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "s2kp", en: "slip 2, knit 1, pass slipped stitches over", ko: "중심 3코 모아뜨기", note: "가운데 코가 위로 와요"),
        GlossaryTerm(kind: .knit, abbr: "yo", en: "yarn over", ko: "바늘비우기", note: "구멍이 생기며 1코 늘어요"),
        GlossaryTerm(kind: .knit, abbr: "M1", en: "make one", ko: "돌려 늘리기", note: "코와 코 사이 가로실을 떠서 1코 늘려요"),
        GlossaryTerm(kind: .knit, abbr: "M1L / M1R", en: "make one left / right", ko: "왼쪽 / 오른쪽 돌려 늘리기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "kfb", en: "knit front and back", ko: "한 코에 겉뜨기 2번 (앞뒤로 떠서 늘리기)", note: ""),
        GlossaryTerm(kind: .knit, abbr: "sl", en: "slip", ko: "걸러뜨기", note: "뜨지 않고 오른쪽 바늘로 옮겨요"),
        GlossaryTerm(kind: .knit, abbr: "wyif / wyib", en: "with yarn in front / back", ko: "실을 앞에 / 뒤에 두고", note: ""),
        GlossaryTerm(kind: .knit, abbr: "tbl", en: "through back loop", ko: "꼬아뜨기", note: "코의 뒷고리에 바늘을 넣어요"),
        GlossaryTerm(kind: .knit, abbr: "st st", en: "stockinette stitch", ko: "메리야스뜨기", note: "겉면은 겉뜨기, 안면은 안뜨기"),
        GlossaryTerm(kind: .knit, abbr: "garter st", en: "garter stitch", ko: "가터뜨기", note: "모든 단을 겉뜨기"),
        GlossaryTerm(kind: .knit, abbr: "k1, p1 rib", en: "1x1 rib", ko: "1코 고무뜨기", note: "k2, p2 rib는 2코 고무뜨기"),
        GlossaryTerm(kind: .knit, abbr: "seed st", en: "seed stitch", ko: "멍석뜨기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "C4F", en: "cable 4 front", ko: "꽈배기 4코 교차 (앞에 두기)", note: "꽈배기바늘을 앞에 두고, 왼쪽으로 기울어요"),
        GlossaryTerm(kind: .knit, abbr: "C4B", en: "cable 4 back", ko: "꽈배기 4코 교차 (뒤에 두기)", note: "꽈배기바늘을 뒤에 두고, 오른쪽으로 기울어요"),
        GlossaryTerm(kind: .knit, abbr: "w&t", en: "wrap and turn", ko: "감아 뒤집기 (되돌아뜨기)", note: ""),
        GlossaryTerm(kind: .knit, abbr: "pm / sm", en: "place marker / slip marker", ko: "마커 걸기 / 마커 옮기기", note: ""),
        GlossaryTerm(kind: .knit, abbr: "DPN", en: "double-pointed needles", ko: "장갑바늘", note: ""),
        GlossaryTerm(kind: .knit, abbr: "LH / RH", en: "left-hand / right-hand needle", ko: "왼쪽 / 오른쪽 바늘", note: ""),
        GlossaryTerm(kind: .both, abbr: "inc / dec", en: "increase / decrease", ko: "늘리기 / 줄이기", note: ""),
        GlossaryTerm(kind: .both, abbr: "tog", en: "together", ko: "함께 (모아서)", note: ""),
        GlossaryTerm(kind: .both, abbr: "beg", en: "beginning", ko: "시작", note: ""),
        GlossaryTerm(kind: .both, abbr: "cont", en: "continue", ko: "계속", note: ""),
        GlossaryTerm(kind: .both, abbr: "WIP", en: "work in progress", ko: "뜨는 중인 작품", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "ch", en: "chain", ko: "사슬뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "sl st", en: "slip stitch", ko: "빼뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "sc", en: "single crochet", ko: "짧은뜨기", note: "영국식 도안에서는 dc라고 써요"),
        GlossaryTerm(kind: .crochet, abbr: "hdc", en: "half double crochet", ko: "긴뜨기", note: "영국식 도안에서는 htr이라고 써요"),
        GlossaryTerm(kind: .crochet, abbr: "dc", en: "double crochet", ko: "한길긴뜨기", note: "영국식 도안에서는 tr이라고 써요"),
        GlossaryTerm(kind: .crochet, abbr: "tr", en: "treble crochet", ko: "두길긴뜨기", note: "영국식 도안에서는 dtr이라고 써요"),
        GlossaryTerm(kind: .crochet, abbr: "sc2tog", en: "single crochet 2 together", ko: "짧은뜨기 2코 모아뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "dc2tog", en: "double crochet 2 together", ko: "한길긴뜨기 2코 모아뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "inc", en: "increase", ko: "늘리기", note: "한 코에 2번 뜨기"),
        GlossaryTerm(kind: .crochet, abbr: "MR", en: "magic ring", ko: "매직링 (원형코)", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "BLO", en: "back loop only", ko: "뒷반코 뜨기 (이랑뜨기)", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "FLO", en: "front loop only", ko: "앞반코 뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "FPdc / BPdc", en: "front / back post double crochet", ko: "앞걸어 / 뒤걸어 한길긴뜨기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "yo", en: "yarn over", ko: "실 걸기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "sk", en: "skip", ko: "건너뛰기", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "sp", en: "space", ko: "공간 (사슬 사이 구멍)", note: ""),
        GlossaryTerm(kind: .crochet, abbr: "tch", en: "turning chain", ko: "기둥코", note: "단 처음에 세우는 사슬"),
        GlossaryTerm(kind: .crochet, abbr: "picot", en: "picot", ko: "피코", note: "")
    ]
}

struct GlossaryView: View {
    @AppStorage("glossaryTab") private var tab = 0   // 0 전체 · 1 대바늘 · 2 코바늘
    @State private var query = ""

    private var terms: [GlossaryTerm] {
        GlossaryTerm.all.filter { t in
            let kindOK: Bool
            switch tab {
            case 1: kindOK = t.kind != .crochet
            case 2: kindOK = t.kind != .knit
            default: kindOK = true
            }
            return kindOK && t.matches(query)
        }
    }

    var body: some View {
        AppForm {
            AppTextField("약어나 뜻으로 찾기 (예: k2tog, 짧은뜨기)", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            ChoiceChips(selection: $tab, options: [(0, "전체"), (1, "대바늘"), (2, "코바늘")], fill: true)
            if terms.isEmpty {
                Text("‘\(query)’에 맞는 용어가 없어요.")
                    .appFont(.subheadline)
                    .foregroundStyle(Theme.muted)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(terms.enumerated()), id: \.element.id) { i, t in
                        if i > 0 { FormDivider() }
                        termRow(t)
                    }
                }
                .padding(.horizontal, 14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            Text("미국식 약어 기준이에요. 영국식 코바늘 도안은 이름이 한 칸씩 밀려 있어요 (영국 dc = 미국 sc = 짧은뜨기).")
                .appFont(.caption)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("뜨개 용어 사전")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func termRow(_ t: GlossaryTerm) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(t.abbr)
                .appFont(.body)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.accentText)
                .frame(width: 92, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 3) {
                Text(t.ko).appFont(.body).foregroundStyle(Theme.text)
                Text(t.en).appFont(.caption).foregroundStyle(Theme.muted)
                if !t.note.isEmpty {
                    Text(t.note).appFont(.caption).foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 11)
    }
}

// MARK: - 바늘 호수 변환표

struct NeedleSizeTableView: View {
    @AppStorage("needleTableHook") private var hook = false

    /// 대바늘: 국내에서 쓰는 호수(일본식) → mm, 가까운 미국 사이즈
    private let knitting: [(String, String, String)] = [
        ("0호", "2.1", "0"), ("1호", "2.4", "1½"), ("2호", "2.7", "2"), ("3호", "3.0", "2½"),
        ("4호", "3.3", "3"), ("5호", "3.6", "4"), ("6호", "3.9", "6"), ("7호", "4.2", "6"),
        ("8호", "4.5", "7"), ("9호", "4.8", "8"), ("10호", "5.1", "8"), ("11호", "5.4", "9"),
        ("12호", "5.7", "9"), ("13호", "6.0", "10"), ("14호", "6.3", "10½"), ("15호", "6.6", "10½"),
        ("점보", "7", "10¾"), ("점보", "8", "11"), ("점보", "10", "15"), ("점보", "12", "17"), ("점보", "15", "19"),
    ]
    /// 코바늘: 국내 호수(일본식) → mm, 미국 사이즈 (가까운 게 없으면 —)
    private let crochet: [(String, String, String)] = [
        ("2/0호", "2.0", "—"), ("3/0호", "2.3", "B-1"), ("4/0호", "2.5", "—"), ("5/0호", "3.0", "—"),
        ("6/0호", "3.5", "E-4"), ("7/0호", "4.0", "G-6"), ("7.5/0호", "4.5", "7"), ("8/0호", "5.0", "H-8"),
        ("10/0호", "6.0", "J-10"), ("점보", "7", "—"), ("점보", "8", "L-11"), ("점보", "10", "N/P-15"),
    ]

    var body: some View {
        AppForm {
            ChoiceChips(selection: $hook, options: [(false, "대바늘"), (true, "코바늘")], fill: true)
            VStack(spacing: 0) {
                row(["호수", "mm", "US"], header: true)
                ForEach(Array((hook ? crochet : knitting).enumerated()), id: \.offset) { i, r in
                    FormDivider()
                    row([r.0, r.1, r.2], header: false)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text("호수는 국내에서 흔히 쓰는 일본식 표기예요. US는 가장 가까운 미국 사이즈라 조금 다를 수 있어요. 같은 호수라도 제조사마다 굵기가 조금씩 달라서, 정확한 건 바늘에 적힌 mm를 보세요.")
                .appFont(.caption)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("바늘 호수 변환표")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ cells: [String], header: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(cells.indices, id: \.self) { i in
                Text(cells[i])
                    .appFont(header ? .caption : .body)
                    .monospacedDigit()
                    .foregroundStyle(header ? Theme.muted : (i == 1 ? Theme.accentText : Theme.text))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, header ? 8 : 10)
    }
}
