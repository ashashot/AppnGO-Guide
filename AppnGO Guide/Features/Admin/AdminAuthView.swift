import SwiftUI
import Supabase

struct AdminAuthView: View {
    @Environment(AdminSession.self) private var adminSession
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)

                Text("Admin Mode")
                    .font(.title2.bold())

                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                }
                .frame(maxWidth: 280)

                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Button {
                    Task { await signIn() }
                } label: {
                    if isLoading {
                        ProgressView()
                            .frame(width: 80)
                    } else {
                        Text("Sign In")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(email.isEmpty || password.isEmpty || isLoading)
            }
            .padding(32)
            .navigationTitle("Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onChange(of: email) { errorMessage = nil }
            .onChange(of: password) { errorMessage = nil }
            .task { await tryRestoreExistingSession() }
        }
    }

    private func tryRestoreExistingSession() async {
        guard (try? await supabase.auth.session) != nil else { return }
        let isAdminUser: Bool = (try? await supabase
            .rpc("is_admin")
            .execute()
            .value) ?? false
        if isAdminUser {
            adminSession.isAdmin = true
            dismiss()
        }
    }

    private func signIn() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await adminSession.login(email: email, password: password)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
