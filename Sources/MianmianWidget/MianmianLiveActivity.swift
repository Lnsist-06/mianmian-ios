import WidgetKit
import SwiftUI
import ActivityKit

/// 灵动岛 + 锁屏上的绵绵。
/// 锁屏：一条长条卡片；灵动岛：展开态、收起态、极简态三套。
struct MianmianLiveActivity: Widget {

    private let cream = Color(red: 0.95, green: 0.62, blue: 0.68)
    private let cardBG = Color(red: 0.10, green: 0.10, blue: 0.13)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MianmianActivityAttributes.self) { context in

            // MARK: 锁屏 / 通知中心
            HStack(spacing: 12) {
                Text(context.state.emoji)
                    .font(.system(size: 26))

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.attributes.petName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    Text(context.state.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Text("在电脑那边")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .activityBackgroundTint(cardBG)
            .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in

            DynamicIsland {
                // MARK: 展开态
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.emoji)
                        .font(.system(size: 26))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.attributes.petName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("她在电脑那边陪着你")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.top, 2)
                }
            } compactLeading: {
                // MARK: 收起态左边：小图标
                Text(context.state.emoji)
                    .font(.system(size: 15))
            } compactTrailing: {
                // MARK: 收起态右边：状态文字
                Text(context.state.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .frame(maxWidth: 62)
            } minimal: {
                // MARK: 和别的活动挤在一起时的极简态
                Text(context.state.emoji)
                    .font(.system(size: 15))
            }
            .keylineTint(cream)
        }
    }
}
