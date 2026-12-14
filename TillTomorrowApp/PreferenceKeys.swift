import Foundation
import TillTomorrowCore

enum TillTomorrowPreferenceKeys {
    static let onboardingStep = "onboardingStep"
    static let showNextTransitionTime = "showNextTransitionTime"
    static let legacyShowRemainingTime = "showRemainingTime"

    static func testOnboardingStep(arguments: [String]) -> Int {
        guard let flag = arguments.firstIndex(of: "-\(onboardingStep)"),
              let value = arguments.dropFirst(flag + 1).first,
              let step = Int(value), (0...4).contains(step) else {
            return 0
        }
        return step
    }

    // Called only by the production entry point after the coexistence check.
    // Read the two explicit persistent domains, not global or argument defaults.
    static func importLegacy() {
        let defaults = UserDefaults.standard
        let current = defaults.persistentDomain(
            forName: TillTomorrowRuntime.productionBundleIdentifier
        ) ?? [:]
        let previous = defaults.persistentDomain(
            forName: SelectedApplication.legacyAppBundleIdentifier
        ) ?? [:]
        for (key, value) in additions(to: current, from: previous) {
            defaults.set(value, forKey: key)
        }
    }

    static func additions(
        to current: [String: Any], from previous: [String: Any]
    ) -> [String: Any] {
        var additions: [String: Any] = [:]
        if current[onboardingStep] == nil,
           let number = previous[onboardingStep] as? NSNumber,
           CFGetTypeID(number) == CFNumberGetTypeID(),
           !CFNumberIsFloatType(number),
           let step = Int(exactly: number), (0...4).contains(step) {
            additions[onboardingStep] = step
        }
        if current[showNextTransitionTime] == nil {
            // A choice made in the current domain always wins, including
            // under the former spelling. Import false just as faithfully as true.
            let value = current[legacyShowRemainingTime]
                ?? previous[showNextTransitionTime] ?? previous[legacyShowRemainingTime]
            if let value = value as? NSNumber,
               CFGetTypeID(value) == CFBooleanGetTypeID() {
                additions[showNextTransitionTime] = value.boolValue
            }
        }
        return additions
    }
}
