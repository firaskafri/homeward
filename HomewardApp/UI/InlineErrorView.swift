import SwiftUI

struct InlineErrorView: View {
    let message: String
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: HomewardSpacing.medium) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(HomewardTone.critical.color)
                .frame(width: 20)
                .accessibilityHidden(true)

            Text(message)
                .font(.callout)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: HomewardSpacing.medium)
            Button("Dismiss", action: dismiss)
                .controlSize(.small)
                .accessibilityHint("Clears this error message")
        }
        .padding(HomewardSpacing.medium)
        .background(
            HomewardTone.critical.color.opacity(0.08),
            in: RoundedRectangle(
                cornerRadius: HomewardMetrics.cardCornerRadius,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: HomewardMetrics.cardCornerRadius,
                style: .continuous
            )
            .strokeBorder(HomewardTone.critical.color.opacity(0.25))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inline.error")
    }
}
