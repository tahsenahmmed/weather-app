# Atmos signed APK releases

Sideloaded installations use the in-app GitHub Releases updater. Every release must be signed with the exact same Android signing key as the currently installed app.

## One-time GitHub setup

In the repository's **Settings → Secrets and variables → Actions**, add:

- `ATMOS_KEYSTORE_BASE64`: base64-encoded JKS/PKCS12 keystore file.
- `ATMOS_KEYSTORE_PASSWORD`: keystore password.
- `ATMOS_KEY_ALIAS`: key alias.
- `ATMOS_KEY_PASSWORD`: key password.

Keep the keystore and passwords private. Do not commit them to the repository. Back up the keystore securely; losing it prevents in-place updates for existing installs.

## Publishing

Push a semantic version tag such as `v0.1.1`. The release workflow builds a signed APK, calculates its SHA-256 checksum, and publishes both assets to GitHub Releases. In Atmos, tap the update icon to check, download, verify, and open Android's installer.

## Important migration note

The first signed release can only update an existing installation if it uses the same signing key. Debug APKs produced by separate GitHub Actions runners generally do not share a stable signing key. If the current install was one of those debug APKs, the first signed release will require uninstalling it and installing the signed APK once; this removes local app data. After that one-time transition, future signed releases can update in place.
