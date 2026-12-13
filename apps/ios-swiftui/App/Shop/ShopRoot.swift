import SwiftUI

/// A screen of the shop pushed above the login screen.
enum ShopRoute: Hashable {
    case signUp
    case forgotPassword
}

/// The shop: a flow of its own, starting at login.
///
/// Batch 0 has the login screen only. Sign-up, forgot password and the shop behind the login
/// arrive in batch 1; until then their buttons show a short message.
struct ShopRoot: View {
    @State private var path: [ShopRoute] = []
    @State private var notice: String?

    var body: some View {
        NavigationStack(path: $path) {
            LoginScreen(
                onLoggedIn: { notice = "Logged in. The shop behind the login arrives in batch 1." },
                onContinueAsGuest: { notice = "The shop behind the login arrives in batch 1." },
                onSignUp: { notice = "Sign-up arrives in batch 1." },
                onForgotPassword: { notice = "Forgot password arrives in batch 1." }
            )
        }
        .shopSnackbar(message: $notice)
    }
}
