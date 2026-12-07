/* ============================================================
 *  win11-catppuccin-tui.exe - native launcher for menu.ps1
 *  Double-click it: Windows asks for administrator rights (UAC,
 *  from the embedded manifest), then menu.ps1 opens in this console.
 *  No C runtime: only kernel32 and user32, so the .exe is tiny.
 * ============================================================ */

typedef unsigned short wchar;
typedef unsigned long  DWORD;
typedef int            BOOL;
typedef void          *HANDLE;
typedef unsigned short WORD;

typedef struct {
    DWORD  cb;
    wchar *lpReserved, *lpDesktop, *lpTitle;
    DWORD  dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
    WORD   wShowWindow, cbReserved2;
    unsigned char *lpReserved2;
    HANDLE hStdInput, hStdOutput, hStdError;
} STARTUPINFOW;

typedef struct {
    HANDLE hProcess, hThread;
    DWORD  dwProcessId, dwThreadId;
} PROCESS_INFORMATION;

__declspec(dllimport) DWORD  __stdcall GetModuleFileNameW(HANDLE, wchar *, DWORD);
__declspec(dllimport) DWORD  __stdcall GetSystemDirectoryW(wchar *, DWORD);
__declspec(dllimport) DWORD  __stdcall GetFileAttributesW(const wchar *);
__declspec(dllimport) BOOL   __stdcall CreateProcessW(const wchar *, wchar *, void *, void *, BOOL, DWORD,
                                                      void *, const wchar *, STARTUPINFOW *, PROCESS_INFORMATION *);
__declspec(dllimport) DWORD  __stdcall WaitForSingleObject(HANDLE, DWORD);
__declspec(dllimport) BOOL   __stdcall GetExitCodeProcess(HANDLE, DWORD *);
__declspec(dllimport) BOOL   __stdcall CloseHandle(HANDLE);
__declspec(dllimport) void   __stdcall ExitProcess(unsigned int);
__declspec(dllimport) int    __stdcall MessageBoxW(HANDLE, const wchar *, const wchar *, unsigned int);

#define INVALID_FILE_ATTRIBUTES ((DWORD)-1)
#define INFINITE                0xFFFFFFFF
#define MB_ICONERROR            0x10
#define BUF                     1024

/* Static buffers: no big stack arrays, so no stack-probe helper is needed */
static wchar dir[BUF], menu[BUF], powershell[BUF], cmdline[BUF * 3];

/* The compiler may turn struct zeroing into a memset call; provide one */
void *memset(void *dst, int c, unsigned long long n) {
    unsigned char *p = (unsigned char *)dst;
    while (n--) *p++ = (unsigned char)c;
    return dst;
}

static int append(wchar *dst, int pos, const wchar *src) {
    while (*src && pos < BUF * 3 - 1) dst[pos++] = *src++;
    dst[pos] = 0;
    return pos;
}

static void fail(const wchar *msg) {
    MessageBoxW(0, msg, L"Catppuccin Mocha Rice", MB_ICONERROR);
    ExitProcess(1);
}

void entry(void) {
    /* Folder of this .exe */
    DWORD n = GetModuleFileNameW(0, dir, BUF);
    if (n == 0 || n >= BUF) fail(L"Could not find the folder of win11-catppuccin-tui.exe.");
    while (n > 0 && dir[n - 1] != L'\\') n--;
    dir[n] = 0;                                   /* keeps the trailing backslash */

    /* menu.ps1 must sit next to the .exe */
    append(menu, append(menu, 0, dir), L"menu.ps1");
    if (GetFileAttributesW(menu) == INVALID_FILE_ATTRIBUTES)
        fail(L"menu.ps1 was not found next to win11-catppuccin-tui.exe.\n\nKeep the .exe inside the rice folder.");

    /* Windows PowerShell 5.1 is always there (PowerShell 7 may be removed by the uninstaller) */
    n = GetSystemDirectoryW(powershell, BUF);
    if (n == 0 || n >= BUF - 64) fail(L"Could not find the Windows system folder.");
    append(powershell, n, L"\\WindowsPowerShell\\v1.0\\powershell.exe");

    /* "powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "menu.ps1" */
    int pos = 0;
    pos = append(cmdline, pos, L"\"");
    pos = append(cmdline, pos, powershell);
    pos = append(cmdline, pos, L"\" -NoProfile -ExecutionPolicy Bypass -File \"");
    pos = append(cmdline, pos, menu);
    pos = append(cmdline, pos, L"\"");

    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    memset(&si, 0, sizeof si);
    memset(&pi, 0, sizeof pi);
    si.cb = sizeof si;

    /* No new console: PowerShell runs inside this window */
    if (!CreateProcessW(powershell, cmdline, 0, 0, 0, 0, 0, dir, &si, &pi))
        fail(L"Could not start Windows PowerShell.");

    DWORD code = 0;
    WaitForSingleObject(pi.hProcess, INFINITE);
    GetExitCodeProcess(pi.hProcess, &code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    ExitProcess(code);
}
