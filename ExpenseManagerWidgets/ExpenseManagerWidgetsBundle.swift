import WidgetKit
import SwiftUI

@main
struct ExpenseManagerWidgetsBundle: WidgetBundle {
    var body: some Widget {
        QuickAddControlWidget()
        QuickAddHomeWidget()
    }
}
