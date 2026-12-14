# Till Tomorrow

**Keep the thought. Close the workday.**

A workday shutdown app for Mac. Choose your stopping time and the work apps
you want to put away. Till Tomorrow asks those apps to quit at cutoff and
again if you reopen them outside your work window. The rest of your Mac stays
yours. Have one more idea? Save a thought locally without starting another
work session, and review it when work is available again.

Gentle Close never force-quits; Firm Close is opt-in and can discard unsaved
work. This is a commitment aid, not a security boundary. It manages whole GUI
apps, not browser tabs, AI sessions, or detached jobs. No account, work-content
inspection, or remote analytics.

**Prelaunch:** [preview the landing page](site/index.html) or [join the founder’s
early-access discussion](https://www.linkedin.com/posts/alkafri_mckinsey-company-has-a-chart-showing-ai-share-7535982007076704256-cTpq/).
There is no public download or signup service. For positioning, launch
copy, and the founder pilot, see the [brand and launch kit](docs/BRAND.md).

## Status

The MVP implementation and automated local verification pipeline are present.
Developer ID signing, notarization, public distribution, full manual
accessibility/system validation, and dogfood gates remain pending.

See [`docs/STATUS.md`](docs/STATUS.md) for the current evidence boundary,
[`docs/DECISIONS.md`](docs/DECISIONS.md) for the implementation baseline, and
[`docs/TRACEABILITY.md`](docs/TRACEABILITY.md) for requirement coverage. The
original planning baseline is retained under its working name, *Homeward*, in
[`docs/PRD.md`](docs/PRD.md). For an existing development install, turn off
Start at Login in the old app and quit it **before** opening this build. See
[the identity and migration notes](docs/DECISIONS.md#development-install-migration).

Public releases must also complete the
[`docs/RELEASE-CHECKLIST.md`](docs/RELEASE-CHECKLIST.md) A-to-Z gate. The
checklist separates implemented shell-hosted journeys, exact Release lifecycle
checks, and real-platform manual evidence; those lanes are not substitutes for
one another.

## Requirements

- macOS 15 or later
- Apple Silicon
- Xcode 16.4 or later / Swift 6
- [XcodeGen 2.46.0](https://github.com/yonaskolb/XcodeGen/releases/tag/2.46.0)

## Build

```sh
xcodegen generate
xcodebuild \
  -project TillTomorrow.xcodeproj \
  -scheme TillTomorrow \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Verify

For the core library alone, run `swift test --package-path TillTomorrowCore`.
For the app, use the full verification entry point from the repository root:

```sh
./scripts/verify.sh
```

The verification entry point regenerates the Xcode project, checks mandatory
test documentation, runs pure-core tests, native app and UI tests, static
analysis, and an arm64 Release build.

To produce an unreleased, ad-hoc-signed development DMG and provenance
manifest after verification:

```sh
RUN_UI_TESTS=0 ./scripts/package-local-candidate.sh
```

That artifact is test evidence, not a distributable release. It remains
development-only.

Public distribution uses the separate fail-closed Developer ID workflow:

```sh
./scripts/package-public-release.sh --check \
  --identity "Developer ID Application: Firas Al Kafri (752LD44EEA)" \
  --team-id 752LD44EEA \
  --notary-profile "<keychain-profile>"
```

See [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md) for the exact tagged release
procedure and artifact set, and [`docs/STATUS.md`](docs/STATUS.md) for the
dated release-readiness snapshot.

Every public release requires a pre-package sign-off bound to its clean source
SHA and verified Release app-tree hash, followed by a post-package sign-off
bound to the final stapled DMG SHA-256 and accepted notarization submission
ID. Product or UX changes must update the coverage contract and rerun affected
evidence. Passing the gate supports the release decision; it is not a claim
that Till Tomorrow is 100% bug-free.

## Architecture

- `TillTomorrowCore/Sources/TillTomorrowCore`: Foundation-only schedule, configuration, persistence,
  note, and enforcement planning logic.
- `TillTomorrowApp`: SwiftUI/AppKit application, macOS adapters, and presentation.
- `TillTomorrowTestShell`: test-only host for production views and model behavior
  with typed deterministic platform substitutes.
- `TillTomorrowAppTests`: app-layer and fixture-backed lifecycle tests.
- `TillTomorrowUITests`: accessibility-driven first-launch tests.
- `TillTomorrowJourneyUITests`: A-to-Z product and UX journeys hosted by the test
  shell.
- `TillTomorrowReleaseE2ETests`: exact Release-app lifecycle checks against only
  the adjacent fixture.
- `TestFixtures/TillTomorrowFixture`: disposable lifecycle target used only by
  tests.

The app is unsandboxed because App Sandbox does not permit the required
cross-application lifecycle management. It uses public macOS APIs and does not
request Accessibility, Screen Recording, Automation, administrator, or
privileged-helper access.

## License

Copyright © 2026 Firas Kafri. All rights reserved. No license to copy, modify,
or distribute this source is granted pending legal review.
