# Build and test

The public name is DeskPipit. Keep the existing MYDESK_* environment variables and the internal MyDesk executable name for compatibility. See [the handoff](HANDOFF.md).

## Tests

```
cargo test --lib -- --test-threads=1
cd flutter && flutter test test/
```

`cargo test --lib device_lock` attacks the sign-in over a real local connection: no encryption, no key, an unknown phone,
a copied public key, a recorded proof, a wrong password, a wrong code, a code used twice, five wrong guesses, and a phone
removed while connected.

The Flutter tests need the generated bridge first; the commands are in `.github/workflows/bridge.yml`.

## Windows

[res/mingw/README.md](../res/mingw/README.md) builds the setup file on Linux. The original test file used this path. The GitHub workflow uses Flutter for Windows.

## Android

Install Android NDK r28c, Flutter 3.24.5 and `cargo-ndk` 3.1.2, build the vcpkg libraries for `arm64-android`, then:

```
cargo ndk --platform 23 --target aarch64-linux-android build --locked --release --lib --features flutter,hwcodec
```

Copy `target/aarch64-linux-android/release/liblibrustdesk.so` to
`flutter/android/app/src/main/jniLibs/arm64-v8a/librustdesk.so`, add `libc++_shared.so` from the NDK, and run
`flutter build apk --release --target-platform android-arm64 --split-per-abi` in `flutter`.
Sign it with your own key. An app signed with another key cannot update an installed one.

## Link to the source

Set `MYDESK_SOURCE_URL` to the address of your repository when you build, and both apps link to it. The GitHub build sets
it by itself. If you give out a changed version, its link must lead to the changed source.

## GitHub

Actions, **Build DeskPipit installers**, Run workflow. This builds the Android app and the Flutter version of the Windows
program and has not been run yet, so expect to fix something the first time.

The revised workflow requires both private-server variables from [SERVER.md](SERVER.md). It saves Actions artifacts without publishing a release. Windows builds are unsigned. To produce an Android artifact add the secrets `ANDROID_SIGNING_KEY` (the `.jks` file in base64), `ANDROID_ALIAS`,
`ANDROID_KEY_STORE_PASSWORD` and `ANDROID_KEY_PASSWORD`.

## Commands on the computer, as administrator

`--pair-phone`, `--unlock-security`, `--list-phones`, `--remove-phone CODE`, `--block-all-phones`
