import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    var mine: Bool
    var text: String
    var failed: Bool = false
}

struct ChatView: View {
    @State private var messages: [ChatMessage] = []
    @State private var input = ""
    @State private var sending = false
    @State private var activity = PetActivity(act: "idle", sub: "")
    @State private var online = false
    @State private var petName = "绵绵"
    @State private var showSettings = false
    @FocusState private var inputFocused: Bool

    private let bg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let bubbleMine = Color(red: 0.95, green: 0.62, blue: 0.68)
    private let bubblePet = Color(red: 0.16, green: 0.16, blue: 0.19)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                statusBar
                chatList
                inputBar
            }
            .background(bg.ignoresSafeArea())
            .navigationTitle(petName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(.white)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .task {
                await loadProfile()
                await refreshActivity()
                await loop()
            }
        }
    }

    // MARK: 顶部状态

    private var statusBar: some View {
        HStack(spacing: 8) {
            Text(activity.emoji)
                .font(.system(size: 18))
            Text(activity.pretty)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            Circle()
                .fill(online ? Color.green : Color.gray)
                .frame(width: 7, height: 7)
            Text(online ? "已连上" : "没连上")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.03))
    }

    // MARK: 消息区

    private var chatList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if messages.isEmpty {
                        Text("说句话试试，她在电脑那边等着。")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.35))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                    ForEach(messages) { m in
                        row(m).id(m.id)
                    }
                    if sending {
                        HStack(spacing: 6) {
                            ProgressView().tint(.white.opacity(0.5))
                            Text("正在回…")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(.leading, 4)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _ in
                guard let last = messages.last else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ m: ChatMessage) -> some View {
        HStack {
            if m.mine { Spacer(minLength: 40) }
            Text(m.text)
                .font(.system(size: 15))
                .foregroundStyle(m.mine ? Color.black.opacity(0.85) : Color.white.opacity(0.92))
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(m.failed ? Color.red.opacity(0.25) : (m.mine ? bubbleMine : bubblePet))
                )
            if !m.mine { Spacer(minLength: 40) }
        }
    }

    // MARK: 输入区

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("跟她说点什么…", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .focused($inputFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                )
                .foregroundStyle(.white)
                .submitLabel(.send)

            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(canSend ? bubbleMine : Color.white.opacity(0.2))
            }
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.35))
    }

    private var canSend: Bool {
        !sending && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: 动作

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !sending else { return }
        input = ""
        messages.append(ChatMessage(mine: true, text: text))
        sending = true

        Task {
            do {
                let r = try await PetAPI.chat(text)
                await MainActor.run {
                    messages.append(ChatMessage(mine: false, text: r.text))
                    sending = false
                    online = true
                }
            } catch {
                await MainActor.run {
                    messages.append(ChatMessage(mine: false,
                                                text: "没接上：「\(error.localizedDescription)」",
                                                failed: true))
                    sending = false
                    online = false
                }
            }
        }
    }

    private func loadProfile() async {
        do {
            let p = try await PetAPI.profile()
            await MainActor.run {
                petName = p.name
                online = true
            }
        } catch {
            await MainActor.run { online = false }
        }
    }

    private func refreshActivity() async {
        do {
            let a = try await PetAPI.activity()
            let name = await MainActor.run { petName }
            await MainActor.run {
                activity = a
                online = true
            }
            // 顺手把她的状态同步到灵动岛 / 锁屏
            if #available(iOS 16.1, *) {
                LiveActivityController.shared.sync(petName: name, activity: a)
            }
        } catch {
            await MainActor.run { online = false }
        }
    }

    private func loop() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            await refreshActivity()
        }
    }
}
