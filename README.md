# TocToc

TocToc tells you when 1Password waits for you to approve an SSH request, and opens the approval dialog.

1Password hides its dialog when the request comes from a background app. It only adds a dot to its menu bar icon. After 60 seconds it refuses the request.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/50cf53bc-fcff-4dc3-9d90-456e3ea1ec94.webp">
  <img src="https://static.sebastiano.dev/public/19a4aada-a348-48af-8d7b-fd15b2670af1.webp" width="600" alt="The TocToc alert. It says: Check the 1Password dialog. Below, it says that git asked, from Terminal, in the folder ~/src/website.">
</picture>

TocToc never approves or refuses a request. You always answer in the 1Password dialog.

It needs macOS 26 or later and 1Password 8.

## Install

1. Get the app. Download the zip from [Releases](https://github.com/rock3r/toctoc/releases), or run `scripts/build-app.sh` to create `build/TocToc.app`.
2. Move the app to `/Applications` and open it.
3. Give it the two permissions below. macOS does not ask for them, so the TocToc menu has a button for each one.

| Permission | Why | Where, in System Settings > Privacy & Security |
| --- | --- | --- |
| Read 1Password data | To see in the 1Password log that a request waits. Without it, TocToc does nothing. | Files & Folders > TocToc > Data shared by 1Password Updater and affiliated apps |
| Control 1Password | To open the dialog for you. Without it, you still get the alert. | See below |

On macOS 27.3 or later, the second permission is in **System & App Protection Override**. Click **+**, choose TocToc, and click **Choose Apps**. In the empty list that opens, click **+** again, choose 1Password, and set it to **Always**. TocToc does not need the full override.

On older versions, it is in **Accessibility**.

TocToc shows these steps beside System Settings:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/73ca3b16-d0ff-42e3-a2bb-e786e7f4bfad.webp">
  <img src="https://static.sebastiano.dev/public/1dfaf99f-7d05-4f13-8af6-250ecddb185a.webp" width="380" alt="The TocToc guide for the second permission, with seven numbered steps.">
</picture>

## The menu

Click the lion in the menu bar to see the last requests and to change the settings. A **!** on the lion means that a permission is missing.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/6c9607e0-9381-40e9-9608-87675a0cfe46.webp">
  <img src="https://static.sebastiano.dev/public/a2bc8a93-e921-4f55-8b37-b926022aff75.webp" width="448" alt="The TocToc menu, with three settings, the last requests, a button for a test request, and the version.">
</picture>

## How it works

| Step | What TocToc does |
| --- | --- |
| Detect | It follows the 1Password log. 1Password writes one line when it hides a dialog, and one line when the request expires. |
| Explain | It finds the process that is connected to the 1Password SSH agent, and the app that started it. This is a guess, for display only. |
| Open | It checks that the running app is signed by 1Password. Then it presses "SSH request waiting" in the 1Password menu. |

The log text and the menu are not public interfaces. A 1Password update can break them. They were read in 1Password 8.12.50.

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

## Develop

Run `scripts/check.sh` before you open a pull request. It runs the lint and the tests.

`scripts/build-app.sh` makes an ad-hoc signature. macOS ties permissions to the signature, so you must give them again after each changed build. Set `SIGN_IDENTITY` to your own certificate to avoid this. See [docs/RELEASING.md](docs/RELEASING.md) for releases.

## Licence

Copyright 2026 Sebastiano Poggi. Apache License 2.0, see [LICENSE](LICENSE).

TocToc is not made or approved by AgileBits, the company behind 1Password.
