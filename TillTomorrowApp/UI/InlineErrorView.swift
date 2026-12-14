import SwiftUI

struct InlineErrorView: View {
    let message: String
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TillTomorrowSpacing.medium) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(TillTomorrowTone.critical.color)
                .frame(width: 20)
                .accessibilityHidden(true)

            Text(message)
                .font(.callout)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: TillTomorrowSpacing.medium)
            Button("Dismiss", action: dismiss)
                .controlSize(.small)
                .accessibilityHint("Clears this error message")
        }
        .padding(TillTomorrowSpacing.medium)
        .background(
            TillTomorrowTone.critical.color.opacity(0.08),
            in: RoundedRectangle(
                cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: TillTomorrowMetrics.cardCornerRadius,
                style: .continuous
            )
            .strokeBorder(TillTomorrowTone.critical.color.opacity(0.25))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inline.error")
    }
}
