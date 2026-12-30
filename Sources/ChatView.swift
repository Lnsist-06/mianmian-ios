import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    var mine: Bool
    var text: String
    var failed: Bool = false
    var viaAPI: Bool = false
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

    @ObservedObject private var voice = VoicePlayer.shared
    @AppStorage("remoteEnabled") private var remoteEnabled = false
    @AppStorage("voiceOn") private var voiceOn = true

    private let bg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let bubbleMine = Color(red: 0.95, green: 0.62, blue: 0.68)
    private let bubblePet = Color(red: 0.16, green: 0.16, blue: 0.19)

    private var directMode: Bool { remoteEnabled }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                chatList
                inputBar
            }
            .background(bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(petName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(.white.opacity(0.8))
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .onChange(of: directMode) { isDirect in
                Task {
                    await loadProfile()
                    if !isDirect { await refreshActivity() }
                }
            }
            .task {
                await loadProfile()
                if !directMode { await refreshActivity() }
                await loop()
            }
        }
    }

    // MARK: 顶部：她的样子 + 她在干嘛

    private var header: some View {
        HStack(spacing: 12) {
            PetAvatar(act: activity.act, size: 52)

            VStack(alignment: .leading, spacing: 2) {
                Text(petName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                HStack(spacing: 5) {
                    Text(activity.emoji)
                        .font(.system(size: 12))
                    Text(activity.pretty)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text(statusText)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                }
                if voice.speaking {
                    Text("在说…")
                        .font(.system(size: 10))
                        .foregroundStyle(bubbleMine.opacity(0.9))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.035))
    }

    private var statusDotColor: Color {
        if directMode { return bubbleMine }
        return online ? .green : .gray
    }

    private var statusText: String {
        if directMode { return online ? "直连 API" : "API 待验证" }
        return online ? "已连上" : "没连上"
    }

    // MARK: 消息区

    private var chatList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if messages.isEmpty {
                        VStack(spacing: 14) {
                            GIFView(name: "pet_appear")
                                .frame(width: 120, height: 120)
                                .padding(.top, 30)
                            Text(sentinelHint)
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.35))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10)
                    }

                    ForEach(messages) { m in
                        row(m).id(m.id)
                    }

                    if sending {
                        HStack(spacing: 8) {
                            PetAvatar(act: activity.act, size: 26)
                            HStack(spacing: 5) {
                                ForEach(0..<3, id: \.self) { _ in
                                    Circle()
                                        .fill(bubbleMine.opacity(0.6))
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(bubblePet)
                            )
                        }
                        .padding(.leading, 2)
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

    private var sentinelHint: String {
        if directMode {
            return "手机上直连 API 在跑，\n说句话试试。"
        }
        return "说句话试试，她在电脑那边等着。"
    }

    @ViewBuilder
    private func row(_ m: ChatMessage) -> some View {
        if m.mine {
            HStack {
                Spacer(minLength: 44)
                Text(m.text)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(bubbleMine)
                    )
            }
        } else {
            HStack(alignment: .bottom, spacing: 7) {
                PetAvatar(act: activity.act, size: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(m.text)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(m.failed ? Color.red.opacity(0.22) : bubblePet)
                        )
                    if m.viaAPI {
                        Text("直连 API")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.25))
                            .padding(.leading, 4)
                    }
                }
                .onTapGesture {
                    guard !m.failed, voiceOn else { return }
                    speak(m.text)
                }

                Spacer(minLength: 44)
            }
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
        let history = messages.suffix(20).compactMap { message -> ChatContextMessage? in
            guard !message.failed else { return nil }
            return ChatContextMessage(
                role: message.mine ? .user : .assistant,
                content: message.text
            )
        }
        input = ""
        messages.append(ChatMessage(mine: true, text: text))
        sending = true

        Task {
            if directMode {
                do {
                    let reply = try await RemoteAPI.chat(text, history: history)
                    await MainActor.run {
                        messages.append(ChatMessage(mine: false, text: reply, viaAPI: true))
                        sending = false
                        online = true
                    }
                    if voiceOn { speak(reply) }
                } catch {
                    let msg = error.localizedDescription
                    await MainActor.run {
                        messages.append(ChatMessage(mine: false,
                                                    text: "API 没通：「\(msg)」",
                                                    failed: true,
                                                    viaAPI: true))
                        sending = false
                        online = false
                    }
                }
                return
            }

            do {
                let r = try await PetAPI.chat(text)
                let reply = r.text
                await MainActor.run {
                    messages.append(ChatMessage(mine: false, text: reply))
                    sending = false
                    online = true
                }
                if voiceOn { speak(reply) }
            } catch {
                let msg = error.localizedDescription
                await MainActor.run {
                    messages.append(ChatMessage(mine: false,
                                                text: "没接上：「\(msg)」",
                                                failed: true))
                    sending = false
                    online = false
                }
            }
        }
    }

    private func speak(_ text: String) {
        if directMode {
            SpeechReader.shared.speak(text)
        } else {
            voice.speak(text)
        }
    }

    private func loadProfile() async {
        if directMode {
            do {
                let key = try RemoteStore.loadKey()
                let configured = !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    && !RemoteStore.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                await MainActor.run { online = configured }
            } catch {
                await MainActor.run { online = false }
            }
            return
        }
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
            if !directMode { await refreshActivity() }
        }
    }
}
