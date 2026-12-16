/* A stand-in for CoCMainWin32.exe, for tests/run-start.ps1 (#106): a 32-bit program that imports DirectInput8Create
 * from dinput8.dll, as the game does, so the Ultimate ASI Loader in Engine\dinput8.dll loads Engine\scripts\*.asi
 * into it, and shows a window for 10 seconds, as dcotemod run waits for one. run-start-sigs.h (made by the test, from
 * the launcher's platforms\shared\game.json) holds the code patterns CoCHD.asi looks for, so it starts its fixes. */
#define DIRECTINPUT_VERSION 0x0800
#include <windows.h>
#include <dinput.h>
#include "run-start-sigs.h"

#pragma comment(lib, "dinput8.lib")
#pragma comment(lib, "user32.lib")

static const GUID iid_input8 = {0xBF798030, 0x483A, 0x4DA2, {0xAA, 0x99, 0x5D, 0x64, 0xED, 0x36, 0x97, 0x00}};
volatile const unsigned char *keep_sigs = stub_sigs;

int WINAPI WinMain(HINSTANCE inst, HINSTANCE prev, LPSTR cmd, int show)
{
    STARTUPINFOA si;
    HWND w;
    DWORD until;
    MSG msg;
    (void)prev;
    (void)cmd;
    (void)show;
    GetStartupInfoA(&si);
    if (si.cb == 1) {   /* never: keeps the import of DirectInput8Create */
        void *di = NULL;
        DirectInput8Create(inst, DIRECTINPUT_VERSION, &iid_input8, &di, NULL);
    }
    w = CreateWindowA("STATIC", "Call of Cthulhu stand-in", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 0, 0, 320, 200,
                      NULL, NULL, inst, NULL);
    until = GetTickCount() + 10000 + keep_sigs[0] * 0;
    while ((int)(until - GetTickCount()) > 0) {
        while (PeekMessageA(&msg, NULL, 0, 0, PM_REMOVE))
            DispatchMessageA(&msg);
        Sleep(20);
    }
    DestroyWindow(w);
    return 0;
}
