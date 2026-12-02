# Artory Movies website

Static Firebase Hosting site for app downloads, Google enrollment, privacy information, and the publisher's protected enrollment console. Project: `artorymovies`.

## Before publishing

Firebase Hosting sites, a Firebase web app, and a Firestore database in `asia-south1` are provisioned. Firebase Authentication is enabled with Google as a provider, and both `artoryfilm.web.app` and `artoryfilm-admin.web.app` are in the authorized-domain list.

The Firestore admin rule recognizes the publisher’s verified Google email, `shakespearechabungbam12@gmail.com`. Enrollment writes are limited to each signed-in user’s own UID; self-updates are limited to the last-sign-in timestamp. Admin reads are restricted to the verified publisher email.

The enrollment record contains only the Google profile name, email, profile photo URL, and consent/enrollment/sign-in timestamps. Passwords and Google account content are never requested or stored. Firebase web configuration is public; Firestore rules—not a hidden client-side key—protect enrollment data.

## Deploy

From this directory, select the Firebase project, then map the hosting targets:

```sh
firebase use artorymovies
firebase target:apply hosting artoryfilm-web artoryfilm
firebase target:apply hosting artoryfilm-admin artoryfilm-admin
firebase deploy --only hosting,firestore:rules
```

The public website is served by `artoryfilm.web.app`; the admin console is served at `artoryfilm-admin.web.app`. The admin Hosting site redirects its root to the admin screen. Firestore rules still enforce access even if the admin page URL is known.

## Downloads

The platform picker reads `downloads/manifest.json` for any hosted installer packages, then checks public GitHub Releases for published APK, Windows ZIP, and macOS DMG assets. The Windows and macOS builds are marked as in preparation until matching release assets exist. Android uses a universal APK and the local macOS DMG contains a universal app; Firebase Hosting on the current Spark plan does not accept executable installers, so the locally built packages stay out of the hosting upload. Versioned installer URLs use long-lived immutable caching while the manifest is revalidated. The page requires consented sign-in before starting a download; GitHub release files themselves are public and could be accessed by someone who already has a direct release URL.

Google enrollment is consent-gated. Each available-platform download opens the enrollment notice, including for returning users. After consent, Continue with Google opens the account chooser before enrollment is saved and the download starts. A browser that blocks the popup receives instructions to allow it and retry. Do not add broader Google scopes or collect authentication tokens.

Google sign-in belongs to this website's download enrollment flow. The installed Flutter apps do not currently contain an account login screen. Unpublished platforms show availability information without requesting enrollment, and direct public GitHub release links do not pass through the website's sign-in flow.
