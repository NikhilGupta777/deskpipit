# DeskPipit guide

[हिन्दी](GUIDE.hi.md)

You need a Windows 10 or 11 computer, a 64-bit Android phone, and the Google Authenticator app.

## 1. The computer

1. Use a trusted test build of `DeskPipit-windows-setup.exe`. Verify the publisher and origin before running. No production installer is published here. The original MyDesk service and Authenticator names are retained for compatibility.
2. Press **Install** and say Yes to Windows.
3. Beside **Set a password** press **Set**. Use 12 or more characters that you use nowhere else.
4. Beside **Google Authenticator** press **Set up**. Scan the picture with Google Authenticator and type the 6 digits.

The large number at the top is the **Computer ID**. Keep it private. The public RustDesk test server requires a separate sign-in on the phone.

## 2. The phone

1. Open `DeskPipit-android.apk`. Android asks once whether you allow installing from that app.
2. Open DeskPipit and unlock it with your fingerprint or screen lock.

## Sign in before pairing

On the public server, open **Security → All settings → Account → Login** on Android. Choose Google, Microsoft or GitHub in the provider list, complete sign-in in the browser, and return to DeskPipit. The updated source also offers sign-in from Computers. Confirm that Account shows Logout. Never type your PC password into the provider login. If the account is stale, log out and back in. If the server still refuses the connection, stop and verify the server settings on both devices. Do not keep guessing the PC password.

[Public server policy](https://github.com/rustdesk/rustdesk/wiki/Login-required-for-public-server). Use public infrastructure only for testing. A [private OSS build](SERVER.md) uses its own server and skips the public account step. Keep your Android PIN or biometrics enabled.

## 3. Connect them, the first time

1. On the computer press **Approve a phone** and say Yes. It stays open for 5 minutes and lets one phone in.
2. On the phone press **+**, type the Computer ID and press **Connect**.
3. Type the password, then the code from Google Authenticator.
4. The computer now shows the phone with a code such as `9F2C-11A0-4BD7-E583`. The phone shows its own under **Security**. Compare the entire code immediately. Approval has already happened. If they differ, disconnect the PC from the network, block all phones, change the password and reset Authenticator.

Do this again for each phone and each computer. A computer takes up to 5 phones.

After that, open DeskPipit, press **Connect** and type the code.

## During a session

- **Mouse** or **Touch** changes how your finger moves the pointer.
- **Keyboard** opens the phone's keyboard. The keys above it send Esc, Tab, Win and Ctrl+Alt+Del.
- **Display** sets picture quality and screen. **More** has the other actions.
- The red cross disconnects. The computer then locks itself.

Terminal and camera are off until you turn them on at the computer under **What phones may do**.

## When something goes wrong

| The phone says | Do this |
|---|---|
| This phone is not approved yet | Press **Approve a phone** on the computer and try again within 5 minutes |
| Locked for 15 minutes | There were five wrong tries. If it was not you, press **Remove** on the computer |
| That code did not work | Each code works once. Wait for the next one. Check that both clocks set themselves automatically |
| The computer is offline | Check that it is on, awake and has internet |
| No computer has this ID | Compare the ID with the one on the computer |
| Stopped to keep you safe | The computer could not prove itself. Try another network and do not sign in if it keeps happening |

**Wake** works only when the phone is on the same network and the computer allows Wake-on-LAN.

## If you lose a phone

On the computer press **Remove** beside it, or **Block all**. Change the password. If Google Authenticator was on that phone, press **Reset** and set it up on the new one.

## Is someone else trying?

The Sciter host shows up to 30 groups of recent sign-ins and refusals. Similar refusals can be combined.
