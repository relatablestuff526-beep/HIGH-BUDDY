import SwiftUI

public struct TrustedContactSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject public var store: PersistenceStore

    @State private var name: String
    @State private var phone: String
    @State private var relationship: String

    public init(store: PersistenceStore) {
        self.store = store
        self._name = State(initialValue: store.settings.trustedContact.name)
        self._phone = State(initialValue: store.settings.trustedContact.phoneNumber)
        self._relationship = State(initialValue: store.settings.trustedContact.relationship)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name (e.g., Alex)", text: $name)
                    TextField("Phone Number", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Relationship (e.g., Best Friend, Sibling)", text: $relationship)
                } header: {
                    Text("Trusted Person")
                } footer: {
                    Text("Stored privately on this device using Apple Keychain. Never uploaded or shared.")
                }

                Section {
                    Button("Save Trusted Contact") {
                        store.settings.trustedContact = TrustedContact(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            phoneNumber: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                            relationship: relationship.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        HapticsManager.shared.success()
                        dismiss()
                    }
                    .fontWeight(.semibold)

                    if store.settings.trustedContact.isConfigured {
                        Button("Remove Trusted Contact", role: .destructive) {
                            store.settings.trustedContact = TrustedContact()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Trusted Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
