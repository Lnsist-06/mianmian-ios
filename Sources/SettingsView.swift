import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    // 电脑那只
    @State private var address = ServerStore.base
    @State private var testing = false
    @State private var result: String?
    @State private var resultOK = false

    // 直连 API（手机自己聊）
    @State private var remoteEnabled = RemoteStore.enabled
    @State private var remoteBase = RemoteStore.base
    @State private var remoteModel = RemoteStore.model
    @State private var remoteKey = ""
    @State private var keyStoreError: String?

    @State private var voiceOn = UserDefaults.standard.object(forKey: "voiceOn") as? Bool ?? true

    @State private var apiTesting = false
    @State private var apiResult: String?
    @State private var apiOK = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://192.168.117.237:8089", text: $address)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("电脑那边绵绵的地址")
                } footer: {
                    Text("填电脑的局域网 IP 加端口。手机和电脑连同一个 Wi-Fi。电脑上 ipconfig 看 IPv4 地址。端口是 8089。")
                }

                Section {
                    Button {
                        test()
                    } label: {
                        HStack {
                            Text(testing ? "正在连…" : "测一下能不能连上")
                            Spacer()
                            if testing { ProgressView() }
                        }
                    }
                    .disabled(testing)

                    if let r = result {
                        Text(r)
                            .font(.system(size: 13))
                            .foregroundStyle(resultOK ? Color.green : Color.red)
                    }
                }

                Section {
                    Toggle("开着", isOn: $remoteEnabled)

                    if remoteEnabled {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("接口地址")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            TextField("https://api.openai.com/v1", text: $remoteBase)
                                .keyboardType(.URL)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("API Key")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            SecureField("sk-...", text: $remoteKey)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("模型名")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            TextField("gpt-4o-mini", text: $remoteModel)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }

                        Button {
                            testAPI()
                        } label: {
                            HStack {
                                Text(apiTesting ? "正在问…" : "试一句")
                                Spacer()
                                if apiTesting { ProgressView() }
                            }
                        }
                        .disabled(apiTesting)

                        if let r = apiResult {
                            Text(r)
                                .font(.system(size: 13))
                                .foregroundStyle(apiOK ? Color.green : Color.red)
                        }
                    }
                } header: {
                    Text("手机直连 API（不经过电脑）")
                } footer: {
                    Text("开了以后聊天走这里，人设是精简版；关着就走电脑那只，是完整的她。兼容 OpenAI 格式的都能填（DeepSeek、通义、Kimi 等，地址填到 /v1 为止）。API Key 会保存在 iPhone 钥匙串中。远程服务请使用 HTTPS。")
                }

                if let keyStoreError {
                    Section {
                        Text(keyStoreError)
                            .font(.system(size: 13))
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Toggle("她说话要出声", isOn: $voiceOn)
                } header: {
                    Text("声音")
                } footer: {
                    Text("连电脑时用她自己那把克隆嗓音；走 API 时用手机自带的中文嗓音，音色没她本人像。")
                }

                Section {
                    Text("电脑那边一共 132 个接口，这一版接了聊天、声音、状态、她的样子。心情、记忆、日程排在后面。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .task {
                loadSettings()
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveSettings()
                    }
                    .bold()
                }
            }
        }
    }

    private func loadSettings() {
        address = ServerStore.base
        remoteEnabled = RemoteStore.enabled
        remoteBase = RemoteStore.base
        remoteModel = RemoteStore.model
        voiceOn = UserDefaults.standard.object(forKey: "voiceOn") as? Bool ?? true
        result = nil
        apiResult = nil
        keyStoreError = nil
        do {
            remoteKey = try RemoteStore.loadKey()
            keyStoreError = nil
        } catch {
            keyStoreError = error.localizedDescription
        }
    }

    private func saveSettings() {
        do {
            try RemoteStore.saveKey(remoteKey)
            ServerStore.base = address
            RemoteStore.enabled = remoteEnabled
            RemoteStore.base = remoteBase
            RemoteStore.model = remoteModel
            UserDefaults.standard.set(voiceOn, forKey: "voiceOn")
            keyStoreError = nil
            dismiss()
        } catch {
            keyStoreError = error.localizedDescription
        }
    }

    private func test() {
        testing = true
        result = nil
        Task {
            do {
                let a = try await PetAPI.activity(base: address)
                let p = try await PetAPI.profile(base: address)
                await MainActor.run {
                    testing = false
                    resultOK = true
                    result = "连上了：\(p.name) · \(a.pretty)"
                }
            } catch {
                await MainActor.run {
                    testing = false
                    resultOK = false
                    result = "连不上：\(error.localizedDescription)"
                }
            }
        }
    }

    private func testAPI() {
        apiTesting = true
        apiResult = nil
        Task {
            do {
                let r = try await RemoteAPI.test(base: remoteBase, key: remoteKey, model: remoteModel)
                await MainActor.run {
                    apiTesting = false
                    apiOK = true
                    apiResult = "通了，她回：\(r)"
                }
            } catch {
                await MainActor.run {
                    apiTesting = false
                    apiOK = false
                    apiResult = "没通：\(error.localizedDescription)"
                }
            }
        }
    }
}
