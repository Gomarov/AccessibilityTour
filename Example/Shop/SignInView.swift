import SwiftUI

struct SignInView: View {
    @State private var code = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Enter the code from the SMS")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)

                VStack(alignment: .leading, spacing: 6) {
                    // Fixed: a label that stays when you type. The audit does not notice when only a
                    // placeholder is there, and it does not measure the border of the field.
                    Text("One-time code")
                        .accessibilityHidden(true)
                    TextField("", text: $code)
                        .textContentType(.oneTimeCode)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .overlay {
                            RoundedRectangle(cornerRadius: 10).stroke(.secondary, lineWidth: 1)
                        }
                        .accessibilityLabel("One-time code")
                        .accessibilityIdentifier("signIn.code")
                }

                // Fixed: `.primary` keeps the contrast in light and dark mode.
                Text("The code works for 10 minutes.")
                    .foregroundStyle(.primary)

                NavigationLink {
                    CatalogView()
                } label: {
                    Text("Continue")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(.primary)
                .accessibilityIdentifier("signIn.continue")
            }
            .padding()
        }
        .navigationTitle("Sign in")
    }
}

struct BuggySignInView: View {
    @State private var code = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Enter the code from the SMS")
                .font(.title2.bold())

            // Bug: no label, neither on the screen nor for VoiceOver.
            TextField("", text: $code)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("signIn.code")

            // Bug: light gray text on a white background.
            Text("The code works for 10 minutes.")
                .foregroundStyle(Color(white: 0.8))
                .accessibilityIdentifier("signIn.hint")

            NavigationLink("Continue") {
                BuggyCatalogView()
            }
            .accessibilityIdentifier("signIn.continue")
            Spacer()
        }
        .padding()
        .navigationTitle("Sign in")
    }
}
