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

Run **Actions → Build DeskPipit installers → Run workflow**. Leave packaging unchecked for a public test build. This mode ignores repository server variables, does not sign APKs and does not upload installers. A build may still upload intermediate files for the jobs that use them. The complete workflow has not yet passed an end-to-end hosted run.

**Private packaging** requires a separate private repository on its default branch. Add the server variables from [SERVER.md](SERVER.md). Set up the **android-signing** environment with a trusted reviewer and the environment secrets `ANDROID_SIGNING_KEY` (base64 .jks), `ANDROID_ALIAS`, `ANDROID_KEY_STORE_PASSWORD` and `ANDROID_KEY_PASSWORD`. Only the signing job reads them. It uses a fresh runner after the native build jobs finish. Do not put private server settings or keys into the public repository. Verify the source URL is accessible to recipients before distributing a build.

The workflow produces Actions artifacts. Windows builds are unsigned. See the [release checklist](../.github/RELEASE.md) before sharing anything.

## Commands on the computer, as administrator

`--pair-phone`, `--unlock-security`, `--list-phones`, `--remove-phone CODE`, `--block-all-phones`
