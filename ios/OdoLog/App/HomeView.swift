import SwiftUI

/// 임시 홈. 차량 목록·요약이 들어올 자리
struct HomeView: View {
    @Environment(AuthStore.self) private var auth

    let user: UserResponse

    var body: some View {
        NavigationStack {
            List {
                Section("내 정보") {
                    LabeledContent("닉네임", value: user.nickname)
                    LabeledContent("이메일", value: user.email)
                }

                Section {
                    Button("로그아웃", role: .destructive) {
                        Task { await auth.logout() }
                    }
                }
            }
            .navigationTitle("오도로그")
        }
    }
}
