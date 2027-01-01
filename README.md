<p align="center"><img src="docs/images/pipit.svg" width="78" alt="DeskPipit"></p>

<h1 align="center">DeskPipit • Android to Windows remote desktop</h1>

<p align="center">Pair a phone at your computer. Control your own Windows desktop from Android.</p>
<p align="center"><a href="https://github.com/NikhilGupta777/deskpipit/releases">Source releases</a> · <a href="https://nikhilgupta777.github.io/deskpipit/">Project site</a> · <a href="https://nikhilgupta777.github.io/deskpipit/watch/">Watch the guide</a> · <a href="docs/GUIDE.md">Setup</a> · <a href="README.hi.md">हिन्दी</a> · <a href="docs/SERVER.md">Self-hosting</a> · <a href="SECURITY.md">Security</a></p>

<p align="center"><a href="https://github.com/NikhilGupta777/deskpipit/actions/workflows/checks.yml"><img src="https://github.com/NikhilGupta777/deskpipit/actions/workflows/checks.yml/badge.svg" alt="Server policy and site checks"></a></p>

[![DeskPipit illustrated pairing walkthrough. Play the 40-second video](docs/media/deskpipit-pairing.png)](https://nikhilgupta777.github.io/deskpipit/watch/)

[Widescreen MP4](docs/media/deskpipit-pairing.mp4) · [Vertical MP4](docs/media/deskpipit-short.mp4) · [Text instructions](docs/GUIDE.md)

DeskPipit is an independent, open-source fork of [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5. Its Windows host accepts connections from enrolled phones. The Android controller uses Flutter and the connection logic uses Rust. The RustDesk team does not maintain or endorse this fork.

> [!IMPORTANT]
> **Early source preview.** The revised clients still need complete builds and supervised device tests. This repository has no verified installer release. Keep local access to your PC and use only devices you own or have permission to manage.

**Upgrading from MyDesk?** DeskPipit is the new public name. Existing Windows service names, Android package IDs, Authenticator entries, build variables and some preview images retain the earlier name for compatibility. No upgrade or data migration has been verified.

## Get the source

Choose the **DeskPipit source ZIP** under [Releases](https://github.com/NikhilGupta777/deskpipit/releases) for an offline code review. It includes the pinned common library source. GitHub’s automatic ZIP and tar archives omit the submodule. For development and all upstream tests, use the [recursive clone](#start-contributing).

| I want to… | Start here |
| --- | --- |
| Check what works and what still needs testing | [Release gates](.github/RELEASE.md) · [Developer handoff](docs/HANDOFF.md) |
| Build a Windows or Android client | [Build instructions](docs/BUILD.md) |
| Review how phone approval works | [Security model](docs/SECURITY-DESIGN.md) |
| Get help or suggest a change | [Issue forms](https://github.com/NikhilGupta777/deskpipit/issues/new/choose) |

## Pair a phone

1. **Windows** · Use a trusted test build. Install it, choose a unique password and set up Google Authenticator.
2. **Android** · Use an ARM64 phone with a screen lock. For [RustDesk public testing](https://github.com/rustdesk/rustdesk/wiki/Login-required-for-public-server), sign in under **Security → All settings → Account → Login** before opening enrollment. The private OSS configuration uses your own server.
3. **Pair** · On Windows select **Approve a phone**. Within five minutes, tap **+** on Android, enter the Computer ID, then supply the PC password and a fresh authenticator code.
4. **Verify immediately** · Compare **This phone’s code** with the full code under **Approved phones**. Enrollment happens before comparison. If they differ, disconnect the PC from the network, block all phones and reset credentials.

**“The connection is not allowed” on the public server?** Check the account on the controlling phone first. Public account login, the computer password and the authenticator code are three different steps. [Troubleshooting](docs/GUIDE.md)

## Screenshots

These are interface previews with example data. They illustrate the workflow and may differ from current source.

| Windows setup | Five-minute approval | Android computers |
| --- | --- | --- |
| ![Windows setup and password checklist](docs/images/windows-setup.png) | ![Windows phone approval timer](docs/images/windows-pairing.png) | ![Android computer list](docs/images/phone-computers.png) |
| **Authenticator** | **Phone security** | **Session controls** |
| ![Six-digit sign-in dialog](docs/images/phone-code.png) | ![App lock and phone verification code](docs/images/phone-security.png) | ![Touch, keyboard and disconnect controls](docs/images/phone-session.png) |

## Choose a server

| Mode | Intended use | Requirements |
| --- | --- | --- |
| RustDesk public server | Supervised demos | Controller account and public-server availability |
| Self-hosted RustDesk OSS | Private testing | Own ID server and relay, matching address and public key in both builds |
| Cloudflare One private route | Optional network isolation | Self-hosted server, private tunnel, enrolled devices and access policies |

[Deployment guide](docs/SERVER.md) · [Security model and limitations](docs/SECURITY-DESIGN.md) · [Build instructions](docs/BUILD.md)

## Start contributing

```sh
git clone --recurse-submodules https://github.com/NikhilGupta777/deskpipit.git
cd deskpipit
rustc --edition 2021 --test server_policy.rs -o policy-tests
./policy-tests
```

The standalone checks cover build configuration. The full Rust and Flutter tests require [native dependencies and bridge generation](docs/BUILD.md). GitHub source ZIPs omit submodule contents.

| Area | Entry point |
| --- | --- |
| Device approval and code reuse | [Device lock](src/device_lock.rs) |
| Session authorization | [Connection handler](src/server/connection.rs) |
| Android UI | [DeskPipit screens](flutter/lib/mydesk) |
| Windows UI | [Sciter](src/ui/host.tis) and [Flutter](flutter/lib/mydesk/host_page.dart) |
| Operations | [Private server template](server) |

Read the [community guidelines](CODE_OF_CONDUCT.md), [developer handoff](docs/HANDOFF.md) and [contributing guide](CONTRIBUTING.md). [Report a bug](https://github.com/NikhilGupta777/deskpipit/issues/new/choose) without IDs, passwords or codes. [Report vulnerabilities privately](https://github.com/NikhilGupta777/deskpipit/security/advisories/new).

## License and credits

[GNU AGPL v3](LICENCE) · [Notices and third-party components](NOTICE.txt) · [Changelog](CHANGELOG.md)

The Windows Sciter build loads a separately licensed proprietary runtime. The Flutter interface is a separate build path. See the notices before redistribution.
