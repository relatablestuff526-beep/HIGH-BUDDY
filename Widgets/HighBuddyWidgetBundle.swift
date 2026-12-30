import WidgetKit
import SwiftUI

@main
public struct HighBuddyWidgetBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        CompanionShortcutWidget()
        DailyQuestionWidget()
        RandomFactWidget()
        ComfortModeWidget()
    }
}
