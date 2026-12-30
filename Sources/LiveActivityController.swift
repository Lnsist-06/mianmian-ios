import Foundation
import ActivityKit

/// 管灵动岛 / 锁屏实时活动：开始一个、状态变了就更新、不需要了就结束。
/// 注意：iOS 只允许 App 在前台时「开始」实时活动；后台只能更新已有的那个。
/// 所以这里设计成「App 一进前台就把当前状态推上去，之后随轮询一起更新」。
@available(iOS 16.1, *)
final class LiveActivityController {

    static let shared = LiveActivityController()

    private var current: Activity<MianmianActivityAttributes>?
    private var lastTitle: String?

    private init() {
        // App 冷启动时，把系统里还在跑的旧活动认回来，避免重复开新的
        if let alive = Activity<MianmianActivityAttributes>.activities.first {
            current = alive
            lastTitle = alive.contentState.title
        }
    }

    /// 用她最新的状态同步到灵动岛
    func sync(petName: String, activity: PetActivity) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let title = activity.pretty
        let emoji = activity.emoji

        // 状态没变就不重复推送，省电
        if title == lastTitle, current != nil { return }

        let state = MianmianActivityAttributes.ContentState(emoji: emoji, title: title, updatedAt: Date())

        if let running = current {
            lastTitle = title
            Task { await running.update(using: state) }
            return
        }

        do {
            current = try Activity.request(
                attributes: MianmianActivityAttributes(petName: petName),
                contentState: state,
                pushType: nil
            )
            lastTitle = title
        } catch {
            // 用户关了实时活动开关之类的，静默放弃就行
            current = nil
        }
    }

    /// 收工，清掉所有实时活动
    func endAll() {
        Task {
            for running in Activity<MianmianActivityAttributes>.activities {
                await running.end(dismissalPolicy: .immediate)
            }
            current = nil
            lastTitle = nil
        }
    }
}
