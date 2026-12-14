# Till Tomorrow Privacy

Till Tomorrow is local-only and requires no account or network connection for core
operation.

## Stored locally

- Weekly work windows.
- Today-only changes and expiry.
- Selected application identifiers, paths, names, and availability metadata.
- Closing and warning preferences.
- Plain-text saved thoughts and timestamps.

Files are stored in the current user’s `~/Library/Application Support/TillTomorrow`
directory with owner-only permissions. If you used the previous development
identity, see [migration and handling of the original copy](DECISIONS.md#development-install-migration).
Till Tomorrow relies on macOS and FileVault for at-rest
device protection; it does not add application-level note encryption.

## Never collected

- Screen contents.
- Document contents or names.
- Window titles.
- Browser history or URLs.
- Terminal commands.
- AI conversations.
- Employee or team activity.

Till Tomorrow has no remote analytics. It creates no app-managed diagnostic log by
default. Minimal lifecycle/error codes may appear in macOS unified logging,
without note text, paths, URLs, commands, window titles, or app identity.

Notification and Start-at-Login authorization are queried from macOS and are
not treated as authoritative persisted settings.

The prelaunch website has no signup form. Its discussion link opens LinkedIn,
an external service. Participation there is separate from the app; do not
post work content or private notes to request early access.
