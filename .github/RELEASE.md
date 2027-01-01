# DeskPipit release process

## Public source preview

A preview is for review and development. It contains source, example screens, guides and checks. Do not attach application installers or private deployment files to a source preview.

1. Start from a clean recursive checkout on the default branch. Verify `git submodule status` and the source revision. Run the checks below. Document any unrun tests in the release notes.
2. Generate the source package from committed objects with `python .github/package_source.py v0.1.0-preview.1 ../release`. Choose an unused preview name and an output directory outside the checkout.
3. Verify the SHA-256 and test extraction. Check that the archive contains the root manifest, license, notices, both guides and the pinned common library. It excludes the dependency's upstream integration tests and TLS fixtures. A recursive checkout is required to run all upstream tests.
4. In GitHub Releases, target the exact commit used for packaging. Mark the release as a **pre-release**. Attach the source ZIP and its checksum, state the compatibility limits and list verification results. Download the published files again and compare their hashes.

## Checks before review

Run these at the root with Python 3.10+, Rust and Docker Compose v2. The Compose check does not start a service. On Windows append `.exe` to the test executable if needed.

```sh
python .github/check_repo.py
python .github/check_site.py
python server/prepare.py 10.77.14.9
rustc --edition 2021 --test server_policy.rs -o policy-tests
./policy-tests
cargo metadata --locked --no-deps --format-version 1
```

Run actionlint on the workflow files. See [native build requirements](../docs/BUILD.md) and the [device test matrix](../docs/HANDOFF.md) for the rest. A passing repository check never substitutes for an actual device test.

## Gates before distributing installers

- Review outstanding dependency advisories for each platform and build tool. Run the full Rust, Flutter and device tests against one commit.
- Test the first enrollment on the intended phone, refusal of another phone, expiry, revocation, restart, interrupted network access and reconnection. Keep another way to access the PC.
- Protect the Android signing environment with a trusted reviewer. Verify the previous signing identity on upgrades. Sign and verify Windows binaries separately. A private server address embedded in a build can be read by its recipients.
- Test clean install, update and rollback on spare devices. Document how to revoke access and where to obtain the corresponding source.
- Publish only approved files with signed checksums, known limitations and the verified source revision.
