# Releasing TocToc

Push a `v<semver>` tag, wait for the draft release, check it, and publish it.

```bash
git tag v0.1.0
git push origin v0.1.0
```

The [release workflow](../.github/workflows/release.yml) does this:

1. It checks the tag, then runs the lint and the tests.
2. It checks that the commit is on `main`.
3. It builds the app for Apple silicon and Intel, signs it with the Developer ID certificate, notarizes it and staples the ticket.
4. It unpacks the final zip and checks the signature, the ticket and Gatekeeper.
5. It writes `appcast.xml`, the signed list of updates.
6. It attaches `TocToc-<version>.zip`, `checksums.txt` and `appcast.xml` to a draft release.

Installed copies find the update when you publish the draft as the latest release. **The latest release must always have `appcast.xml`.** Without it, no copy of TocToc finds updates.

A tag such as `v0.2.0-rc.1` makes a pre-release. macOS accepts only numbers as an app version, so that app shows `0.2.0`. Sparkle compares these numbers too, so a copy of `0.2.0-rc.1` does not update to `0.2.0`. Install the final version by hand on a Mac that has the pre-release.

## Check signing before a tag

Run the **Notarize macOS app** workflow from the Actions tab. It uses the same signing steps and publishes nothing. Download the zip from the workflow run.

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
