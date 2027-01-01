# How DeskPipit keeps strangers out

## What must be true before a session starts

1. The connection is encrypted and the computer's identity is verified. Upstream continues without this; DeskPipit stops.
2. The phone signs a fresh 32-character challenge with its own private key, and that key is approved or the administrator has opened a five-minute enrollment window. In that window the first eligible phone completing the remaining checks is enrolled before the displayed code can be compared.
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
- The Sciter host retains 30 groups of sign-ins and refusals. Repeated refusals can be merged and counts can lag. A connected phone is always shown and its window cannot be hidden.
- The phone is signed out after 30 idle minutes, and the computer locks when it disconnects.
- WebRTC, WebSocket and the management-server sync of RustDesk are off: less code that a stranger can reach.
- The approved list belongs to the installed copy only. A copy run from another folder cannot make its own.
- Other apps cannot draw over DeskPipit on the phone (Android 12 and later; taps under an overlay are ignored on older versions).
- Terminal and camera are off until turned on. Tunnels, direct IP access and automatic updates are locked off.
- With App lock enabled, the Android app requires a fingerprint or screen lock at start and after 30 seconds away, and is kept out of screenshots and the recent apps list.
- Clipboard sharing is off on the phone until turned on.

## What it cannot protect against

- Someone with administrator rights on the computer already controls that computer and can change any program on it.
- Someone holding an unlocked, approved phone still needs the password and the code. If both are saved on that phone, only the phone's lock protects them. Remove a lost phone from the list at once.
- The phone's private key is a file inside the app's own storage, not in the Android Keystore. Someone who can root the phone can copy it, and then still needs the password and the code.
- With the public RustDesk server, that server sees the ID and address of the computer and the phone, not the screen, password or files. A private server transfers that metadata to its operator. A network provider can still observe traffic metadata.
- The root Cargo lockfile still contains dependencies flagged in the [GitHub Advisory Database](https://github.com/advisories). Review the [dependency notes](../SECURITY.md) and run a fresh audit before release. A lockfile includes build tools and dependencies for other targets. It cannot establish which paths run in a particular binary.
- Lockout counters and recently used codes are held in process memory. Restarting the service resets this state.
- Updates are manual, so security fixes from RustDesk must be merged and built.
