# Till Tomorrow Decisions

## Product

- Public product name: **Till Tomorrow** (prelaunch; legal clearance pending).
  The descriptor is “A workday shutdown app for Mac” and the promise is “Keep
  the thought. Close the workday.” See [Brand and launch](BRAND.md).
- Platform: macOS 15+ on Apple Silicon.
- Process architecture: one menu-bar application process; no helper/XPC
  service in the MVP.
- Distribution: direct download; Mac App Store deferred.
- Version 0.1.0 ships in English only; localization is deferred.
- Update mechanism: manual download and replacement. Automatic updates are
  deferred.

## Scheduling

- Monday–Friday, 09:00–17:00 is the onboarding suggestion.
- Supported day modes: Scheduled hours, Available all day, Blocked all day.
- Scheduled hours may end the same day or next day.
- Rules follow the Mac’s current wall clock and time zone.
- Contradictory overnight-to-blocked-day rules are rejected.

## Closing

- Gentle Close is the default and never force-terminates.
- Firm Close gives every launch a complete 30-second grace after normal quit.
- No action shortens that grace.
- Stop Force Quit pauses force for all selected apps for the current blocked
  interval without granting availability.
- Force is paused while the user session is inactive or countdown UI is not
  visible.
- Fifteen- and five-minute warnings begin enabled; the five-minute warning can
  be disabled.
- Version 0.1.0 notifications are always generic. Detailed notifications and
  Saved Thoughts system notifications are deferred.
- The one-time Gentle extension begins disabled.
- When used, it makes all selected work apps available for ten minutes.

## Data and privacy

- The macOS product and executable are `Till Tomorrow`; its bundle ID is
  `com.firaskafri.tilltomorrow`. The Xcode project, main target, module and
  scheme are `TillTomorrow`, and the Swift package is `TillTomorrowCore`.
- Automation variables use the `TILL_TOMORROW_` prefix. Test fixtures, result
  bundles and release evidence name the new targets. Old verification markers
  are not valid release evidence for this identity.
- Configuration and notes use versioned Codable files in Application Support.
- `UserDefaults` is reserved for presentation preferences.
- Notes are plain text and limited to 500 characters. Mark Done offers Restore
  until the review is dismissed or completion is explicitly confirmed.
- A permanent notes archive is deferred.
- No app-managed diagnostic log; minimal redacted unified logging only.

## Development install migration

Before updating from `com.firaskafri.homeward` (including builds already
displayed as *Till Tomorrow*), turn off Start at Login in the old app, then
quit it. Replace the old app bundle rather than keeping both copies running.
**Do not delete its Application Support folder.** The checkout and the real
GitHub repository may still have the working name; neither is the bundle ID.
On a normal launch the new app checks for the old bundle identity before it
imports preferences or opens its store. If the old app is already running,
the new one explains the conflict and does not start. If the old app opens
later, the **new** app quits; it does not terminate the old app for you.

The new build uses `~/Library/Application Support/TillTomorrow`. When that
destination does not exist, it imports the old `Homeward` folder's schedule,
selected apps, notes, and their previous-version files. It does not merge two
stores or erase the original. An existing destination wins. Keep the original
as a rollback copy until you have verified the import. Changes from then on
are independent; deleting new notes does not delete the old backup. If you
want to remove **all** old data after verification, remove that original
folder separately. An interrupted import may leave a private
`.TillTomorrow-import-…` staging folder in Application Support; the app never
uses it as live data. Storage test overrides never import real user files.

The app copies only two presentation preferences when they are missing from
the new defaults domain: the onboarding step and whether the menu bar shows
the next transition time. Existing choices in the new domain take precedence.

macOS owns notification permissions and login-item registrations per app
identity. They are **not** migrated. Check the new app's settings and grant
only the permissions you still want. Do not assume removing an app bundle
revokes its old system registration.

## Delivery

- The dedicated repository is `firaskafri/homeward`.
- GitHub Releases will be the versioned source after dogfood.
- The personal site will receive a checksum-verified release input without
  committing the DMG to source control.
- Development-signed local build is the unattended-run boundary while
  Developer ID credentials are unavailable.
