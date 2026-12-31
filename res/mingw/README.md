# Building the Windows setup on Linux

This is how `MyDesk-windows-setup.exe` was made (Ubuntu 24.04, Rust 1.100.1, mingw-w64 posix, libclang 15).

1. `rustup target add x86_64-pc-windows-gnu`; install `mingw-w64 libclang-15-dev libsodium-dev`.
2. vcpkg, manifest `res/mingw/vcpkg.json`, triplet `x64-mingw-static`, overlay ports `res/vcpkg`; link the result as `installed/x64-windows-static`.
3. Make a folder `L` with: `libsas.a` (`dlltool -d sas.def`), `mu.o` (from `mu.cpp`, taken from the machine-uid crate), `app.o` (`windres app.rc`, run in this folder), `libWtsApi32.a` and `libNewdev.a` (links to the lower-case names), `libstdc++.a` and `libwinpthread.a`.
4. libsodium: a folder with the crate's `mingw/win64/libsodium.a` as `libsodium.dll.a` and the Linux `libsodium.so`; set `SODIUM_SHARED=1` and `SODIUM_LIB_DIR`.
5. `RUSTFLAGS` for the target: `-L native=L -Ctarget-feature=+crt-static`, link args `mu.o` (and `app.o` for the two programs, through `cargo rustc`), `-luuid -lwindowscodecs -lstdc++ -lwinpthread`.
6. `python3 res/inline-sciter.py`, then `CARGO_PROFILE_RELEASE_LTO=off cargo build --release --bin rustdesk --features inline --target x86_64-pc-windows-gnu`.
7. Put it in a folder as `MyDesk.exe` with `sciter.dll` (sciter-sdk, `bin.win/x64`) and run `libs/portable/generate.py -f FOLDER -o . -e FOLDER/MyDesk.exe -t x86_64-pc-windows-gnu`.
