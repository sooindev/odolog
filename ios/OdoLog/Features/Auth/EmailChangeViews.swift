import SwiftUI

/// 새 주소로 받은 메일 링크로 열림. 로그인과 무관하게 버튼을 눌러야 바뀜(메일 검사기가 미리 열어도 그대로)
struct EmailChangeConfirmView: View {
    let token: String

    @Environment(AuthStore.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var working = false
    @State private var done = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            OdoForm {
                Section {
                    if done {
                        Label("이메일 주소를\u{00A0}바꿨습니다.\n다음부터는 새 주소로\u{00A0}로그인합니다.", systemImage: "checkmark.circle")
                    } else {
                        Text("버튼을 누르면 계정의 이메일 주소가 이 링크를 받은 주소로\u{00A0}바뀝니다.")
                    }
                } footer: {
                    FormError(message: errorMessage)
                }

                if !done {
                    Section {
                        Button("주소 바꾸기", action: confirm)
                            .disabled(working)
                    }
                }
            }
            .navigationTitle("이메일 주소 변경")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }

    private func confirm() {
        working = true
        errorMessage = nil
        Task {
            defer { working = false }
            do throws(APIError) {
                try await AuthAPI.confirmEmailChange(.init(token: token))
                done = true
                // 로그인해 있으면 새 주소로. 다른 계정이면 그 계정 그대로 읽힘. 실패해도 바뀐 사실은 그대로
                if auth.user != nil, let me = try? await AuthAPI.fetchMe() {
                    auth.update(me)
                }
            } catch {
                errorMessage = error.displayMessage
            }
        }
    }
}
