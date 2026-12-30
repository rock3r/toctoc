# TocToc

TocToc tells you when 1Password waits for you to approve an SSH request, and opens the approval dialog.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/e7abb031-d0db-4d6a-b751-b86dea31dda9.webp">
  <img src="https://static.sebastiano.dev/public/9f85a8c4-56b7-4d89-9950-ce4453312df8.webp" width="600" alt="The TocToc alert. It says: Check the 1Password dialog. Below, it says that git asked, from Terminal, in the folder ~/src/website.">
</picture>

1Password hides its dialog when the request comes from a background app. It only adds a dot to its menu bar icon. After 60 seconds it refuses the request, and your `git push` fails.

With TocToc, you see an alert at the top of the screen. It shows which tool probably asked, from which app, and how much time is left. TocToc never approves or refuses a request. You always answer in the 1Password dialog.

## Install

You need macOS 26 or later, and 1Password 8 with its SSH agent turned on.

1. Install TocToc with [Homebrew](https://brew.sh):

   ```bash
   brew install --cask rock3r/tap/toctoc
   ```

   Or download the zip from the [latest release](https://github.com/rock3r/toctoc/releases/latest), unpack it, and move TocToc to your Applications folder.
2. Open TocToc. A lion appears in the menu bar.
3. Click the lion, and click **Show me how…** for each permission that is missing.
4. Click **Settings…** in the same menu, and click **Send a test request** to check that it works.

The [user guide](docs/USER_GUIDE.md#give-the-permissions) shows each step of the permissions.

## Use

TocToc works on its own after the setup, and tells you when there is a new version. Click the lion to pause the alerts, open the history of requests, or change the settings.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/738bdc42-ce01-41e2-bb88-ff45ee2ab55e.webp">
  <img src="https://static.sebastiano.dev/public/03a4858b-6f67-4eea-8e4f-1701dd60532b.webp" width="448" alt="The TocToc menu, with five settings, the last requests, a button for a test request, a link to check for updates, and the version.">
</picture>

The [user guide](docs/USER_GUIDE.md) explains the alerts, the settings, and what to do when something does not work.

## What TocToc can access

| Permission | What TocToc does with it |
| --- | --- |
| Read 1Password data | It reads the 1Password log, to see that a request waits. |
| Control 1Password | It opens the waiting request from the 1Password menu. Before macOS 27.3, macOS can only give this permission for all apps. TocToc still uses it only for 1Password. |

TocToc does not read your passwords or your private keys.

TocToc uses the network only for updates. It contacts GitHub to look for a new version and to download it. You can turn off the automatic checks in the settings.

TocToc keeps a history of requests for 7 days, in a file on your Mac. It has the time, the tool, the app, the folder and the result. You can clear it at any time.

## Contribute

See [Developing TocToc](docs/DEVELOPING.md) to build the app, learn how it works, or use its library in your own app.

## Licence

Copyright 2026 Sebastiano Poggi. Apache License 2.0, see [LICENSE](LICENSE).

TocToc is not made or approved by AgileBits, the company behind 1Password.
