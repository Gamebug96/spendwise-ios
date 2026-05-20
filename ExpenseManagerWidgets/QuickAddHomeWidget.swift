import WidgetKit
import SwiftUI

struct QuickAddTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickAddEntry {
        QuickAddEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickAddEntry) -> Void) {
        completion(QuickAddEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickAddEntry>) -> Void) {
        completion(Timeline(entries: [QuickAddEntry(date: .now)], policy: .never))
    }
}

struct QuickAddEntry: TimelineEntry {
    let date: Date
}

struct QuickAddHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "com.gamebug.expmanager.home.quickadd",
            provider: QuickAddTimelineProvider()
        ) { _ in
            QuickAddHomeWidgetView()
                .widgetURL(URL(string: "expensemanager://quickadd")!)
        }
        .configurationDisplayName("Add Expense")
        .description("Tap to log an expense instantly.")
        .supportedFamilies([.systemSmall])
    }
}

struct QuickAddHomeWidgetView: View {
    var body: some View {
        widgetContent
            .containerBackground(for: .widget) {
                widgetGradient
            }
    }

    private var widgetContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            Text("₹")
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            VStack(alignment: .leading, spacing: 1) {
                Text("Add")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Expense")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var widgetGradient: some View {
        LinearGradient(
            stops: [
                .init(color: Color(red: 0.38, green: 0.27, blue: 0.98), location: 0),
                .init(color: Color(red: 0.62, green: 0.15, blue: 0.90), location: 1),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

#Preview(as: .systemSmall) {
    QuickAddHomeWidget()
} timeline: {
    QuickAddEntry(date: .now)
}
