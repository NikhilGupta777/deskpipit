# Contributing

1. For anything larger than a small fix, open an issue first so we agree on it.
2. Keep a change small and about one thing.
3. A change to the sign-in needs a test that tries to break it. See `over_the_wire` in `src/device_lock.rs`.
4. A new or changed screen goes into `flutter/test/mydesk_screens_test.dart`, which checks small phones, large text, contrast and button size.
5. Run the tests in [docs/BUILD.md](docs/BUILD.md) and say in the pull request what you ran and on which device.
6. Never commit keys, passwords or real computer IDs.

By sending a change you agree to publish it under AGPL-3.0, the licence of this project.

Be kind and stay on the subject. The maintainer may remove comments or people that make others unwelcome.

## Where things are

| Place | What |
|---|---|
| `src/device_lock.rs` | Approved phones, keys, one-time codes, lockout, history |
| `src/server/connection.rs` | The gate every sign-in passes |
| `src/ui/host.*` | The Windows window |
| `flutter/lib/mydesk/` | The Android screens |
| `res/mingw/` | Building the Windows program on Linux |

Everything else is RustDesk's. Leave it as close to the original as you can, so its security fixes stay easy to merge.
