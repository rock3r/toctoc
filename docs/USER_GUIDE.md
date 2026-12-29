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
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/8f42d454-59d4-4acd-ac69-fafcc2cd6719.webp">
  <img src="https://static.sebastiano.dev/public/8b67547c-15f1-4ec2-a5e8-d05f2093ed17.webp" width="448" alt="The top of the TocToc menu. A card says: Let TocToc open the dialog. It has a button: Show me how.">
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

This permission lets TocToc control 1Password, and no other app. Its place depends on your macOS version.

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

**On older versions**, it is in **System Settings > Privacy & Security > Accessibility**. Turn on **TocToc**.

### Check that it works

Click **Send a test request** in the TocToc menu. After 2 seconds, 1Password asks you to approve a real request from TocToc. TocToc uses it to sign a few random bytes, and nothing leaves your Mac.

You can approve or refuse the request. The result appears at the bottom of the TocToc menu.

## Answer a request

When 1Password hides a request, TocToc opens the 1Password dialog and shows this alert:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/e7abb031-d0db-4d6a-b751-b86dea31dda9.webp">
  <img src="https://static.sebastiano.dev/public/9f85a8c4-56b7-4d89-9950-ce4453312df8.webp" width="600" alt="The TocToc alert. It says: Check the 1Password dialog. Below, it says that git asked, from Terminal, in the folder ~/src/website.">
</picture>

Read the 1Password dialog, then approve or refuse there. The ring around the icon shows the time that is left. 1Password refuses the request after 60 seconds.

The second line shows who probably asked. 1Password does not give this information, so TocToc guesses it from the running programs. **Do not approve a request only because of this line.** If you did not expect the request, refuse it.

If you turn off **Open the 1Password dialog for me**, the alert waits for you. Click **Open** to see the dialog.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/a6d00c48-9833-41ce-ad7c-312f5ee4e314.webp">
  <img src="https://static.sebastiano.dev/public/1cdfb433-7884-49d6-b5f0-8e763409ac04.webp" width="600" alt="The TocToc alert. It says: 1Password is waiting for you. It has an Open button.">
</picture>

To hide the alert, move the pointer over it and click the **×** in its corner. This does not answer the request.

## Use the menu

Click the lion in the menu bar.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://static.sebastiano.dev/public/738bdc42-ce01-41e2-bb88-ff45ee2ab55e.webp">
  <img src="https://static.sebastiano.dev/public/03a4858b-6f67-4eea-8e4f-1701dd60532b.webp" width="448" alt="The TocToc menu, with five settings, the last requests, a button for a test request, a link to check for updates, and the version.">
</picture>

| Item | What it does |
| --- | --- |
| **Open the 1Password dialog for me** | Opens the dialog when a request arrives. Turn it off to get only the alert. |
| **Play a sound** | Plays a sound with each alert. |
| **Open TocToc at login** | Starts TocToc when you log in to your Mac. |
| **Check for updates automatically** | Looks for a new version of TocToc once a day. |
| **Install updates automatically** | Installs a new version without a question. It is off at the start. |
| **Check for updates** | Looks for a new version now. |
| **Send a test request** | Asks 1Password for a real approval, to check the setup. |
| **Pause for 1 hour** | Stops the alerts, the sound, and the opening of the dialog. New requests still appear in the list. Click **Resume** to stop the pause. |

### The last requests

The menu shows up to five requests. TocToc forgets them when you quit.

| Label | Meaning |
| --- | --- |
| Waiting | 1Password still waits for your answer. |
| Dialog opened | TocToc opened the dialog. It does not know if you approved or refused. |
| Expired | Nobody answered in 60 seconds, so 1Password refused the request. |
| Result unknown | The time is over, and TocToc did not open the dialog or see the request expire. |

### The lion

| In the menu bar | Meaning |
| --- | --- |
| Lion | TocToc is watching 1Password. |
| Lion with a number | This many requests wait, and TocToc did not open their dialogs. |
| Lion with a pause sign | The alerts are paused. |
| Lion with **!** | A permission is missing, or TocToc cannot read the 1Password log. Open the menu to see which. |

## Fix a problem

| Message | What to do |
| --- | --- |
| macOS does not let TocToc read the 1Password log. | [Give the first permission](#see-waiting-requests). |
| macOS does not let TocToc open the dialog. | Click **Allow…** in the alert and [give the second permission](#open-the-dialog). For the current request, click the 1Password icon in the menu bar. |
| The 1Password log does not exist. | Install 1Password 8 and open it. |
| 1Password has no menu bar icon. | In 1Password, open **Settings > General** and turn on **Keep 1Password in the menu bar**. |
| The 1Password menu has no waiting request. | You may have answered it already. If not, click **Try again**. |
| 1Password is not running. | Open 1Password. |
| The running app is not signed by 1Password. | TocToc did not touch the app. Install 1Password again from its official website. |
| The 1Password SSH agent offers no keys. | Turn on the SSH agent in the 1Password settings, and add an SSH key to 1Password. |

**No alert appears, but the dialog does.** This is normal when 1Password shows the dialog itself. TocToc only reacts to requests that 1Password hides.

**It stopped working after a 1Password update.** TocToc depends on the 1Password log and menu, and an update can change them. Look for a new [release](https://github.com/rock3r/toctoc/releases), or [open an issue](https://github.com/rock3r/toctoc/issues) with the two version numbers. You find the TocToc version at the bottom of its menu.

## Update or remove TocToc

TocToc 0.1.1 and older cannot update themselves. Quit the app, download the [latest release](https://github.com/rock3r/toctoc/releases/latest), and replace the app in your Applications folder. You do this only once.

Newer versions look for updates once a day. When there is a new version, the menu shows it. Click **Update…** to install it.

To get new versions without a click, turn on **Install updates automatically**. TocToc then closes and opens again by itself. It waits until no request is active and the alerts are not paused.

TocToc installs only updates that are signed with its own key. To stop all automatic contact with GitHub, turn off **Check for updates automatically**.

To remove it, turn off **Open TocToc at login**, click **Quit**, and move the app to the Trash. Then remove TocToc from the two pages in System Settings.

If you installed TocToc with Homebrew, it still updates itself. To remove it, run this command in place of moving the app to the Trash:

```bash
brew uninstall --cask rock3r/tap/toctoc
```
