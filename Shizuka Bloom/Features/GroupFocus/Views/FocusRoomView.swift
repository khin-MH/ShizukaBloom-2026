//
//  FocusRoomView.swift
//  Shizuka Bloom
//

import SwiftUI
import FirebaseAuth

struct FocusRoomView: View {

    let groupId: String
    let onExitToRoot: () -> Void

    @StateObject private var vm = GroupViewModel()
    @StateObject private var detector = FocusDetector()

    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var prefs: AppPreferences

    private var myUid: String? { Auth.auth().currentUser?.uid }
    private var trimmedGroupId: String { groupId.trimmingCharacters(in: .whitespacesAndNewlines) }

    // ✅ Leave confirm
    @State private var showLeaveAlert: Bool = false
    @State private var isLeaving: Bool = false

    // ✅ UI smoothing for focusing status (NEW)
    @State private var uiFocusing: Bool = true
    @State private var breakDelayTask: Task<Void, Never>? = nil
    private let breakDelaySec: UInt64 = 1_200_000_000 // 1.2s

    // MARK: - Localize
    private var langId: String? {
        switch prefs.language {
        case .ja: return "ja"
        case .en: return "en"
        default: return nil
        }
    }

    private var LBundle: Bundle {
        guard let langId,
              let path = Bundle.main.path(forResource: langId, ofType: "lproj"),
              let b = Bundle(path: path)
        else { return .main }
        return b
    }

    private func L(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: LBundle, value: key, comment: "")
    }

    // MARK: - Timers
    @State private var now: Date = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    @State private var floatPhase: Double = 0
    private let floatTimer = Timer.publish(every: 1.0/30.0, on: .main, in: .common).autoconnect()

    @State private var sparkleSeed: Int = 0
    private let sparkleTimer = Timer.publish(every: 0.45, on: .main, in: .common).autoconnect()

    @State private var didStart: Bool = false

    // MARK: - Sensor config
    private var useScreenSensor: Bool { true }

    private var sessionDurationSec: Int { vm.durationSec }
    private var sessionStartDate: Date? { vm.startAt }

    private var remainingSec: Int {
        guard let start = sessionStartDate else { return 0 }
        switch vm.status {
        case .scheduled, .waiting:
            return max(Int(start.timeIntervalSince(now)), 0)
        case .active:
            let elapsed = Int(now.timeIntervalSince(start))
            return max(sessionDurationSec - elapsed, 0)
        case .ended:
            return 0
        }
    }

    private var progress: Double {
        guard sessionDurationSec > 0 else { return 0 }
        guard let start = sessionStartDate else { return 0 }
        guard vm.status == .active else { return 0 }
        let elapsed = max(0, Int(now.timeIntervalSince(start)))
        return min(Double(elapsed) / Double(sessionDurationSec), 1.0)
    }

    private var timeText: String {
        let m = remainingSec / 60
        let s = remainingSec % 60
        return String(format: "%d:%02d", m, s)
    }

    private var ringFlowers: [String] {
        let emojis = vm.members.compactMap { m -> String? in
            guard let id = m.flowerId, !id.isEmpty else { return nil }
            return flowerEmoji(from: id)
        }
        var seen = Set<String>()
        let unique = emojis.filter { seen.insert($0).inserted }
        return Array(unique.prefix(4))
    }

    var body: some View {
        ZStack {
            GroupTheme.background(for: scheme).ignoresSafeArea()

            VStack(spacing: 14) {
                headerBar(
                    title: vm.groupTitle.isEmpty ? L("focus_default_title") : vm.groupTitle
                ) {
                    showLeaveAlert = true
                }
                .padding(.top, 10)

                switch vm.status {
                case .scheduled, .waiting:
                    waitingView
                case .active:
                    activeView
                case .ended:
                    endedView
                }

                Spacer(minLength: 24)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)

            if isLeaving {
                Color.black.opacity(0.08).ignoresSafeArea()
                ProgressView().scaleEffect(1.1)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)

        // ✅ alert
        .alert(L("focus_leave_title"), isPresented: $showLeaveAlert) {
            Button(L("common_cancel"), role: .cancel) { }
            Button(L("focus_leave_confirm"), role: .destructive) {
                leaveGroup()
            }
        } message: {
            Text(L("focus_leave_message"))
        }

        .onReceive(ticker) { now = $0 }
        .onReceive(floatTimer) { _ in
            if vm.status == .active { floatPhase += 0.035 }
        }
        .onReceive(sparkleTimer) { _ in
            if vm.status == .active { sparkleSeed += 1 }
        }

        .onChange(of: scenePhase) { _ in
            guard vm.status == .active else { return }

            // scenePhase変化時も UI を即更新（戻ったとき早く見せる）
            uiFocusing = mergedIsFocusing()
            pushFocusingToServer()
        }

        .onAppear {
            guard !didStart else { return }
            didStart = true
            guard !trimmedGroupId.isEmpty else { return }

            vm.startListening(groupId: trimmedGroupId)
            vm.listenSession(groupId: trimmedGroupId)

            detector.start()

            // ✅ initial state
            uiFocusing = mergedIsFocusing()
            pushFocusingToServer()

            detector.onChange = { _ in
                guard vm.status != .ended else { return }

                let real = mergedIsFocusing()

                // ✅ 1) focusingに戻ったら即反映（Break表示を即解除）
                if real {
                    breakDelayTask?.cancel()
                    breakDelayTask = nil
                    DispatchQueue.main.async { uiFocusing = true }
                    pushFocusingToServer()
                    return
                }

                // ✅ 2) Breakに落ちるのは少し遅らせる（チラつき防止 & “戻るのが早い”体感）
                breakDelayTask?.cancel()
                breakDelayTask = Task {
                    try? await Task.sleep(nanoseconds: breakDelaySec)

                    // delay後もまだbreakなら反映
                    let stillBreak = !mergedIsFocusing()
                    if stillBreak {
                        await MainActor.run { uiFocusing = false }
                        pushFocusingToServer()
                    }
                }
            }
        }
        .onDisappear {
            breakDelayTask?.cancel()
            breakDelayTask = nil

            vm.stopListening()
            detector.stop()
            didStart = false
        }
    }

    private func leaveGroup() {
        guard !isLeaving else { return }
        guard !trimmedGroupId.isEmpty else { onExitToRoot(); return }

        isLeaving = true

        // ✅ まず focusing false（表示が綺麗になる）
        GroupRepository.shared.setFocusing(groupId: trimmedGroupId, isFocusing: false)

        GroupRepository.shared.leaveGroup(groupId: trimmedGroupId) { _ in
            DispatchQueue.main.async {
                breakDelayTask?.cancel()
                breakDelayTask = nil

                vm.stopListening()
                detector.stop()
                didStart = false
                isLeaving = false
                onExitToRoot()
            }
        }
    }

    private func mergedIsFocusing() -> Bool {
        let base = detector.isFocusing
        if useScreenSensor && vm.status == .active {
            return (scenePhase == .active) && base
        }
        return base
    }

    private func pushFocusingToServer() {
        GroupRepository.shared.setFocusing(
            groupId: trimmedGroupId,
            isFocusing: mergedIsFocusing()
        )
    }
}


// MARK: - Screens
private extension FocusRoomView {

    var waitingView: some View {
        WaitingRoomView(
            timeText: timeText,
            members: vm.members
        )
        .environmentObject(prefs) // ✅ prefs 전달 (念のため)
        .toolbar(.hidden, for: .tabBar)
    }

    var activeView: some View {
        let focusing = uiFocusing

        return VStack(spacing: 16) {
            VStack(spacing: 10) {
                focusRing(progress: progress, flowers: ringFlowers)

                Text(timeText)
                    .font(.system(size: 36, weight: .semibold))

                Text(focusing ? L("focus_status_active") : L("focus_status_break"))
                    .font(.subheadline)
                    .foregroundStyle(focusing ? .green : .secondary)
            }

            statusCard
        }
        .toolbar(.hidden, for: .tabBar)
    }

    var endedView: some View {
        GroupCompleteSessionView(
            groupId: trimmedGroupId,
            vm: vm,
            onExit: { onExitToRoot() }
        )
        .toolbar(.hidden, for: .tabBar)
    }
}

// MARK: - UI parts
private extension FocusRoomView {

    func headerBar(title: String, onClose: @escaping () -> Void) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(scheme == .dark ? Color(.secondarySystemBackground) : Color.white)
                .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.06),
                        radius: 10, x: 0, y: 6)
                .frame(height: 56)

            Text(title)
                .font(.headline)
                .foregroundStyle(.primary.opacity(0.9))

            HStack {
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary.opacity(0.7))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
            .padding(.trailing, 6)
        }
    }

    func focusRing(progress: Double, flowers: [String]) -> some View {
        let size: CGFloat = 160
        let line: CGFloat = 12

        return ZStack {
            Circle()
                .stroke(Color.primary.opacity(scheme == .dark ? 0.18 : 0.06), lineWidth: line)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: CGFloat(max(0.0, min(progress, 1.0))))
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(red: 0.55, green: 0.75, blue: 0.62),
                            Color(red: 0.45, green: 0.68, blue: 0.72)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: line, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: size, height: size)

            SparkleLayer(seed: sparkleSeed)
                .frame(width: size - 26, height: size - 26)
                .clipped()
                .allowsHitTesting(false)

            FloatingFlowerLayer(flowers: flowers, phase: floatPhase)
                .frame(width: size - 20, height: size - 20)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.08),
                radius: 10, x: 0, y: 10)
    }

    var statusCard: some View {
        GroupTheme.card(scheme: scheme) {
            VStack(alignment: .leading, spacing: 14) {

                HStack {
                    Text(L("focus_team_status"))
                        .font(.headline)

                    Spacer()

                    HStack(spacing: 6) {
                        Circle().frame(width: 8, height: 8).foregroundStyle(.green)
                        Text(L("focus_realtime"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 12) {
                    statusPill(title: L("focus_count_focusing"), value: "\(vm.focusingCount)")
                    statusPill(title: L("focus_count_members"), value: "\(vm.participantCount)")
                }

                VStack(spacing: 10) {
                    ForEach(vm.members) { member in
                        memberRow(member: member, isMe: member.id == myUid)
                    }
                }
            }
        }
    }

    func statusPill(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Color.green)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(scheme == .dark ? 0.12 : 0.04))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    func memberRow(member: GroupMember, isMe: Bool) -> some View {
        let name = displayName(member)
        let emoji = flowerEmoji(from: member.flowerId)
        let avatar = member.avatarEmoji?.trimmingCharacters(in: .whitespacesAndNewlines)

        return HStack(spacing: 12) {
            Text((avatar?.isEmpty == false) ? (avatar ?? "🙂") : "🙂")
                .font(.system(size: 22))
                .frame(width: 34, height: 34)
                .background(
                    Circle().fill(Color.primary.opacity(scheme == .dark ? 0.14 : 0.06))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(isMe ? .semibold : .regular)

                Text(member.isFocusing ? L("focus_member_active") : L("focus_member_waiting"))
                    .font(.caption)
                    .foregroundStyle(member.isFocusing ? Color.green : Color.secondary)
            }

            Spacer()

            Text(member.isFocusing ? emoji : "💤")
                .font(.system(size: 20))
                .opacity(0.9)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isMe ? Color.green.opacity(0.12) : Color.primary.opacity(scheme == .dark ? 0.10 : 0.02))
        )
    }

    func displayName(_ m: GroupMember) -> String {
        if let nick = m.nickname?.trimmingCharacters(in: .whitespacesAndNewlines),
           !nick.isEmpty {
            return nick
        }
        return String(m.id.prefix(6)) + "…"
    }

    func flowerEmoji(from flowerId: String?) -> String {
        guard let id = flowerId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !id.isEmpty else { return "🌸" }

        let sakuraJP = "\u{685C}" // 桜
        let himawariJP = "\u{3072}\u{307E}\u{308F}\u{308A}" // ひまわり
        let baraJP = "\u{30D0}\u{30E9}" // バラ
        let tulipJP = "\u{30C1}\u{30E5}\u{30FC}\u{30EA}\u{30C3}\u{30D7}" // チューリップ
        let lotusJP = "\u{84EE}" // 蓮
        let lavenderJP = "\u{30E9}\u{30D9}\u{30F3}\u{30C0}\u{30FC}" // ラベンダー

        switch id.lowercased() {
        case "sakura", sakuraJP: return "🌸"
        case "sunflower", himawariJP: return "🌻"
        case "rose", baraJP: return "🌹"
        case "tulip", tulipJP: return "🌷"
        case "lotus", lotusJP: return "🪷"
        case "lavender", lavenderJP: return "💜"
        default: return "🌸"
        }
    }
}

// MARK: - Floating flowers layer
private struct FloatingFlowerLayer: View {
    let flowers: [String]
    let phase: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            let positions: [CGPoint] = [
                CGPoint(x: w * 0.35, y: h * 0.36),
                CGPoint(x: w * 0.65, y: h * 0.36),
                CGPoint(x: w * 0.40, y: h * 0.64),
                CGPoint(x: w * 0.60, y: h * 0.64)
            ]

            let arr = (flowers + Array(repeating: "", count: max(0, 4 - flowers.count))).prefix(4)
            ForEach(Array(arr.enumerated()), id: \.offset) { idx, emoji in
                if !emoji.isEmpty {
                    let base = positions[idx]
                    let dx = CGFloat(sin(phase + Double(idx) * 1.4)) * 5
                    let dy = CGFloat(cos(phase * 1.1 + Double(idx) * 1.2)) * 6
                    let rot = Angle.degrees(sin(phase + Double(idx)) * 6)

                    Text(emoji)
                        .font(.system(size: 28))
                        .position(x: base.x + dx, y: base.y + dy)
                        .rotationEffect(rot)
                }
            }
        }
    }
}

// MARK: - Sparkle layer
private struct SparkleLayer: View {
    let seed: Int

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let pts = sparklePoints(seed: seed, count: 9, width: w, height: h)

            ZStack {
                ForEach(pts.indices, id: \.self) { i in
                    SparkleDot(delay: Double(i) * 0.05)
                        .position(pts[i])
                }
            }
        }
    }

    private func sparklePoints(seed: Int, count: Int, width: CGFloat, height: CGFloat) -> [CGPoint] {
        func rand(_ n: Int) -> Double {
            let x = (seed + 1) * 1103515245 &+ 12345 &+ n * 99991
            let v = (x % 10000)
            return Double(v) / 10000.0
        }

        let cx = width / 2
        let cy = height / 2
        let rMax = min(width, height) * 0.48

        return (0..<count).map { i in
            let a = rand(i) * Double.pi * 2
            let r = sqrt(rand(i + 77)) * Double(rMax)
            let x = cx + CGFloat(cos(a) * r)
            let y = cy + CGFloat(sin(a) * r)
            return CGPoint(x: x, y: y)
        }
    }
}

private struct SparkleDot: View {
    let delay: Double
    @State private var show = false

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: 10, weight: .semibold))
            .opacity(show ? 0.95 : 0.0)
            .scaleEffect(show ? 1.0 : 0.6)
            .blur(radius: show ? 0.0 : 1.2)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.35).delay(delay)) {
                    show = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.55 + delay) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        show = false
                    }
                }
            }
    }
}
