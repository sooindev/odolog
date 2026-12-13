import SwiftUI

struct LoginView: View {
    @Environment(AuthStore.self) private var auth

    @State private var email = ""
    @State private var password = ""
    @State private var submitting = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty && !submitting
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("이메일", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    SecureField("비밀번호", text: $password)
                        .textContentType(.password)
                        .onSubmit(submit)
                } footer: {
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Button(action: submit) {
                        Text(submitting ? "로그인 중…" : "로그인")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSubmit)
                }
            }
            .navigationTitle("로그인")
        }
    }

    private func submit() {
        guard canSubmit else { return }
        submitting = true
        errorMessage = nil

        Task {
            defer { submitting = false }
            do throws(APIError) {
                try await auth.login(email: email.trimmingCharacters(in: .whitespaces), password: password)
            } catch {
                errorMessage = error.displayMessage
            }
        }
    }
}
