import WidgetKit
import SwiftUI

struct QuickAddControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.gamebug.expmanager.control.quickadd") {
            ControlWidgetButton(action: OpenQuickAddIntent()) {
                Label("Add Expense", systemImage: "indianrupeesign.circle.fill")
            }
        }
        .displayName("Add Expense")
        .description("Log an expense instantly from Control Center.")
    }
}
