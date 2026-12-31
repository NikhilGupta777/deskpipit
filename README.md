<p align="center"><img src="docs/images/icon.svg" width="96" alt=""></p>
<h1 align="center">MyDesk</h1>
<p align="center"><b>English</b> · <a href="README.hi.md">हिन्दी</a></p>
<p align="center">Control your own Windows computers from your own Android phones, and from nothing else.</p>

| | | | |
|:-:|:-:|:-:|:-:|
| ![Computers list on the phone](docs/images/phone-computers.png) | ![Typing the 6-digit code](docs/images/phone-code.png) | ![Security page on the phone](docs/images/phone-security.png) | ![Session bar on the phone](docs/images/phone-session.png) |

MyDesk is a changed version of [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5. RustDesk does the hard work of
sending the screen, sound, keyboard and files. MyDesk adds a strict lock around the sign-in and its own screens.
It is an independent project, not made or endorsed by the RustDesk team.

## What is different from RustDesk

- **Only approved phones.** Each phone proves itself with its own private key. A stranger with the right password is still refused.
- **Google Authenticator is required.** Each code works once.
- **Five wrong tries lock that phone out** for 15 minutes, whatever network it uses.
- **One direction.** The computer can only be controlled; the phone can only control.
- **Nothing hidden.** The computer lists every sign-in and refusal, and always shows a connected phone.
- **App lock** with fingerprint or screen lock. The app stays out of screenshots.

The rules, and what they cannot protect against, are in [docs/SECURITY-DESIGN.md](docs/SECURITY-DESIGN.md).

## Status: early

The core and the screens pass automatic tests. The Windows installer has not been confirmed on a real Windows computer,
and no independent expert has audited the code. Do not depend on it yet as your only way into a computer.

## Use it

1. **Computer:** open `MyDesk-windows-setup.exe`, press Install, set a password, then set up Google Authenticator.
2. **Phone:** install `MyDesk-android.apk` (64-bit ARM phones) and unlock it.
3. **Connect:** press **Approve a phone** on the computer. Within 5 minutes, press **+** on the phone and type the Computer ID, the password and the code.
4. **Check:** both must show the same phone code. If they differ, press Remove.

Every step, and what to do when something fails, is in the [guide](docs/GUIDE.md).

Until you run your own server, both apps meet through RustDesk's public server. It sees IDs and internet addresses, not
your screen, password or files. [docs/SERVER.md](docs/SERVER.md) explains how to run your own.

## Build it

See [docs/BUILD.md](docs/BUILD.md). Clone with the submodule:

```
git clone --recurse-submodules ADDRESS-OF-THIS-REPOSITORY
```

## Help

- Found a bug or want something? Open an issue.
- Found a way past the lock? Please report it privately: [SECURITY.md](SECURITY.md).
- Want to change the code? [CONTRIBUTING.md](CONTRIBUTING.md).

Use MyDesk only on computers that are yours or whose owner agreed.

## Licence

[GNU Affero General Public License v3](LICENCE), the same as RustDesk. You may use, change and share it, also for money.
If you give the program to others, or let them use a changed version over a network, you must offer them its source under
the same licence. Credits are in [NOTICE.txt](NOTICE.txt).
