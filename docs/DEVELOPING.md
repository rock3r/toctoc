# Developing TocToc

TocToc is a Swift package with two parts: the `OnePasswordPrompts` library, and the menu bar app on top of it.

## Build and check

| Command | What it does |
| --- | --- |
| `scripts/build-app.sh` | Creates `build/TocToc.app`. |
| `scripts/check.sh` | Runs the lint and the tests. Run it before you open a pull request. |

`scripts/build-app.sh` makes an ad-hoc signature. macOS ties permissions to the signature, so you must give them again after each changed build. Set `SIGN_IDENTITY` to your own certificate to avoid this.

A build without a `VERSION` never updates itself. Otherwise, an update would replace the app that you just built.

See [RELEASING.md](RELEASING.md) for signing and releases.

## How it works

| Step | What TocToc does |
| --- | --- |
| Detect | It follows the 1Password log. 1Password writes one line when it hides a dialog, and one line when the request expires. |
| Explain | It finds the process that is connected to the 1Password SSH agent, and the app that started it. This is a guess, for display only. |
| Open | It checks that the running app is signed by 1Password. Then it presses "SSH request waiting" in the 1Password menu. |

The log text and the menu are not public interfaces. A 1Password update can break them. They were read in 1Password 8.12.50.

## Read the log

TocToc writes its events to the system log. They have no tools, apps or folders in them. To see the last day:

```bash
/usr/bin/log show --last 1d --predicate 'subsystem == "dev.sebastiano.toctoc"'
```

## Updates

The app uses [Sparkle](https://sparkle-project.org) to update itself. `Updates.swift` decides when to install, and `SparkleUpdater.swift` talks to Sparkle. `scripts/build-app.sh` copies Sparkle into the app and signs it.

An installed copy reads `appcast.xml` from the latest GitHub release. The key in `Support/Info.plist` must match the signature of that file and of the app zip.

## Use the library in another app

The `OnePasswordPrompts` target has no dependencies and no user interface.

```swift
import OnePasswordPrompts

for await event in PromptMonitor().events() {
    guard case .waiting = event else { continue }
    let requester = await RequesterFinder().find()
    let result = await PromptRevealer().reveal()
}
```

- `PromptMonitor` reports waiting requests, time-outs, and log problems. It only reads.
- `RequesterFinder` returns the probable requester. Do not use it for a security decision.
- `PromptRevealer` opens the dialog. It needs permission to control 1Password.

1Password does not log when you answer a request. A `waiting` event with no `timedOut` event does not prove an approval.
