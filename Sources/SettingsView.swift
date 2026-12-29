import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var address = ServerStore.base
    @State private var testing = false
    @State private var result: String?
    @State private var resultOK = false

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
                    Text("填你电脑的局域网 IP 加端口。手机和电脑要连同一个 Wi-Fi。电脑上跑 ipconfig 能看到 IPv4 地址。")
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
                    Text("这一版先只做了聊天和状态。语音、灵动岛、画中画悬浮在后面几版加。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        ServerStore.base = address
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }

    private func test() {
        ServerStore.base = address
        testing = true
        result = nil
        Task {
            do {
                let a = try await PetAPI.activity()
                let p = try await PetAPI.profile()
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
}
