// What windows.cc needs and mingw-w64's headers leave out. Force-included by build.rs when
// MyDesk is cross-compiled; MSVC builds never see it.
#pragma once
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#include <windows.h>
#include <wtsapi32.h>
// The SDK's min and max are macros that accept mixed integer types.
template <class A, class B>
constexpr auto min(A a, B b) -> decltype(a + b) { return a < b ? a : b; }
template <class A, class B>
constexpr auto max(A a, B b) -> decltype(a + b) { return a < b ? b : a; }

#ifndef WTS_SESSIONSTATE_UNKNOWN
#define WTS_SESSIONSTATE_UNKNOWN 0xFFFFFFFF
#define WTS_SESSIONSTATE_LOCK 0x00000000
#define WTS_SESSIONSTATE_UNLOCK 0x00000001
// Values and layout from the Windows SDK's documentation of WTS_INFO_CLASS and WTSINFOEXW.
#define WTSSessionInfoEx ((WTS_INFO_CLASS)25)
typedef struct {
  ULONG SessionId;
  WTS_CONNECTSTATE_CLASS SessionState;
  LONG SessionFlags;
  WCHAR WinStationName[33];
  WCHAR UserName[21];
  WCHAR DomainName[18];
  LARGE_INTEGER LogonTime;
  LARGE_INTEGER ConnectTime;
  LARGE_INTEGER DisconnectTime;
  LARGE_INTEGER LastInputTime;
  LARGE_INTEGER CurrentTime;
  DWORD IncomingBytes;
  DWORD OutgoingBytes;
  DWORD IncomingFrames;
  DWORD OutgoingFrames;
  DWORD IncomingCompressedBytes;
  DWORD OutgoingCompressedBytes;
} WTSINFOEX_LEVEL1_W;
typedef union {
  WTSINFOEX_LEVEL1_W WTSInfoExLevel1;
} WTSINFOEX_LEVEL_W;
typedef struct {
  DWORD Level;
  WTSINFOEX_LEVEL_W Data;
} WTSINFOEXW, *PWTSINFOEXW;
#endif
