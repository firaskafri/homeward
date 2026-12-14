# Homeward Product Requirements Document

> Historical planning baseline under the unreleased working name **Homeward**.
> For the current **Till Tomorrow** identity, user-facing copy, and release
> constraints, see [Brand and launch](BRAND.md), [Copy](COPY.md), and
> [Decisions](DECISIONS.md). The original requirements follow unchanged.

Status: Build authorized after Phase 0 feasibility gates pass  
Owner: Firas Kafri  
Version: 0.2  
Last updated: 2026-09-01  
Canonical for: Homeward product scope, experience, requirements, constraints, and
MVP acceptance criteria  
Working name: Homeward; naming and trademark availability are unvalidated

This document authorizes the Phase 0 feasibility spike. If every Phase 0 stop
condition passes, it also authorizes implementation of the MVP defined here.
Any failed gate stops only the dependent branch of work and must be recorded
before implementation continues.

## 1. Executive summary

Homeward is a native macOS menu-bar application that closes user-selected work
applications when a scheduled work window ends and closes them again if they
are reopened before the next work window.

Its promise is:

> When work hours end, selected work apps close and remain closed. The rest of
> the Mac stays available.

The initial problem comes from AI-assisted development. Reviewing one result or
submitting one more prompt is easy enough that work can continue indefinitely,
including from the living room after taking the laptop home. Physically leaving
the laptop at the office creates an effective boundary, but also removes access
to the same device for personal use.

Homeward reproduces the useful part of that physical boundary without trying to
secure the computer against its owner. It is a calm commitment aid, not a
parental-control, security, employee-monitoring, or anti-tamper product.

## 2. Problem statement

### 2.1 User problem

Agentic development has reduced the natural stopping points that previously
ended a workday:

- An AI task can continue while the user does something else.
- Reviewing an answer feels smaller than starting a new work session.
- Each answer creates an easy next prompt.
- Work applications remain one click away on the same personal laptop.
- Time reminders ask the user to decide again at the moment when continuing is
  most tempting.

Leaving the laptop at the office solves the access problem, but prevents the
user from bringing home a device that is also useful for personal browsing,
entertainment, communication, and ordinary household use.

### 2.2 Product opportunity

The useful intervention is not more productivity tracking or a stronger
reminder. It is a preselected, app-level transition:

1. The user decides the work schedule in advance.
2. Homeward warns that the work window is ending.
3. Selected applications close at the cutoff.
4. They remain unavailable while personal applications continue working.

### 2.3 Product hypothesis

If selected work applications close automatically and are immediately closed
when reopened after hours, the user can bring the Mac home without routinely
continuing work.

### 2.4 Confirmed input and assumptions

Confirmed input:

- A 3:00 PM physical laptop cutoff has been more effective than an unrestricted
  laptop at home.
- The desired product should feel smooth and Apple-like.
- The user is not an adversary. Deliberately disabling or modifying the product
  is outside the problem being solved.
- The MVP should operate at the application level rather than depend on Cursor
  or another AI tool.
- The user should choose between a graceful and a forceful cutoff.

Assumptions to validate:

- Selecting a small set of work applications captures enough of the user's
  after-hours work surface.
- Immediate launch-and-close behavior provides sufficient friction even though
  macOS does not offer a true pre-launch gate.
- A dedicated work browser is acceptable when one browser currently mixes work
  and personal use.
- A short wind-down period reduces unsafe force-quits and unfinished work.

## 3. Goals

### 3.1 Product goals

- Let the user bring the Mac home while leaving chosen work applications
  unavailable.
- Make clocking out feel like completing the workday, not being punished.
- Deliver a state-of-the-art native macOS experience whose simplicity is
  evident from first launch.
- Require only a short one-time setup.
- Run quietly without becoming another productivity dashboard.
- Support both a save-safe graceful cutoff and a firmer enforced cutoff.
- Remain correct across sleep, wake, restart, login, and schedule changes.
- Keep all schedules, selections, and notes local by default.

### 3.2 MVP goals

- Schedule one work window per selected day.
- Select ordinary GUI applications by bundle identifier.
- Warn before cutoff.
- Close selected running applications at cutoff.
- Close selected applications again when launched during blocked hours.
- Provide Gentle Close and Firm Close behavior.
- Support today-only schedule exceptions.
- Start automatically with the user's approval.
- Offer a minimal local note for thoughts that should wait until tomorrow.

### 3.3 Non-goals

The MVP will not:

- Prevent a determined owner or administrator from bypassing it.
- Integrate with Cursor, Claude Code, Codex, or other AI session APIs.
- Inspect, summarize, pause, or resume AI conversations.
- Block individual websites inside an otherwise allowed browser.
- Restrict access to folders or files.
- Kill detached command-line processes or full process trees.
- Control arbitrary applications' notification settings.
- Track productivity, score behavior, maintain streaks, or shame the user.
- Monitor employees or report activity to another person.
- Require an account, cloud service, mobile companion, MDM, kernel extension,
  or privileged administrator helper.

## 4. Primary user and job

### 4.1 Initial user

The initial dogfood user is an AI-assisted developer and company operator who
uses the same Mac for work and personal life and wants a dependable 3:00 PM
boundary.

### 4.2 Job to be done

> When my planned workday ends, help me stop reopening the small set of apps
> that pull me back into work, while leaving the rest of my laptop useful at
> home.

### 4.3 Primary outcome

The user can take the laptop home and use personal applications without
entering another unplanned work loop.

## 5. Product principles

### 5.1 Closure, not punishment

Language and motion should communicate that work is complete for today. Avoid
red warning screens, failure language, guilt, and celebratory gamification.

### 5.2 One normal Mac account

Homeward should work inside the user's existing macOS account. Separate user
accounts, encrypted work containers, security keys, and administrative
lockdowns are outside scope.

### 5.3 App-level simplicity

The MVP manages selected applications only. It does not attempt to infer
whether a browser tab, terminal command, file, or conversation is personal or
work-related.

### 5.4 Safe before forceful

Even Firm Close first requests a normal application quit. Force termination is
an explicit escalation after a visible grace period.

### 5.5 User agency without interruption-first escape hatches

The user can change or disable Homeward intentionally. Gentle mode may offer a
small extension in the cutoff experience. Firm mode keeps extension controls
out of the interruption screen and requires a deliberate today-only change.

### 5.6 Quiet by default

Homeward should be invisible during most of the day. It should not nudge the
user to begin work in the morning or display a persistent countdown unless the
user enables one.

### 5.7 Local and private

Core operation requires no account or network connection. Homeward does not
read work content, inspect screens, or upload behavioral data.

### 5.8 Native simplicity is a product requirement

Homeward should feel at home on the current version of macOS rather than like a
web dashboard placed in a desktop window. Simplicity is not a visual style
applied after implementation; it governs product scope, information
architecture, interaction design, copy, and defaults.

- The required setup asks only for schedule, applications, and cutoff mode.
- Every surface has one clear primary action.
- Advanced or uncommon choices use progressive disclosure.
- The current state and next transition are understandable at a glance.
- Native controls, system typography, SF Symbols, semantic colors, materials,
  spacing, and motion are preferred unless a custom treatment is measurably
  clearer.
- The menu-bar surface remains compact. Full settings appear only when needed.
- Features that do not support clocking out are removed rather than hidden in
  additional navigation.
- Interaction design follows the current macOS Human Interface Guidelines and
  is reviewed again when the deployment target changes.

## 6. Terminology

- **Work window:** A configured period during which selected applications are
  available.
- **Blocked window:** The period after cutoff and before the next work window.
- **Selected app:** A GUI application chosen by bundle identifier.
- **Wind-down:** The warning period before cutoff.
- **Gentle Close:** Normal quit only, with optional short extension behavior.
- **Firm Close:** Normal quit followed by force termination after a grace
  period.
- **Today-only change:** A temporary exception that does not modify the weekly
  schedule.
- **Tomorrow note:** A short local note captured without opening a work app.

## 7. End-to-end experience

### 7.1 First launch

The first screen states the product promise:

> Bring your Mac home. Leave work at work.

Supporting copy:

> Homeward closes the work apps you choose when your workday ends and keeps
> them closed until your next work window.

The onboarding flow has five short steps.

#### Step 1: Choose the schedule

The user:

- Starts from a Monday-through-Friday, 9:00 AM–5:00 PM suggestion and confirms
  or changes it before activation.
- Selects working days.
- Sets the beginning and cutoff time for each selected day.
- Can copy one day's hours to the remaining selected days.
- Can leave weekends or other days blocked all day.

Each day is Scheduled hours, Available all day, or Blocked all day. Scheduled
hours can end on the same day or the next day. The schedule follows the Mac's
current calendar and time zone, resolves daylight-saving boundaries
deterministically, and rejects contradictory cross-day rules rather than
guessing.

#### Step 2: Choose work applications

Homeward displays a searchable grid of installed applications with icon, name,
and developer where available.

The user can:

- Select one or more applications.
- Search by name.
- Add an application by dragging its `.app` bundle into the picker.
- Review the selected list before continuing.

Homeward excludes itself and system-critical applications such as Finder and
System Settings.

Browser explanation:

> Homeward manages whole applications. Selecting Chrome closes every Chrome
> profile and window. For separate personal browsing, use a dedicated work
> browser.

#### Step 3: Choose cutoff behavior

The user selects one mode.

**Gentle Close**

> Homeward warns you, asks selected apps to quit normally, and keeps them
> closed afterward. It never force-quits them.

Optional setting:

- Allow one 10-minute extension from the wind-down or blocked-launch panel.
  The extension makes all selected work apps available.

The extension is off by default.

**Firm Close**

> Homeward asks selected apps to quit normally. After 30 seconds, it
> force-quits anything still running and keeps selected apps closed.

Warning:

> Force-quitting can discard unsaved work or interrupt active processes.

#### Step 4: Enable operation

Homeward requests only what it needs:

- Notification permission for wind-down and status notices.
- Login-item approval so scheduling resumes after login.

If either permission is declined, Homeward explains the exact degraded behavior
without blocking setup.

#### Step 5: Ready and optional preview

The user can activate Homeward immediately or choose a harmless selected app
or temporary test app and run a short preview:

1. A sample warning appears.
2. The target receives a normal quit request.
3. Relaunching it during the preview closes it again.
4. The preview ends automatically.

The preview never force-quits unless the user explicitly tests Firm Close.
Skipping the preview does not reduce normal enforcement after activation.

### 7.2 Menu-bar experience

Homeward runs as a menu-bar application without a persistent Dock icon.

During a work window, its menu shows:

> Work available  
> Until 3:00 PM

Primary actions:

- End work early
- Change today only
- Open Homeward

Secondary status:

- Selected-app count
- Current cutoff mode
- Login-item or notification permission warning, if degraded

An optional setting displays remaining time directly in the menu bar. It is off
by default.

### 7.3 Wind-down

Default warnings occur 15 minutes and 5 minutes before cutoff. The user may
disable the second warning.

Fifteen-minute notification:

> **Workday ends in 15 minutes**  
> Finish your current thought and prepare to stop.

Actions:

- Start closing now
- Extend today
- Dismiss

Five-minute notification:

> **5 minutes remaining**  
> Cursor, Terminal, Slack, and 1 other app will close at 3:00 PM.

Long selected-app lists are summarized rather than expanded in the
notification.

### 7.4 Early clock-out

Selecting **Start closing now** or **End work early** begins the configured
cutoff flow immediately and makes the remaining period blocked for that day.

The user can reverse an accidental early clock-out through **Change today
only**.

### 7.5 Gentle Close at cutoff

At cutoff:

1. Homeward records that the blocked window has begun.
2. It obtains the currently running selected GUI applications.
3. It sends each application a normal quit request.
4. It observes termination status.
5. It begins closing future launches of selected apps.

Applications remain responsible for their own save dialogs and quit behavior.

If an application remains open:

> **Cursor needs your attention before it can close.**

Actions:

- Bring Cursor forward
- Leave it open

Gentle mode never escalates to force termination. If the user chooses to leave
an app open, Homeward continues to mark the day as blocked and will close that
app normally again if it later relaunches.

Completion notification:

> **Work is closed for today**  
> Selected apps are unavailable until tomorrow at 8:00 AM.

### 7.6 Firm Close at cutoff

At cutoff:

1. Homeward begins the blocked window.
2. It sends every running selected app a normal quit request.
3. It waits 30 seconds.
4. It requests force termination for selected apps still running.
5. It closes future launches of selected apps during the blocked window.

A compact panel lists any applications awaiting force termination:

> **Closing work apps**  
> Cursor will be force-quit in 18 seconds.

Actions:

- Stop force quit
- Change today only

No action shortens the 30-second grace period. Stop force quit pauses force
escalation for all selected apps for the current blocked interval, including
later launches, without making those apps available. Firm mode never force
terminates while the user session is locked/inactive or while the full
countdown cannot remain visible and accessible.

The panel does not offer a one-click extension.

Completion notification:

> **Work is closed for today**  
> Selected apps are unavailable until tomorrow at 8:00 AM.

### 7.7 Opening a selected app after cutoff

macOS does not provide Homeward with a general pre-launch gate. The selected
application starts briefly, Homeward observes it, then requests termination.
The Dock icon may bounce or a window may appear momentarily.

After closing the app, Homeward shows:

> **Cursor is off for today**  
> It will be available tomorrow at 8:00 AM.

Primary action:

- Save a thought for tomorrow

Secondary actions:

- Close
- Make all work apps available for 10 minutes, when enabled in Gentle mode

Firm mode does not show the extension action. The user can still make a
deliberate exception through the Homeward menu.

To avoid nagging, the first blocked launch in a short period shows the panel.
Repeated attempts show a quiet notification unless the first panel was
dismissed without being read.

### 7.8 Tomorrow note

Selecting **Save a thought for tomorrow** presents a single empty text field:

> What do you want to remember?

Requirements:

- Plain text only.
- Stored locally.
- No work files, task lists, or previous work context are displayed.
- No AI response or suggested next step appears.
- The user can save or cancel with the keyboard.
- Multiple captures may append separate timestamped notes.

The feature is intentionally one-way during the blocked window. Existing notes
are not browsable there.

### 7.9 Next work window

At the next scheduled start:

- Selected applications become available silently.
- Homeward does not open any application.
- Homeward does not send a start-work notification by default.

If tomorrow notes exist, Homeward presents them when the first selected app is
launched. Because macOS cannot reliably pause an arbitrary app before launch,
the note appears alongside or immediately after that application opens, not
before the process starts.

Note panel:

> **From last night**

Actions for each note:

- Mark done
- Keep
- Delete

### 7.10 Today-only changes

The menu-bar action **Change today only** offers:

- End work now
- Extend by 10 minutes
- Extend by 15 minutes
- Extend by 30 minutes
- Choose another cutoff
- Unblock until tomorrow
- Take today off
- Return to weekly schedule

A today-only change is visibly labeled and expires at the next schedule
boundary.

Permanent changes require opening the weekly schedule settings.

### 7.11 Sleep, wake, restart, and login

When the Mac wakes, Homeward immediately recalculates the current schedule.

If the cutoff passed while the Mac was asleep:

- The blocked window begins on wake.
- Currently running selected applications receive the configured cutoff
  behavior.

After restart or login:

- The approved login item starts.
- Homeward recalculates the current state.
- If the current time is blocked, running or subsequently launched selected
  apps are closed.

Homeward must not depend on having received the original cutoff timer event.
Current schedule evaluation is the source of truth.

## 8. State model

Homeward has five user-visible states.

### 8.1 Work available

- Current time is inside a work window.
- Selected applications run normally.

### 8.2 Winding down

- Current time is inside the configured warning period.
- Selected applications remain available.
- The user may end early or create a today-only extension.

### 8.3 Closing

- The cutoff flow is in progress.
- Gentle mode waits for normal quit outcomes.
- Firm mode counts down before force termination.

### 8.4 Homeward

- Current time is blocked.
- Selected application launches are observed and closed.
- Tomorrow-note capture is available.

### 8.5 Temporarily extended

- A today-only exception temporarily permits selected apps.
- The menu bar displays the revised cutoff.
- The normal closing flow runs at the extension's end.

State must be derived from the weekly schedule plus any unexpired today-only
change, not from a fragile one-off flag.

## 9. Functional requirements

### 9.1 Scheduling

- **SCH-001:** The user can configure one work window per day.
- **SCH-002:** Each day is Scheduled hours, Available all day, or Blocked all
  day.
- **SCH-002A:** Scheduled hours can end on the same day or the next day.
- **SCH-003:** The user can copy one day's schedule to other days.
- **SCH-004:** The schedule follows the Mac's current time zone.
- **SCH-005:** Today-only changes expire automatically.
- **SCH-006:** State is recalculated on launch, login, wake, significant clock
  change, and settings change.
- **SCH-007:** Missed timer events cannot leave selected apps available during a
  blocked window.

### 9.2 Application selection

- **APP-001:** Homeward lists ordinary installed GUI applications.
- **APP-002:** The user can search applications by name.
- **APP-003:** The user can add an app by choosing or dragging an `.app`
  bundle.
- **APP-004:** Selections are stored by bundle identifier with a path fallback
  for apps lacking a stable identifier.
- **APP-004A:** A bundle-identifier selection manages every matching running
  copy. Path-fallback selections require proven process identity before force
  termination.
- **APP-005:** Homeward and protected system applications cannot be selected.
- **APP-006:** Removed or moved applications are shown as unavailable without
  breaking the remaining selection.
- **APP-007:** Duplicate app selections are prevented.

### 9.3 Wind-down

- **WND-001:** Homeward supports a default 15-minute warning.
- **WND-002:** Homeward supports an optional 5-minute warning.
- **WND-003:** The warning identifies affected apps without overwhelming the
  notification.
- **WND-004:** The user can end early or create a today-only extension.
- **WND-005:** Notification denial does not prevent the cutoff itself.

### 9.4 Gentle Close

- **GNT-001:** Gentle Close sends only a normal quit request.
- **GNT-002:** Gentle Close never invokes force termination.
- **GNT-003:** Homeward identifies selected apps that remain running.
- **GNT-004:** The user can bring an unclosed app forward to resolve its own
  save or quit UI.
- **GNT-005:** Relaunched selected apps continue receiving normal quit requests
  during the blocked window.

### 9.5 Firm Close

- **FRM-001:** Firm Close sends a normal quit request first.
- **FRM-002:** The default grace period is 30 seconds.
- **FRM-003:** A visible countdown identifies apps awaiting force termination.
- **FRM-004:** Remaining selected apps receive a force-termination request when
  the grace period expires.
- **FRM-005:** Relaunched selected apps are closed during the blocked window.
- **FRM-006:** The interface explains the unsaved-work risk before Firm Close
  can be enabled.
- **FRM-007:** No user action shortens the 30-second grace period.
- **FRM-008:** The user can stop force escalation for the current blocked
  interval without granting application availability.
- **FRM-009:** Force termination is paused while the user session is
  locked/inactive or the countdown UI is unavailable.

### 9.6 Blocked launch

- **BLK-001:** Homeward observes selected-app launches during a blocked window.
- **BLK-002:** It requests termination as soon as practical.
- **BLK-003:** The first recent blocked launch displays a calm explanatory
  panel.
- **BLK-004:** Repeated launches use quiet notifications to avoid harassment.
- **BLK-005:** Gentle mode may expose an enabled one-time extension.
- **BLK-006:** Firm mode does not expose an extension in the blocked-launch
  panel.

### 9.7 Tomorrow notes

- **NTE-001:** The blocked-launch panel can open a plain-text capture field.
- **NTE-002:** Notes remain local.
- **NTE-003:** Existing notes are hidden during the blocked window.
- **NTE-004:** Notes appear alongside the first selected-app launch in the next
  work window.
- **NTE-005:** The user can keep, complete, or delete each note.

### 9.8 Reliability

- **REL-001:** Homeward can launch at login through the supported macOS login
  item mechanism.
- **REL-002:** The app reports when login-item approval is missing.
- **REL-003:** Schedule enforcement resumes after wake.
- **REL-004:** Schedule enforcement resumes after restart and login.
- **REL-005:** The single-process MVP does not claim crash supervision. If
  Homeward exits unexpectedly, enforcement resumes only after manual relaunch
  or the next login when Start at Login remains enabled.
- **REL-006:** Nonselected applications are never intentionally terminated.

## 10. Platform feasibility and constraints

### 10.1 Supported public macOS capabilities

The MVP can use supported macOS APIs for:

- A native SwiftUI menu-bar interface.
- Local schedule calculation and timers.
- User notifications.
- Discovering running GUI applications.
- Receiving application launch and termination notifications.
- Requesting normal or forced termination through `NSRunningApplication`.
- Receiving wake and session-activation notifications through `NSWorkspace`.
- Registering a login item or launch agent through `SMAppService`, subject to
  user approval.
- Storing settings and notes locally.

### 10.2 No true launch denial

Public AppKit APIs notify Homeward that an application is launching or has
launched. They do not provide a universal supported mechanism for denying the
launch before process creation.

The product must therefore describe its behavior honestly:

> Homeward closes selected apps immediately when they open during blocked
> hours.

It must not claim that those processes never start.

### 10.3 Quit behavior is app-controlled

`terminate()` is a request. The target application may:

- Quit immediately.
- Display its own save confirmation.
- Delay termination.
- Reject or ignore the request.

Gentle Close cannot guarantee that every application closes. Firm Close can
escalate, but force termination may lose unsaved state and still represents a
best-effort request rather than a security boundary.

### 10.4 GUI-app boundary

`NSWorkspace` application tracking covers GUI applications in the current user
session. It does not make Homeward a universal process supervisor.

Examples outside the MVP guarantee:

- A server detached from Terminal may continue after Terminal closes.
- A shell process launched independently of a selected GUI app may continue.
- An application's background helper may have a separate bundle identity.
- Closing a browser closes the whole browser, not one profile or site.

### 10.5 Distribution constraint

The Mac App Store requires App Sandbox, which generally prevents an app from
terminating arbitrary unrelated applications. The credible MVP distribution
path is therefore:

- Developer ID signing.
- Hardened Runtime.
- Apple notarization.
- Direct download outside the Mac App Store.
- App Sandbox disabled for the component responsible for app lifecycle
  management.

The MVP does not require root access, MDM, a system extension, or a privileged
daemon for ordinary applications owned by the current user.

Mac App Store distribution is deferred unless a supported sandbox-compatible
architecture is proven separately.

### 10.6 Suggested platform baseline

Target macOS 15 or later on Apple Silicon. Phase 0 must still validate every
required API against the deployment target and test hardware before feature
implementation proceeds.

## 11. Nonfunctional requirements

### 11.1 Performance

- Menu-bar interactions should feel immediate.
- Schedule evaluation should not require polling more frequently than needed.
- A blocked GUI-app launch should receive its termination request within two
  seconds under normal system load.
- Idle CPU use should be negligible.
- Idle memory use should remain appropriate for a small menu-bar utility.

### 11.2 Reliability

- The current schedule must be derivable after every launch rather than
  relying on historical timer delivery.
- Settings changes must be persisted atomically.
- Corrupt or unavailable app metadata must not prevent other selected apps from
  being managed.
- The app must never force-terminate in Gentle mode.

### 11.3 Privacy

- No account is required.
- No cloud sync is required.
- No screen recording, Accessibility permission, file-content access, or
  browser-history access is required for the MVP.
- No work content is read.
- No selected-app usage is transmitted.
- Core cutoff behavior works offline.

### 11.4 Accessibility

- Full keyboard navigation.
- VoiceOver labels for every control and application tile.
- State is never communicated by color alone.
- Supports increased contrast, reduced motion, and Dynamic Type where macOS
  permits.
- Notifications and panels use concise, literal language.

### 11.5 Tone

Use:

- Work is closed for today.
- Available tomorrow at 8:00 AM.
- Finish your current thought.
- Change today only.

Avoid:

- Access denied.
- You failed.
- You broke your streak.
- Distraction detected.
- Productivity score.

### 11.6 UX and visual quality bar

- A first-time user can activate a working schedule in two minutes without
  documentation.
- Onboarding contains no account creation, tutorial carousel, or optional
  configuration before activation.
- Changing today's cutoff is reachable directly from the menu bar and takes no
  more than two deliberate actions.
- The active state, next cutoff, and affected-app count fit in the primary
  menu-bar view without scrolling.
- Local interactions respond immediately and do not show artificial progress
  indicators.
- Panels preserve context and avoid unnecessary full-window navigation.
- Destructive or data-loss-prone actions use explicit language and confirmation;
  routine actions do not.
- Light mode, dark mode, increased contrast, reduced motion, keyboard
  navigation, and relevant text-size settings receive intentional visual QA.
- Motion communicates a state transition and never delays the user's action.
- Empty states and permission failures explain the single next action instead
  of presenting troubleshooting text by default.
- Visual review is part of every feature's definition of done, not a separate
  cleanup phase.

## 12. Local data

Homeward stores only what it needs:

- Weekly work windows.
- Today-only changes and their expiry.
- Selected app bundle identifiers and display metadata.
- Cutoff mode and warning preferences.
- Login-item and notification authorization state.
- Tomorrow notes and timestamps.
- No app-managed diagnostic log by default.

Configuration and notes use versioned Codable files under the user's
Application Support directory with owner-only permissions and atomic
replacement. `UserDefaults` is limited to presentation preferences. Tomorrow
notes contain at most 500 characters. Keep carries a note into a later work
window; Done and Delete remove it without maintaining an archive.

Homeward does not store:

- Screen contents.
- Application document contents.
- Browser history.
- Terminal commands.
- AI conversations.
- Employee or team activity.

The precise persistence mechanism is an implementation choice. The logical
model must remain independent of SwiftUI view state.

## 13. Measurement and validation

### 13.1 Product outcome

The primary outcome is behavioral:

> The user brings the Mac home, uses it personally, and does not continue work
> through selected applications after cutoff.

### 13.2 Dogfood questions

After at least two normal workweeks:

- Did Homeward allow the laptop to come home more often?
- How many after-hours work sessions still occurred?
- Which unselected apps reopened the work loop?
- Did Gentle Close create repeated extensions?
- Did Firm Close cause any lost work or unsafe interruption?
- Was a dedicated work browser practical?
- Were tomorrow notes useful or another invitation to work?
- Did blocked-launch panels feel calm or annoying?

### 13.3 Telemetry position

The MVP has no remote analytics.

The MVP creates no app-managed diagnostic log. Minimal redacted events may be
written to macOS unified logging for:

- Schedule transition occurred.
- Selected app received a quit request.
- Quit request succeeded or remained unresolved.
- Helper started after wake or login.

Diagnostics must not include document names, window titles, commands, URLs, or
note contents. Any future remote telemetry requires a separate product and
privacy decision.

## 14. MVP scope

### 14.1 Included

- Native menu-bar application.
- Weekly work schedule.
- Installed-app picker.
- Bundle-identifier-based selections.
- Fifteen- and five-minute wind-down notifications.
- Gentle Close.
- Firm Close with a 30-second grace period.
- Relaunch observation and immediate re-closing.
- Today-only changes.
- Launch-at-login support.
- Sleep, wake, restart, and login reconciliation.
- Local tomorrow notes.
- Native settings and onboarding.
- Developer ID signing and notarized direct distribution.

### 14.2 Explicitly deferred

- Cursor or other AI-agent integration.
- Agent completion, parking, summarization, or result retrieval.
- Website-level blocking or browser extensions.
- Browser-profile-specific blocking.
- Folder and file restrictions.
- Focus-mode automation.
- Arbitrary notification suppression.
- Detached-process and process-tree termination.
- Location-aware schedules.
- Calendar-aware exceptions.
- Cross-device sync.
- Team administration.
- Accountability contacts.
- Passwords, anti-tamper controls, and administrator enforcement.
- App Store distribution.
- Productivity dashboards, streaks, and behavioral scoring.

## 15. MVP acceptance criteria

The MVP is ready for personal dogfood when:

1. A user can complete onboarding without technical knowledge.
2. A user can configure a Sunday-through-Thursday schedule and different hours
   on another day.
3. A user can select, remove, and search installed GUI applications.
4. Selected running applications receive a normal quit request at cutoff.
5. Gentle mode never invokes force termination.
6. Firm mode requests normal quit, waits 30 seconds, and then requests force
   termination for selected apps still running.
7. Launching a selected app during a blocked window causes it to close promptly
   and displays the correct next-availability time.
8. Nonselected applications remain unaffected.
9. A missed cutoff during sleep is applied on wake.
10. A blocked state is restored correctly after restart and login.
11. Today-only extensions expire without changing the weekly schedule.
12. Tomorrow notes remain local and appear in the next work window.
13. Denying notifications does not disable schedule enforcement.
14. Disabling login-item approval produces a clear degraded-state warning.
15. VoiceOver and keyboard navigation cover onboarding, settings, menu-bar
    controls, cutoff panels, and notes.
16. The direct-distribution build is Developer ID signed and notarized.
17. Seven consecutive dogfood days complete without a crash or an incorrect
    termination of a nonselected app.
18. A first-time user can activate a schedule in two minutes without assistance.
19. A user can identify the current state and next transition from the
    menu-bar view without opening Settings.
20. The complete flow passes visual and interaction review in light mode, dark
    mode, increased contrast, reduced motion, keyboard navigation, and
    VoiceOver.

## 16. Risks and mitigations

### 16.1 Unsaved work loss

Risk:

- Firm Close can interrupt unsaved work or an application operation.

Mitigation:

- Always request normal quit first.
- Use a visible 30-second grace period.
- Explain the risk before enabling Firm Close.
- Make Gentle Close the default.

### 16.2 Applications refuse normal quit

Risk:

- Gentle mode may leave a selected application open.

Mitigation:

- Identify the unresolved application.
- Bring it forward so the user can resolve its own dialog.
- Do not silently escalate Gentle mode.

### 16.3 Launch flash

Risk:

- The app may bounce in the Dock or show briefly before Homeward closes it.

Mitigation:

- Set accurate expectations.
- Keep the explanatory panel calm and immediate.
- Do not claim pre-launch prevention.

### 16.4 Mixed-use browser

Risk:

- Blocking the browser also removes personal browsing.

Mitigation:

- Explain whole-app behavior during selection.
- Recommend a dedicated work browser for the MVP.
- Defer site-level filtering until demand is proven.

### 16.5 Background work continues

Risk:

- Detached processes or helpers may survive after their GUI app closes.

Mitigation:

- Define the MVP as access interruption, not process supervision.
- Do not imply that every computation has stopped.
- Consider explicit adapters only after dogfood shows a real need.

### 16.6 Login item disabled

Risk:

- Homeward cannot enforce the schedule when it is not running.

Mitigation:

- Display persistent degraded-state status.
- Provide a direct path to the macOS Login Items setting.
- Reconcile schedule immediately whenever Homeward starts.

### 16.7 Direct distribution trust

Risk:

- A non-App-Store download requires user trust and update infrastructure.

Mitigation:

- Developer ID sign and notarize every build.
- Explain why direct distribution is required.
- Keep requested permissions minimal.
- Defer automatic updates until their security model is designed.

### 16.8 Scope creep into AI orchestration

Risk:

- The motivating AI use case can pull the MVP into tool-specific integrations.

Mitigation:

- Keep the acceptance criteria entirely application-level.
- Treat AI adapters as a separate future hypothesis.
- Add integration only if app closing fails to solve the dogfood problem.

## 17. Settled product decisions

- The MVP is a general scheduled app closer, not a Cursor integration.
- The user chooses the apps.
- The user chooses Gentle Close or Firm Close.
- Firm Close always attempts a normal quit before force termination.
- Firm Close always gives each launch a complete 30-second grace period; it
  has no early-force action.
- Stop force quit pauses force escalation for the current blocked interval
  without granting app availability.
- The MVP uses one application process and accepts an enforcement gap after an
  unexpected process exit.
- The supported baseline is macOS 15+ on Apple Silicon.
- Scheduled hours can be same-day or overnight; Available all day and Blocked
  all day are also supported.
- Onboarding suggests Monday through Friday, 9:00 AM–5:00 PM and requires
  confirmation.
- Fifteen- and five-minute warnings are enabled by default; the five-minute
  warning is optional.
- The one-time Gentle extension is off by default.
- The onboarding preview is optional.
- The stable bundle identifier is `com.firaskafri.homeward`.
- MVP updates are manual download-and-replace updates.
- Persistent app-managed diagnostics and automatic updates are outside the
  MVP.
- The app does not defend against deliberate owner tampering.
- The product uses one normal macOS account.
- Website, folder, notification, and AI-session controls are outside the MVP.
- Core data remains local.
- The credible MVP is directly distributed and notarized rather than
  sandboxed for the Mac App Store.
- The experience avoids guilt, streaks, and productivity scoring.
- State-of-the-art native UX and radical simplicity are release requirements,
  not post-MVP polish.

## 18. Open decisions

- Final product name and brand clearance.
- Developer ID Application certificate and notarization credential
  provisioning.
- Public repository visibility and final download-hosting operations after
  dogfood.

## 19. Delivery sequence

The recommended sequence is:

### Phase 0: Feasibility spike

- Confirm normal and forced termination against representative apps.
- Confirm behavior from an unsandboxed development-signed test build.
- Measure launch-notification timing.
- Verify login-item restart and wake reconciliation.
- Confirm that no Accessibility, screen-recording, or administrator permission
  is required.

### Phase 1: Core engine

- Schedule and state model.
- Selected-app registry.
- Running-app discovery.
- Gentle and Firm cutoff behavior.
- Relaunch observation.
- Sleep, wake, restart, and login reconciliation.

### Phase 2: Native experience

- Onboarding.
- Menu-bar interface.
- Wind-down notifications.
- Cutoff panels.
- Today-only changes.
- Tomorrow notes.
- Accessibility.

### Phase 3: Hardening

- Application edge cases.
- Permission degradation.
- Crash recovery.
- Battery and performance checks.
- Developer ID signing and notarization.

### Phase 4: Personal dogfood

- Use for at least two normal workweeks.
- Record outcome and failure cases locally.
- Decide whether app-level blocking solves the original problem before adding
  browser, Focus, folder, or AI-specific behavior.

## 20. Launch criterion

The concept earns further investment only if personal dogfood shows that
app-level cutoff is sufficient to bring the laptop home without routinely
continuing work.

If the user repeatedly works through unselected surfaces, the next step is to
identify the smallest missing surface. It is not automatic authorization for a
general surveillance, security, or AI-orchestration layer.
