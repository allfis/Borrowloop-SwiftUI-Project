import SwiftUI

// LoginView: Sign in ebong Create account ek-i screen-e (isRegister diye toggle hoy)
struct LoginView: View {
    @EnvironmentObject var auth: AuthViewModel   // Firebase login/signup-er ViewModel

    // User jo type kore, segulo @State-e thake
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isRegister = false        // false = Sign in, true = Create account

    // Rong gulo ekhane ekbar likhe rakha (Aurora violet)
    let violet = Color(hex: 0x7C3AED)
    let textColor = Color(hex: 0x4A4478)

    var body: some View {
        ZStack {
            // ---------- 1. Aurora background (shared AuroraBackground view) ----------
            AuroraBackground()

            ScrollView {
                VStack(spacing: 8) {

                    // ---------- 2. Logo ----------
                    AppLogo(size: 72)
                    .padding(.top, 60)

                    // ---------- 3. Title + subtitle ----------
                    Text("BorrowLoop")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(violet)
                        .padding(.top, 6)
                    Text(isRegister ? "Create your account" : "Borrow and lend items")
                        .font(.subheadline)
                        .foregroundColor(textColor)

                    // ---------- 4. White form card ----------
                    VStack(spacing: 12) {
                        if isRegister {
                            TextField("Name", text: $name)
                                .padding(14)
                                .background(Color.gray.opacity(0.12))
                                .cornerRadius(10)
                        }

                        TextField("Email", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(14)
                            .background(Color.gray.opacity(0.12))
                            .cornerRadius(10)

                        SecureField("Password", text: $password)
                            .padding(14)
                            .background(Color.gray.opacity(0.12))
                            .cornerRadius(10)

                        // Error thakle lal text-e dekhabe (AuthViewModel theke ashe)
                        if !auth.errorMessage.isEmpty {
                            Text(auth.errorMessage)
                                .font(.footnote)
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        // ---------- 5. Sign In / Create account button ----------
                        Button {
                            if isRegister {
                                auth.signUp(name: name, email: email, password: password)
                            } else {
                                auth.signIn(email: email, password: password)
                            }
                        } label: {
                            if auth.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Text(isRegister ? "Create Account" : "Sign In")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(violet)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                        .disabled(auth.isLoading)
                    }
                    .padding(18)
                    .background(Color.white)
                    .cornerRadius(16)
                    .environment(\.colorScheme, .light)   // card shobshomoy light thakbe
                    .padding(.top, 20)

                    // ---------- 6. Niche-er link ----------
                    Button {
                        isRegister.toggle()
                        auth.errorMessage = ""
                    } label: {
                        HStack(spacing: 4) {
                            Text(isRegister ? "Already have an account?" : "New here?")
                                .foregroundColor(textColor)
                            Text(isRegister ? "Sign in" : "Create account")
                                .fontWeight(.semibold)
                                .foregroundColor(violet)
                        }
                        .font(.subheadline)
                    }
                    .padding(.top, 12)
                }
                .padding(.horizontal, 22)
            }
        }
        // User abar type korle purono error muche jay
        .onChange(of: email) { _ in auth.errorMessage = "" }
        .onChange(of: password) { _ in auth.errorMessage = "" }
        .onChange(of: name) { _ in auth.errorMessage = "" }
    }
}
