import SwiftUI

/// Step-by-step instructions for the one-time Shortcuts setup that makes
/// Apple Pay payments appear in the app.
struct AutomationGuideView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// Shown when the guide is presented as a sheet rather than pushed.
    var showsCloseButton = false

    private var steps: [(title: L, body: L)] {
        [
            (.step1Title, .step1Body),
            (.step2Title, .step2Body),
            (.step3Title, .step3Body),
            (.step4Title, .step4Body),
            (.step5Title, .step5Body),
            (.step6Title, .step6Body),
        ]
    }

    private var notes: [(symbol: String, text: L)] {
        [
            ("creditcard", .guideNoteApplePayOnly),
            ("exclamationmark.circle", .guideNoteReview),
            ("lock", .guideNotePrivacy),
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(settings.t(.guideIntro))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 14) {
                            Text(String(index + 1))
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Color.accentColor, in: Circle())
                            VStack(alignment: .leading, spacing: 4) {
                                Text(settings.t(step.title))
                                    .font(.body.weight(.semibold))
                                Text(settings.t(step.body))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .card()

                Button {
                    if let url = URL(string: "shortcuts://") {
                        openURL(url)
                    }
                } label: {
                    Label(settings.t(.openShortcuts), systemImage: "arrow.up.forward.app")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                VStack(alignment: .leading, spacing: 14) {
                    Text(settings.t(.goodToKnow))
                        .font(.headline)
                    ForEach(Array(notes.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: item.symbol)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 24)
                            Text(settings.t(item.text))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .card()
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(settings.t(.guideTitle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button(settings.t(.ok)) {
                        dismiss()
                    }
                }
            }
        }
    }
}
