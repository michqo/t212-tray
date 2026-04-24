import WidgetKit
import SwiftUI

/// Entry point for the widget extension. A single widget definition
/// is registered; multiple sizes are handled inside `WidgetView`.
@main
struct T212WidgetBundle: WidgetBundle {
    var body: some Widget {
        T212Widget()
    }
}

struct T212Widget: Widget {
    let kind: String = "T212Widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Trading212")
        .description("Your Trading212 account at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
