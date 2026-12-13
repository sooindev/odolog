import SwiftUI

struct LoginView: View {
    @Environment(AuthStore.self) private var auth

    @State private var email = ""
    @State private var password = ""
    @State private var submitting = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        !email.trimmed.isEmpty && !password.isEmpty && !submitting
    }

    var body: some View {
        NavigationStack {
            Form {
                if let notice = auth.notice {
                    Section {
                        Label(noticeText(notice), systemImage: "info.circle")
                            .font(.callout)
                    }
                }

                Section {
                    TextField("이메일", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    SecureField("비밀번호", text: $password)
                        .textContentType(.password)
                        .onSubmit(submit)
                } header: {
                    Text("기록해 둔 차량을 이어서 관리합니다.")
                } footer: {
                    FormError(message: errorMessage)
                }

                Section {
                    Button(action: submit) {
                        Text(submitting ? "로그인 중…" : "로그인")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSubmit)
                }

                Section {
                    NavigationLink("회원가입") { SignUpView() }
                    NavigationLink("비밀번호를 잊으셨나요?") { ForgotPasswordView() }
                }
            }
            .navigationTitle("로그인")
        }
    }

    private func noticeText(_ notice: AuthStore.Notice) -> String {
        switch notice {
        case .sessionEnded:
            return String(localized: "로그인이 끝났습니다. 다른 곳에서 비밀번호를 바꿨거나 오래 쓰지 않으면 이렇게 됩니다. 다시 로그인해 주세요.")
        case .passwordReset:
            return String(localized: "비밀번호를 바꿨습니다. 새 비밀번호로 로그인해 주세요.")
        case .withdrawn:
            return String(localized: "탈퇴했습니다. 그동안 이용해 주셔서 감사합니다.")
        }
    }

    private func submit() {
        guard canSubmit else { return }
        submitting = true
        errorMessage = nil

        Task {
            defer { submitting = false }
            do throws(APIError) {
                try await auth.login(email: email.trimmed, password: password)
            } catch {
                errorMessage = error.displayMessage
            }
        }
    }
}
