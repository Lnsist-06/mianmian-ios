# 绵绵 iPhone 版

把桌宠「绵绵小宠物」搬到 iPhone 的第一版骨架。目标是**自己用**，不上架，不花钱。

## 这一版做了什么

- 连你电脑上跑着的 `server.js`（局域网）
- 跟她发消息、看她回（走 `/api/chat`）
- 顶部显示她此刻在电脑上干嘛（走 `/api/pet-activity`：睡觉 / 刷手机 / 一起听 / 发呆）
- 设置里能填电脑地址、一键测连通

后面几版再加：语音、灵动岛 / 锁屏、画中画悬浮。

## 目录

```
project.yml              XcodeGen 工程描述（不用手点 Xcode 建工程）
Sources/
  MianmianApp.swift      App 入口
  ChatView.swift         聊天主界面
  SettingsView.swift     服务器地址设置
  PetAPI.swift           接口层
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

## 改代码后

改完 `Sources/` 里的文件直接推 GitHub，Actions 会重新出包。
本地想调结构就改 `project.yml`，它是工程配置的唯一来源。
