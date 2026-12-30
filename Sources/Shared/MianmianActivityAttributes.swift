import Foundation
import ActivityKit

/// 主 App 和小组件扩展共用的灵动岛 / 锁屏数据结构。
/// 两边必须用同一份定义，否则系统不认。
@available(iOS 16.1, *)
public struct MianmianActivityAttributes: ActivityAttributes {

    /// 会变的那部分：她此刻在干嘛
    public struct ContentState: Codable, Hashable {
        /// 状态小图标，比如 🎧
        public var emoji: String
        /// 状态文字，比如「一起听」
        public var title: String
        /// 最后一次刷新时间
        public var updatedAt: Date

        public init(emoji: String, title: String, updatedAt: Date = Date()) {
            self.emoji = emoji
            self.title = title
            self.updatedAt = updatedAt
        }
    }

    /// 不变的那部分：她叫什么
    public var petName: String

    public init(petName: String) {
        self.petName = petName
    }
}
