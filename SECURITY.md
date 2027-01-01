# Reporting a security problem

Please do not open a public issue for a way past the lock.

On GitHub, open the **Security** tab of this repository and press **Report a vulnerability**. Use [private vulnerability reporting](https://github.com/NikhilGupta777/deskpipit/security/advisories/new).

Tell us what an attacker needs, the steps, and what they get. A test against your own computer is enough; never try it on
someone else's.

This project is in source preview. Report issues against the latest main branch. A problem in code that DeskPipit shares with RustDesk should also go to
[RustDesk](https://github.com/rustdesk/rustdesk/security).

The design and its known limits are in [docs/SECURITY-DESIGN.md](docs/SECURITY-DESIGN.md).

## Dependency review for the first source preview

The Cargo workspace uses the root `Cargo.lock`. The portable packer and virtual display library are members of that workspace. Their historical standalone lockfiles do not determine what Cargo builds here.

| Package | Open advisory | Next review step |
| --- | --- | --- |
| users | [Group listing](https://github.com/advisories/GHSA-m65q-v92h-cm7q) and [unaligned read](https://github.com/advisories/GHSA-jcr6-4frq-9gjj) | Migrate both Linux dependencies in the base crate and the pinned common library together. Test user and group behavior on Linux. |
| glib | [Variant iterator](https://github.com/advisories/GHSA-wrw7-89jp-8q8g) | Review the GTK dependency chain before upgrading. |
| time | [Process environment](https://github.com/advisories/GHSA-wcg3-cvx6-7396) | Identify consumers of the legacy 0.1 line and upgrade their parent dependencies. |
| atty | [Alignment](https://github.com/advisories/GHSA-g98v-hv3f-hcfr) | Replace or upgrade the parent packages using this legacy terminal library. |
| rpassword | [Interrupted input](https://github.com/advisories/GHSA-2p6r-x3vv-xqm2) | Check terminal password entry across supported platforms after upgrading the parent. |

This list reflects the initial preview review. Use `cargo audit` on the current revision and inspect the target-specific dependency tree before deciding whether an installer is affected. Report sensitive findings privately.
