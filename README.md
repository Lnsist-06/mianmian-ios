# 绵绵 iPhone 版

把桌宠「绵绵小宠物」带到 iPhone，目标是**自己用**，不上架，不花钱。

## 这一版做了什么

- 连你电脑上跑着的 `server.js`（局域网）
- 跟她发消息、看她回（走 `/api/chat`）
- 顶部显示她此刻在电脑上干嘛（走 `/api/pet-activity`：睡觉 / 刷手机 / 一起听 / 发呆）
- 语音播放、灵动岛与锁屏实时活动
- 设置里能填电脑地址、一键测连通；也可配置 OpenAI 兼容 API 直连聊天
- API Key 保存在 iPhone 钥匙串中；旧版保存在偏好设置里的 Key 会在首次读取时迁移

画中画悬浮等功能尚未实现。

## 目录

```
project.yml              XcodeGen 工程描述（不用手点 Xcode 建工程）
Sources/
  MianmianApp.swift      App 入口
  ChatView.swift         聊天主界面
  SettingsView.swift     服务器与模型 API 设置
  PetAPI.swift           电脑端服务接口
  RemoteAPI.swift        OpenAI 兼容聊天接口
  APIKeyStore.swift      iOS 钥匙串存储
.github/workflows/
  build-ipa.yml          云端 macOS 打包，产出未签名 ipa
```

## 怎么出包（不用买 Mac）

1. 把整个 `绵绵iPhone` 文件夹推到一个 GitHub 仓库（private 也行）
2. 仓库的 Actions 里会自动跑 `build-ipa`
3. 跑完在 Actions 页面的 Artifacts 里下 `MianmianiPhone-ipa`

## 怎么装到手机（免费，7 天有效）

用 **AltStore** 或 **Sideloadly**，拿你自己的 Apple ID 给这个 ipa 签名：

- **Sideloadly**（Windows 就能用，最省事）：插数据线 → 拖 ipa 进去 → 填 Apple ID → Start
- **AltStore**：装在电脑上后，手机和电脑同 Wi-Fi 时会自动续签，7 天到期自动帮你重签，不用手动

免费签名限制：一个 Apple ID 最多同时装 3 个自签 App，证书 7 天过期。

## 连不上怎么办

1. 电脑上确认服务在跑：浏览器打开 `http://127.0.0.1:8089/api/pet-activity`，有 JSON 就说明活着
2. 手机和电脑必须在**同一个 Wi-Fi**
3. Windows 防火墙要放行 8089 端口（专用网络）
4. App 里填的地址是**电脑的局域网 IP + 8089**，例如 `http://192.168.117.237:8089`（已经内置成默认值）

远程模型服务应使用 HTTPS。电脑局域网服务可使用 HTTP；应用只为本地网络保留 ATS 例外，不允许任意远程明文 HTTP。
设置里的修改点「保存」后生效；「取消」会放弃未保存的更改。「试一句」只验证当前填写的 API 配置，不会先保存密钥或设置。
手机直连 API 时，每次请求会附带最近 20 条未标记失败的聊天消息作为上下文；聊天记录只保存在当前运行期间，关闭应用后不会恢复。

## 改代码后

改完 `Sources/` 里的文件推送到 GitHub 后，Actions 会重新出包；向 `main` 提交 Pull Request 时也会自动编译验证。
本地想调结构就改 `project.yml`，它是工程配置的唯一来源。
