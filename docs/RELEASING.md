# Releasing TocToc

Write the changelog, push a `v<semver>` tag, wait for the draft release, check it, and publish it.

## Write the changelog first

Add a section to [`CHANGELOG.md`](../CHANGELOG.md), for example `## 0.2.0`, and merge it before you push the tag. People read this text in the update window and on the GitHub release. The workflow stops when the section is missing or empty.

The text in the update window is part of the signed `appcast.xml`. If you edit the GitHub release later, the update window does not change.

A pre-release such as `0.2.0-rc.1` uses the `## 0.2.0` section, unless it has its own.

## Push the tag

```bash
git tag v0.1.0
git push origin v0.1.0
```

The [release workflow](../.github/workflows/release.yml) does this:

1. It checks the tag, then runs the lint and the tests.
2. It checks that the commit is on `main`, and that the changelog has text for the version.
3. It builds the app for Apple silicon and Intel, signs it with the Developer ID certificate, notarizes it and staples the ticket.
4. It unpacks the final zip and checks the signature, the ticket and Gatekeeper.
5. It writes `appcast.xml`, the signed list of updates, with the text from the changelog.
6. It attaches `TocToc-<version>.zip`, `checksums.txt` and `appcast.xml` to a draft release, with the same text.

Installed copies find the update when you publish the draft as the latest release. **The latest release must always have `appcast.xml`.** Without it, no copy of TocToc finds updates.

A tag such as `v0.2.0-rc.1` makes a pre-release. macOS accepts only numbers as an app version, so that app shows `0.2.0`. Sparkle compares these numbers too, so a copy of `0.2.0-rc.1` does not update to `0.2.0`. Install the final version by hand on a Mac that has the pre-release.

## Update the Homebrew cask

After you publish a final release, update `Casks/toctoc.rb` in [rock3r/homebrew-tap](https://github.com/rock3r/homebrew-tap). Its README explains how. Skip this for a pre-release.

## Check signing before a tag

Run the **Notarize macOS app** workflow from the Actions tab. It uses the same signing steps and publishes nothing. The version that you give it needs a section in the changelog. Download the zip from the workflow run.

## Secrets

The repository needs these eight secrets. The seven `APPLE_` secrets have the same names and content as in the Spectre repository. GitHub does not show the value of a secret, so take the values from where you keep them.

| Secret | Content |
| --- | --- |
| `APPLE_DEVELOPER_ID_P12` | Developer ID Application certificate and key, as base64 of the `.p12` file. |
| `APPLE_DEVELOPER_ID_P12_PASSWORD` | Password of the `.p12` file. |
| `APPLE_SIGNING_KEYCHAIN_PASSWORD` | Password for the temporary keychain. Use a long random value. |
| `APPLE_DEVELOPER_IDENTITY` | Full name of the identity, for example `Developer ID Application: Example Developer (TEAMID)`. |
| `APPLE_NOTARY_API_KEY` | App Store Connect API key, as base64 of the `.p8` file. |
| `APPLE_NOTARY_API_KEY_ID` | ID of that key. |
| `APPLE_NOTARY_API_ISSUER` | Issuer ID of that key. |
| `TOCTOC_UPDATE_PRIVATE_KEY` | Private key for updates, from the 1Password item "TocToc Sparkle update key". |

Pull requests never get these secrets.

Do not replace the key for updates. Installed copies accept only updates that are signed with it. The public half is `SUPublicEDKey` in `Support/Info.plist`.

## Sign on your own Mac

```bash
SIGN_IDENTITY="Developer ID Application: Example Developer (TEAMID)" scripts/build-app.sh
```

This is enough for your own Mac: macOS keeps the permissions of the app from one build to the next. Other people need the notarized app.
