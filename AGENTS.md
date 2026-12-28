# AGENTS.md

TocToc is a macOS menu bar app. It tells the user when 1Password waits for an SSH approval, and opens the 1Password dialog.

## Layout

| Path | Content |
| --- | --- |
| `Sources/OnePasswordPrompts` | Library with no user interface and no dependencies. Other apps can use it. |
| `Sources/TocToc` | The app: menu, banner, settings. A thin layer on top of the library. |
| `Support` | `Info.plist` and the app icon. Edit `AppIcon.icon` with Icon Composer. |
| `scripts` | Checks, app build, notarization. |
| `docs/USER_GUIDE.md` | How to set up and use the app. Update it when the user interface changes. |
| `docs/DEVELOPING.md` | How the app works, how to build it, and how to use the library. |
| `docs/RELEASING.md` | How to sign and release. |
| `CHANGELOG.md` | What changed for users. People read it in the update window. Add to it when a change matters to them. |

## Commands

- `scripts/check.sh` runs the lint and the tests. Run it before each commit.
- `scripts/build-app.sh` creates `build/TocToc.app`.
- `swift format --in-place --recursive Package.swift Sources Tests` fixes the format.

## Rules

- Never approve or refuse a request. The app only opens the dialog.
- In the 1Password menu, press only the entry that names SSH. The menu also has "Lock" and "Quit".
- Check the code signature of the running 1Password before you touch its menu.
- Treat the requester as a guess, for display only.
- Keep "waiting", "expired" and "unknown" apart. 1Password does not log an approval.
- Ask macOS for control of 1Password only, never for the full override.
- Write commit messages in plain words, without prefixes such as `feat:`.
