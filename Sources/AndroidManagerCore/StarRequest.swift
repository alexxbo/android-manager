import Foundation

/// The one-time request for a GitHub star. The app never checks whether the user starred, rewards a star or gates a
/// feature on it (GitHub Acceptable Use Policies, section 4), so the only state is a success count and "answered".
public enum StarRequest {
    /// Asked on the third success, not the first, so a person who has just arrived does not skip it at once.
    public static let successesBeforeAsking = 3

    public static let repositoryURL = URL(string: "https://github.com/alexxbo/sdk-manager-for-android")!

    public static func shouldShow(successes: Int, answered: Bool) -> Bool {
        !answered && successes >= successesBeforeAsking
    }
}
