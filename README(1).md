# tsbuild

Build a small Android app (APK) using only Emacs Lisp, inside Emacs on the phone itself. No root, no adb, no Termux, no computer, no Android SDK and no downloads of other tools.

The app it builds, "ts", is a floating **T** tab that types a timestamp into the text field you are using.

## Status

Experimental. Written from one development session on one phone. The build in `tsb-testm.el` passed on that phone. The repository copy has not been downloaded and rebuilt from a fresh folder (unverified).

## What you get

- A **T** tab on the right edge of the screen, about 40% of the way down
- Tap: types the time as `yyyyMMdd HHmm` (for example `20261222 1307`)
- Long-press: shows **5** above and **60** below. Tap one to hide the T for 5 or 60 seconds (for screenshots). The two tiles close by themselves after 4 seconds
- Tapping T replaces whatever was on the clipboard, because the text is pasted through it

The app is named `tsbtm` (package `com.tsk.tsbtm`), after the test that produced it.

## Tested on

iQOO Z5, Android 13, not rooted. GNU Emacs 31.1 for Android (armv7a).

## Before you start

- You need Emacs for Android, with access to shared storage.
- The apps are signed with a key that is created on your phone the first time you build, and saved as `key.eld`. **Never publish or share it.** Keep it: without it you cannot update an installed app and must uninstall it first.
- Everything is written inside the project folder.

## Step 1: Get the files

Put all the `.el` files from this repository in one folder, for example `/storage/emulated/0/Download/tsbuild/`.

Verification: the folder path was used on the tested phone. Downloading from GitHub into it is unverified.

## Step 2: Build

In Emacs:

1. `M-x load-file`, choose `tsb-testm.el`
2. `M-x tsb-testm`

Progress shows as `tsb: ...` messages. The first build also generates the RSA key, which takes longer. A `*tsb*` buffer then reports the size of `test-m.apk` and `signature verifies (own check): t`. That check is the builder checking itself, not Android accepting the app.

Verification: built and installed on the tested phone. A first build in a folder with no `key.eld` has not been repeated with this exact set of files (unverified).

## Step 3: Install

Open the folder in a file manager, tap `test-m.apk` and install. Android may ask you to allow installs from that file manager.

## Step 4: Turn it on

Settings > Accessibility, find `tsbtm` (described as "ts") and turn it on. The T appears.

On Android 13, a sideloaded accessibility app can be blocked as a "Restricted setting". If so, try App info > menu > Allow restricted settings (not verified in this project).

The service is allowed to read window content, which it needs to find the field with input focus. The code uses that only to paste.

## Remove it

Uninstall `tsbtm`, then delete the project folder.

## How it works

| File | Job |
|---|---|
| `tsb.el` | CRC-32 and a zip writer (stored entries only) |
| `tsb-rsa.el` | RSA-2048 key, SHA-256 PKCS#1 v1.5 signatures |
| `tsb-sign.el` | Self-signed certificate and APK Signature Scheme v2 |
| `tsb-axml.el` | Binary XML encoder for the manifest and service config |
| `tsb-dex.el` | Small DEX 035 assembler |
| `tsb-testi.el` | `resources.arsc` and the accessibility config |
| `tsb-testj.el` | Empty accessibility service (first assembled one) |
| `tsb-testm.el` | The app |

**Needed to build the app:** `tsb.el`, `tsb-rsa.el`, `tsb-sign.el`, `tsb-axml.el`, `tsb-dex.el`, `tsb-testi.el`, `tsb-testj.el`, `tsb-testm.el`. The test-numbered files `i` and `j` are dependencies, so do not delete them as leftovers.

## Milestones

Development history. Only the files listed above are in this repository.

| Test | What it proved |
|---|---|
| g | Zip, signing and manifest are accepted: app installs |
| h | A hand-made `classes.dex` runs (empty Activity) |
| i | `resources.arsc` and `res/xml` work: entry appears in Accessibility |
| j | The DEX assembler works: an empty service stays on |
| k | The T tab is shown |
| l | Tap pastes the timestamp |
| m | Long-press 5 and 60 |

Early code-free test apps (b, c, d in `tsb-sign-selftest`) failed with "package appears to be invalid". The likely reason is that they had no code but did not set `android:hasCode="false"`; this was not tested directly.

## Limits and known issues

- DEX assembler: ASCII strings only, at most 5 argument registers per call, no try/catch, static values or annotations
- Signing is v2 only, so Android 7 or later; the apps here set minSdk 26
- The key comes from Emacs's `random`, which is not a cryptographic generator. Acceptable for personal sideloading; do not use it to sign apps you distribute
- `tsb-selftest` in `tsb.el` calls `/system/bin/unzip`, which did not suit this setup (Emacs there cannot run external programs). Nothing else depends on it

## Verification status

Passed on the tested phone: install, T tab, tap to paste, long-press with 5 and 60.

Not checked:

- Long-running stability
- Behaviour after a reboot
- Pasting in every app
- A rebuild from the files as published here
- Any other phone or Android version

## Authors

Written by Claude (Anthropic). Co-author: @iuuuuuua053ui-art.
