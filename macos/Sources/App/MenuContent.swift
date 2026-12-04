import Foundation

struct SecureInputNotice: Equatable {
    let title: String
    let hint: String

    static func forSecureInput(_ enabled: Bool) -> SecureInputNotice? {
        guard enabled else {
            return nil
        }
        return SecureInputNotice(
            title: "Secure Input is on",
            hint: "Keys pass through. Turn it off in the app that enabled it."
        )
    }
}
