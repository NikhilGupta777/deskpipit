# Changelog

## v0.1.0-preview.1 • DeskPipit source preview

The tag identifies the DeskPipit source snapshot. The inherited RustDesk client version remains 1.5.5.

- Separate Android signing from compilation, check the branch before packaging and enforce the workspace lockfile layout.
- Add issue forms, repository checks, Dependabot updates and a source archive with the pinned common library.

- Adopt the DeskPipit name for project pages, documentation and visible app labels. Preserve existing device and service identifiers.
- Add public account guidance, safer sign-in error handling, Android screen lock checks and Windows approval feedback.
- Add private server configuration checks, constrained Docker port bindings and a manual build workflow with private artifacts.
- Add illustrated setup videos and guides in English and Hindi.

## 1.5.5-mydesk.1

Original test version, based on RustDesk 1.5.5.

- Phones are approved by their own key, for 5 minutes at a time, by an administrator at the computer.
- Google Authenticator is required and each code works once.
- Five wrong tries lock a phone out for 15 minutes.
- Changing the password or the code needs administrator permission.
- History of sign-ins and refusals on the computer.
- New Android screens with app lock, connection steps, plain advice for connection errors, dark mode and large text.
- New Windows window with numbered setup.
- Tunnels, direct IP access, WebRTC, WebSocket, server sync and automatic updates are off.
- Libraries updated for known security problems.
