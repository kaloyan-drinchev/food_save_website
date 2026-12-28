import SwiftUI

/// The one-time Shortcuts setup that makes Apple Pay payments appear in the app.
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
        ]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 14) {
                            Text(String(index + 1))
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Color.onAccent)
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
                    Text(settings.t(.openShortcuts))
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(16)
        }
        .background(Color.appBackground)
        .navigationTitle("Apple Pay")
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
        .onAppear {
            settings.setupDone = true
        }
    }
}
