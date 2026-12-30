import SwiftUI

public struct SafetyCompanionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @ObservedObject public var store: PersistenceStore
    public let onOpenComfort: () -> Void

    @State private var showTrustedContactEditor = false

    public init(store: PersistenceStore, onOpenComfort: @escaping () -> Void) {
        self.store = store
        self.onOpenComfort = onOpenComfort
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                GlassCard(glowColor: HBTheme.emerald) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Calm, Nonjudgmental Safety Hub", systemImage: "shield.checkered")
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(HBTheme.emerald)
                        Text("HIGH BUDDY is a friendly companion — never a medical professional. If something feels off, you're not in trouble, and getting help early is always the smart move.")
                            .font(.subheadline)
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    }
                }

                // Trusted Contact Shortcut
                GlassCard(glowColor: HBTheme.cyan) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Trusted Person Shortcut", systemImage: "person.crop.circle.badge.checkmark")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.cyan)
                            Spacer()
                            Button(store.settings.trustedContact.isConfigured ? "Edit" : "Set Up") {
                                showTrustedContactEditor = true
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.cyan)
                        }

                        if store.settings.trustedContact.isConfigured {
                            Text("\(store.settings.trustedContact.name) (\(store.settings.trustedContact.relationship))")
                                .font(.headline)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                            HStack(spacing: 10) {
                                if let tel = store.settings.trustedContact.telURL {
                                    Button {
                                        openURL(tel)
                                    } label: {
                                        Label("Call Now", systemImage: "phone.fill")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.emerald))
                                    }
                                }
                                if let sms = store.settings.trustedContact.smsURL {
                                    Button {
                                        openURL(sms)
                                    } label: {
                                        Label("Text", systemImage: "message.fill")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.cyan))
                                    }
                                }
                            }
                        } else {
                            Text("Add a trusted friend or family member so you can call or text them with one tap whenever you want company or a safe ride.")
                                .font(.footnote)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                    }
                }

                // Feeling anxious or overwhelmed
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Feeling Anxious or Overwhelmed?", systemImage: "leaf.fill")
                            .font(HBTypography.cardTitle)
                            .foregroundStyle(HBTheme.emerald)
                        VStack(alignment: .leading, spacing: 6) {
                            bullet("Move to a quiet, comfortable space with softer lighting.")
                            bullet("Sip cool water slowly and sit with your feet flat on the floor.")
                            bullet("Use 4-4-6 breathing — intense moments peak and naturally settle.")
                            bullet("Call or text someone you trust if hearing a familiar voice helps.")
                            bullet("Never drive if you feel altered, dizzy, or tired.")
                        }
                        PrimaryActionButton("Open Comfort Mode & Breathing", systemImage: "wind", palette: .emeraldPulse) {
                            onOpenComfort()
                        }
                        .padding(.top, 4)
                    }
                }

                // Severe Symptoms Emergency Card
                GlassCard(glowColor: HBTheme.coral) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("When to Get Immediate Medical Help", systemImage: "cross.case.fill")
                            .font(HBTypography.cardTitle)
                            .foregroundStyle(HBTheme.coral)
                        Text("Do not wait or try to sleep it off if you or someone with you experiences:")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                        VStack(alignment: .leading, spacing: 5) {
                            bullet("Difficulty breathing or shortness of breath")
                            bullet("Chest pain, pressure, or tightness")
                            bullet("Seizures or uncontrollable shaking")
                            bullet("Inability to stay awake or losing consciousness")
                            bullet("Severe confusion, bluish lips, or nonstop vomiting")
                        }

                        HStack(spacing: 10) {
                            Button {
                                if let url = URL(string: "tel://911") { openURL(url) }
                            } label: {
                                Label("Emergency (911)", systemImage: "phone.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.coral))
                            }

                            Button {
                                if let url = URL(string: "tel://988") { openURL(url) }
                            } label: {
                                Label("Crisis Line (988)", systemImage: "heart.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.violet))
                            }
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .emeraldPulse, calmSubdued: true))
        .navigationTitle("Safety Companion")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showTrustedContactEditor) {
            TrustedContactSheet(store: store)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•").fontWeight(.bold).foregroundStyle(HBTheme.cyan)
            Text(text)
                .font(.footnote)
                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
        }
    }
}
