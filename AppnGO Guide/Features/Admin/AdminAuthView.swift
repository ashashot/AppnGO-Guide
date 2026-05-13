import SwiftUI

struct AdminAuthView: View {
    @Environment(AdminSession.self) private var adminSession
    @Environment(\.dismiss) private var dismiss
    @State private var pin = ""
    @State private var showError = false

    // TODO: перенести в Keychain
    private let correctPin = "1234"

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)

                Text("Admin Mode")
                    .font(.title2.bold())

                SecureField("PIN code", text: $pin)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)

                if showError {
                    Text("Incorrect PIN")
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Button("Sign In") {
                    if pin == correctPin {
                        adminSession.activate()
                        dismiss()
                    } else {
                        showError = true
                        pin = ""
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(pin.count < 4)
            }
            .padding(32)
            .navigationTitle("Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onChange(of: pin) { showError = false }
        }
    }
}
