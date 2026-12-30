# TocToc user guide

TocToc needs two permissions. After that, it shows an alert each time 1Password hides an SSH request.

- [Give the permissions](#give-the-permissions)
- [Answer a request](#answer-a-request)
- [Use the menu](#use-the-menu)
- [Fix a problem](#fix-a-problem)
- [Update or remove TocToc](#update-or-remove-toctoc)

To install the app, see the [README](../README.md#install).

## Give the permissions

macOS does not ask for these permissions, so you must turn them on in System Settings. The TocToc menu shows a card for each one that is missing.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/ee2a8913-fb2b-40b7-b2e1-481ff4a032b9.webp">
  <img src="https://static.sebastiano.dev/public/52e9ba1f-221e-4956-9b44-362b2750c3f8.webp" width="448" alt="The top of the TocToc menu. A card says: Let TocToc open the dialog. It has a button: Show me how.">
</picture>

Click **Show me how…**. TocToc opens the correct page of System Settings and shows the steps beside it.

| Permission | Without it |
| --- | --- |
| [See waiting requests](#see-waiting-requests) | TocToc does nothing. |
| [Open the dialog](#open-the-dialog) | You still get the alert, but you must open the dialog from the 1Password icon in the menu bar. |

### See waiting requests

This permission lets TocToc read the 1Password log. It is in **System Settings > Privacy & Security > Files & Folders**.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/36f52725-135d-4f53-8dbc-4bc7b3823b32.webp">
  <img src="https://static.sebastiano.dev/public/d857964f-761f-400b-92f7-09b5aa1b4a43.webp" width="400" alt="The TocToc guide for the first permission, with three numbered steps.">
</picture>

1. Double-click **TocToc** in the list.
2. Turn on **Data shared by 1Password Updater and affiliated apps**.
3. Click **Done**.

### Open the dialog

TocToc uses this permission only for 1Password. Its place depends on your macOS version.

**On macOS 27.3 or later**, it is in **System Settings > Privacy & Security > System & App Protection Override**.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/b0b15dae-4c54-4500-bc48-a37d1316ec3f.webp">
  <img src="https://static.sebastiano.dev/public/65c54290-79b5-4036-8660-7013a5c08c49.webp" width="400" alt="The TocToc guide for the second permission, with seven numbered steps.">
</picture>

1. Click **+** below the list.
2. Choose **TocToc**. If it is not there, click **Choose App…** and find it.
3. Click **Choose Apps**. Do not choose **Override System Protections**, because TocToc does not need it.
4. Click **+** below **No Items**.
5. Choose **1Password** from the Applications folder.
6. Set 1Password to **Always**.
7. Click **Done**.

**On older versions**, it is in **System Settings > Privacy & Security > Accessibility**. Turn on **TocToc**. These versions cannot limit the permission to one app, so it covers all apps.

### Check that it works

Click the lion, click **Settings…**, and then click **Send a test request**. 1Password asks you to approve a real request from TocToc. TocToc uses it to sign a few random bytes, and nothing leaves your Mac.

You can approve or refuse the request. The result appears beside the button, and in the history.

## Answer a request

When 1Password hides a request, TocToc opens the 1Password dialog and shows this alert:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/09fb909a-ea37-46be-945f-63568e79cfcd.webp">
  <img src="https://static.sebastiano.dev/public/79f44224-5cf6-4756-b782-8adcbb015128.webp" width="600" alt="The TocToc alert. It says: Check the 1Password dialog. Below, it says: Probably git from Terminal, in ~/src/website.">
</picture>

Read the 1Password dialog, then approve or refuse there. The ring around the icon shows the time that is left. 1Password refuses the request after 60 seconds.

The second line shows who probably asked. 1Password does not give this information, so TocToc guesses it from the running programs. **Do not approve a request only because of this line.** If you did not expect the request, refuse it.

If you turn off **Open the 1Password dialog for me**, the alert waits for you. Click **Open** to see the dialog.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/f431bf10-f126-4392-a74e-c586b8654219.webp">
  <img src="https://static.sebastiano.dev/public/a195cfc6-c5c5-4e8c-8640-57f08157fa8a.webp" width="600" alt="The TocToc alert. It says: 1Password is waiting for you. It has an Open button.">
</picture>

To hide the alert, move the pointer over it and click the **×** in its corner. This also removes the request from the TocToc menu, and TocToc stops trying to open its dialog. It does not answer the request. You can still open it from the 1Password icon in the menu bar.

**When an app is in full screen**, macOS hides the menu bar, and TocToc cannot open the dialog. Move the pointer to the top of the screen. The menu bar appears, and TocToc opens the dialog.

## Use the menu

Click the lion in the menu bar.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/6b904b32-e011-4b18-9852-edc568f67920.webp">
  <img src="https://static.sebastiano.dev/public/69fc219d-a009-4dc5-a41a-26e1dd58c361.webp" width="448" alt="The TocToc menu. It shows one waiting request with an Open button, and the buttons Pause for 1 hour, History, Settings and Quit.">
</picture>

| Item | What it does |
| --- | --- |
| A waiting request | Click **Open** to see the 1Password dialog. Click **×** to remove the request from the menu. It stays in the history. |
| **Pause for 1 hour** | Stops the alerts, the sound, and the opening of the dialog. New requests still go to the history. Click **Resume** to stop the pause. |
| **History…** | Opens the list of requests. |
| **Settings…** | Opens the settings, the updates, and the version. |

### The settings

| Item | What it does |
| --- | --- |
| **Open the 1Password dialog for me** | Opens the dialog when a request arrives. Turn it off to get only the alert. |
| **Play a sound** | Plays a sound with each alert. |
| **Open TocToc at login** | Starts TocToc when you log in to your Mac. |
| **Send a test request** | Asks 1Password for a real approval, to check the setup. |
| **Check for updates automatically** | Looks for a new version of TocToc once a day. |
| **Install updates automatically** | Installs a new version without a question. It is off at the start. |
| **Check for Updates…** | Looks for a new version now. |

### The history

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/fbe72b02-7b8b-4efa-a392-15ff9af4f616.webp">
  <img src="https://static.sebastiano.dev/public/fd966e2f-be89-403e-a1df-e40bc29d75ae.webp" width="700" alt="The TocToc History window. It lists requests with the time, the tool, the probable app, the folder and the result. It has a search field and a button to clear the history.">
</picture>

The history shows the requests of the last 7 days. Click the title of a column to sort. Use the search field to find a tool, an app, a folder or a result.

To clear the history, click the trash button. Only the requests that still wait in the menu stay. The history is a file on your Mac, and TocToc does not send it anywhere.

| Result | Meaning |
| --- | --- |
| Waiting | 1Password still waits for your answer. |
| Dialog opened | TocToc opened the dialog. It does not know if you approved or refused. |
| Expired | Nobody answered in 60 seconds, so 1Password refused the request. |
| Not opened | TocToc could not open the dialog. The text tells you why. |
| Unknown | The time is over, and TocToc does not know how the request ended. |
| Approved, Refused | Only for a test request. The test has its own line, because the 1Password log does not say which request it caused. |
| Refused or expired | Only for a test request that took 60 seconds or more. 1Password gives the same answer in both cases. |

### The lion

| In the menu bar | Meaning |
| --- | --- |
| Lion | TocToc is watching 1Password. |
| Lion with a number | This many requests wait, and TocToc did not open their dialogs. The number goes away after one minute, or when you click **×**. |
| Lion with a pause sign | The alerts are paused. |
| Lion with **!** | A permission is missing, or TocToc cannot read the 1Password log. Open the menu to see which. |

## Fix a problem

| Message | What to do |
| --- | --- |
| macOS does not let TocToc read the 1Password log. | [Give the first permission](#see-waiting-requests). |
| macOS does not allow it yet. | Click **Show me how…** in the alert and [give the second permission](#open-the-dialog). For the current request, click the 1Password icon in the menu bar. |
| The 1Password log does not exist. | Install 1Password 8 and open it. |
| The menu bar is hidden. | An app is in full screen. Move the pointer to the top of the screen, and TocToc opens the dialog. |
| The 1Password icon is not in the menu bar. | In 1Password, open **Settings > General** and turn on **Keep 1Password in the menu bar**. If it is on, open **System Settings > Menu Bar** and allow 1Password there. |
| The 1Password menu has no waiting request. | You may have answered it already. If not, click **Try again**. |
| 1Password is not running. | Open 1Password. |
| The running 1Password app is not signed by 1Password. | TocToc did not touch the app. Install 1Password again from its official website. |
| TocToc cannot reach the 1Password SSH agent. | Open 1Password, and turn on the SSH agent in its settings. |
| The 1Password SSH agent is on, but it offers no SSH keys. | Add an SSH key to 1Password. |

**No alert appears, but the dialog does.** This is normal when 1Password shows the dialog itself. TocToc only reacts to requests that 1Password hides.

**It stopped working after a 1Password update.** TocToc depends on the 1Password log and menu, and an update can change them. Look for a new [release](https://github.com/rock3r/toctoc/releases), or [open an issue](https://github.com/rock3r/toctoc/issues) with the two version numbers. To find the TocToc version, open **Settings… > About**.

## Update or remove TocToc

TocToc 0.1.1 and older cannot update themselves. Quit the app, download the [latest release](https://github.com/rock3r/toctoc/releases/latest), and replace the app in your Applications folder. You do this only once.

Newer versions look for updates once a day. When there is a new version, the menu shows it. Click **Update…** to install it.

To get new versions without a click, turn on **Install updates automatically**. TocToc then closes and opens again by itself. It waits until no request is active and the alerts are not paused.

TocToc installs only updates that are signed with its own key. To stop all automatic contact with GitHub, turn off **Check for updates automatically**.

To remove it, turn off **Open TocToc at login**, click **Quit**, and move the app to the Trash. Then remove TocToc from the two pages in System Settings.

The history stays on your Mac. To delete it too, clear it before you quit TocToc, or move the folder `~/Library/Application Support/dev.sebastiano.toctoc` to the Trash.

If you installed TocToc with Homebrew, it still updates itself. To remove it, run this command in place of moving the app to the Trash:

```bash
brew uninstall --cask rock3r/tap/toctoc
```
