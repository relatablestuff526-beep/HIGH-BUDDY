import SwiftUI

public struct OnboardingView: View {
    @ObservedObject public var store: PersistenceStore
    @State private var step: Int = 0
    @State private var buddyName: String = "Buddy"
    @State private var selectedPersonalityID: String = BuiltInPersonality.buddy.rawValue

    public init(store: PersistenceStore) {
        self.store = store
        self._buddyName = State(initialValue: store.settings.companionName)
        self._selectedPersonalityID = State(initialValue: store.settings.selectedPersonalityID)
    }

    public var body: some View {
        ZStack {
            AmbientGradientBackground(
                palette: store.settings.accentPalette,
                intensity: store.settings.animationIntensity
            )

            VStack(spacing: 24) {
                Spacer(minLength: 16)

                CompanionAvatarView(
                    mood: step == 2 ? .supportive : (step == 1 ? .curious : .happy),
                    style: store.settings.companionAppearance,
                    palette: store.settings.accentPalette,
                    size: 148
                )

                TabView(selection: $step) {
                    welcomeStep.tag(0)
                    personalizeStep.tag(1)
                    privacySafetyStep.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(maxHeight: 330)

                HStack(spacing: 12) {
                    if step > 0 {
                        Button("Back") {
                            withAnimation { step -= 1 }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 18)
                    }

                    PrimaryActionButton(
                        step == 2 ? "Meet \(buddyName.isEmpty ? "Buddy" : buddyName)" : "Continue",
                        systemImage: step == 2 ? "sparkles" : "arrow.right",
                        palette: store.settings.accentPalette
                    ) {
                        if step < 2 {
                            withAnimation { step += 1 }
                        } else {
                            completeOnboarding()
                        }
                    }
                    .accessibilityIdentifier("onboardingPrimaryButton")
                }
                .padding(.horizontal)
                .padding(.bottom, 16)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var welcomeStep: some View {
        GlassCard(padding: 20, cornerRadius: 24) {
            VStack(spacing: 12) {
                Text("Welcome to HIGH BUDDY")
                    .font(HBTypography.heroTitle)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text("Your friendly, offline-ready iOS companion for text & voice chats, weird facts, stories, mini games, ambient soundscapes, and calm Comfort Mode.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                Label("No accounts • No paid APIs • 100% private", systemImage: "lock.shield.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(HBTheme.emerald)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal)
    }

    private var personalizeStep: some View {
        GlassCard(padding: 20, cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Make It Yours")
                    .font(HBTypography.sectionTitle)
                    .foregroundStyle(.white)

                TextField("Companion Name", text: $buddyName)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                    .foregroundStyle(.white)

                Text("Starting Vibe")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HBTheme.cyan)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(PersonalityCatalog.builtIn.prefix(5)) { p in
                            let picked = selectedPersonalityID == p.id
                            Button {
                                selectedPersonalityID = p.id
                                HapticsManager.shared.selection()
                            } label: {
                                Label(p.name, systemImage: p.sfSymbol)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(picked ? HBTheme.violet : Color.white.opacity(0.10)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var privacySafetyStep: some View {
        GlassCard(padding: 20, cornerRadius: 24, glowColor: HBTheme.emerald) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Privacy & Responsible Companion", systemImage: "shield.checkered")
                    .font(HBTypography.cardTitle)
                    .foregroundStyle(HBTheme.emerald)
                Text("• Your chats stay locally on this iPhone.\n• Microphone is used only when you actively talk in Voice Mode — never in the background.\n• HIGH BUDDY is a friendly digital companion, never a medical professional, and never encourages substance use or unsafe choices.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.82))
                    .lineSpacing(4)
            }
        }
        .padding(.horizontal)
    }

    private func completeOnboarding() {
        let trimmed = buddyName.trimmingCharacters(in: .whitespacesAndNewlines)
        store.settings.companionName = trimmed.isEmpty ? "Buddy" : trimmed
        store.settings.selectedPersonalityID = selectedPersonalityID
        store.settings.hasCompletedOnboarding = true
        HapticsManager.shared.success()
    }
}
