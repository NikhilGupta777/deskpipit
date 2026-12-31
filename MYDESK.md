# MyDesk

A remote desktop app that lets approved Android phones control a Windows computer.
Based on [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5 and under the same licence, AGPL-3.0 (see `LICENCE`).

## What must be true before a session starts

1. The connection is encrypted and the computer's identity is verified. Upstream continues without this; MyDesk stops.
2. The phone signs a fresh 32-character challenge with its own private key, and that key is on the computer's approved list.
3. The permanent password is correct. It is not checked at all for a phone that fails step 2.
4. The Google Authenticator code is correct and was not used before. If it is not set up, every phone is refused.

Five wrong passwords or codes lock that phone out for 15 minutes, whatever network it uses.

The code is in `src/device_lock.rs`. All sign-in paths pass `device_lock_gate` in `src/server/connection.rs`.

## Other rules

- A computer can only be controlled. A phone can only control, and the Android app has no accessibility service.
- Approving a phone needs an administrator prompt on the computer, stays open 5 minutes and admits one phone.
- Removing a phone ends its open session within about a second.
- Replacing the password or the Google Authenticator secret needs an administrator prompt, so a program running as the user cannot swap them quietly.
- Opening files or the terminal beside a session needs no second code, but only from the phone that opened that session.
- Every sign-in and refusal is listed under Recent activity on the computer. A connected phone is always shown and its window cannot be hidden.
- The phone is signed out after 30 idle minutes, and the computer locks when it disconnects.
- WebRTC, WebSocket and the management-server sync of RustDesk are off: less code that a stranger can reach.
- The approved list belongs to the installed copy only. A copy run from another folder cannot make its own.
- Other apps cannot draw over MyDesk on the phone (Android 12 and later; taps under an overlay are ignored on older versions).
- Terminal and camera are off until turned on. Tunnels, direct IP access and automatic updates are locked off.
- The Android app opens only with the fingerprint or screen lock, at start and after 30 seconds away, and is kept out of screenshots and the recent apps list.
- Clipboard sharing is off on the phone until turned on.

## What it cannot protect against

- Someone with administrator rights on the computer already controls that computer and can change any program on it.
- Someone holding an unlocked, approved phone still needs the password and the code. If both are saved on that phone, only the phone's lock protects them. Remove a lost phone from the list at once.
- The phone's private key is a file inside the app's own storage, not in the Android Keystore. Someone who can root the phone can copy it, and then still needs the password and the code.
- With the public RustDesk server, that server sees the ID and address of the computer and the phone, not the screen, password or files. A private server closes that.
- `cargo audit` still lists crypto-bigint (WebRTC, off), quick-xml (Windows notifications) and ringbuf (sound) in the shipped apps, with no fixed version that the parent libraries accept.
- Updates are manual, so security fixes from RustDesk must be merged and built.

## Tests

`cargo test --lib device_lock` attacks the sign-in over a real local connection: no encryption, no key, an unknown phone, a copied public key, a recorded proof, a wrong password, a wrong code, a code used twice, a phone that guessed five times, and a phone removed while connected.
`flutter test test/mydesk_screens_test.dart` covers the screens in `flutter/lib/mydesk` and the app lock, on small phones, with text at 150%, and checks contrast, button size and screen reader names.

## Build here or on GitHub

`res/mingw/README.md` builds the Windows setup on Linux with the window in `src/ui/host.*`.
The GitHub workflow builds the Flutter version of the same window on Windows.

## Build

Actions > Build MyDesk installers > Run workflow. The files appear under Releases.
Until an `ANDROID_SIGNING_KEY` secret exists the APK carries a temporary key, so each new version needs an uninstall first and the phone must be approved again.

## Private server

On an Ubuntu server with Docker: `docker compose -f server/compose.yml up -d`.
Open TCP 21115-21117 and UDP 21116. Then set the repository variables `MYDESK_SERVER` (address) and
`MYDESK_SERVER_KEY` (contents of `data/id_ed25519.pub`) and build again.

## Commands on the computer (as administrator)

`--pair-phone`, `--unlock-security`, `--list-phones`, `--remove-phone CODE`, `--block-all-phones`
