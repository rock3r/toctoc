# Changelog

The release workflow copies the section of a version to the update window and to the GitHub release.

## 0.3.0

- New: a **History** window. It keeps requests for 7 days, and you can search, sort and clear it.
- New: a **Settings** window with the settings, the updates and the version. The menu is much shorter.
- When an app is in full screen, TocToc now says that the menu bar is hidden. Move the pointer to the top of the screen, and TocToc opens the dialog. Before, it said that 1Password had no icon.
- The number in the menu bar goes away when the time of the request is over. You can also dismiss the request with **×**.
- The history no longer marks the wrong request as expired.
- The test tells you if the 1Password SSH agent is off, or if it is on and has no keys.
- When you click **Open** in the menu and it fails, an alert now tells you why.
- The buttons in the alert no longer look disabled.
- TocToc always says that the app behind a request is a guess.

## 0.2.0

TocToc can now update itself.

- TocToc looks for a new version once a day and shows it in the menu. Click **Update…** to install it.
- Turn on **Install updates automatically** to get new versions without a click. This is off at the start.
- To look for a new version now, click **Check for updates**.

TocToc 0.1.1 and older cannot update themselves. If you have one of these, install this version by hand.

## 0.1.1

This version makes TocToc easier to read. Detection of requests did not change.

- The menu shows the version of the app. You can select and copy it.
- The permission guide has more space and fewer frames. Only the part to click has the accent color of your Mac.
- The gray text in the alert and in the guide is easier to read.

## 0.1.0

This is the first version.

- TocToc shows an alert when an SSH request waits in 1Password, with the app that probably made it.
- It opens the 1Password dialog. You always answer in that dialog.
- It guides you through the two permissions, beside System Settings.
- It can send a test request, so that you can see it work.
