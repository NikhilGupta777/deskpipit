# Developer handoff

## First milestone

Build and test a Windows x64 host and Android ARM64 controller from the same source commit. Start on spare devices. Record the commit, tool versions, OS versions and test results. Keep credentials, real IDs and signing material out of issues and logs.

1. Clone recursively. Verify the pinned submodule with `git submodule status`. Follow [BUILD.md](BUILD.md) for the native dependencies and generated Flutter bridge.
2. Run the standalone configuration tests in the README, then the full Rust and Flutter suites. Record failures separately from skipped checks. The standalone tests do not exercise the network or the installed apps.
3. Compare public login and private OSS behavior. A public account is required for public testing. The private workflow requires both server variables. Test an expired session, canceled login, incomplete configuration and a mismatched server key.
4. Confirm the host grants one enrollment per approval window. Check timeout, revocation while connected, computer locking on disconnect, service restart and rejected reconnection after removal.
5. Verify permissions on a fresh installation and after an upgrade. Validate the private deployment against [SERVER.md](SERVER.md). Confirm that new connections fail when the private route is unavailable.

## Work before a production release

- Require explicit local confirmation of a matching phone code before granting the first session.
- Review key storage on Android and service restart behavior for attempt counters and recently used codes.
- Run dependency review and check upstream fixes. Verify hashes of downloaded build dependencies and review signing jobs before supplying secrets.
- Sign Windows packages. Verify Android update compatibility and publish signed checksums with the exact source tag. Keep a rollback path and test recovery with local console access.
- Update the English and Hindi guides, screenshots and video whenever the flow changes.

## Evidence to attach

A pull request should include a redacted test matrix, reproduction steps for failures, and links to relevant build logs. Use synthetic IDs and sample data in images. Send security findings through [private reporting](https://github.com/NikhilGupta777/deskpipit/security/advisories/new). Never attach a real authenticator QR code, backup code or keystore.
