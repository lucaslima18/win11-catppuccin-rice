// ============================================================
//  win11-catppuccin-tui.exe - opens menu.ps1 in a PowerShell window.
//  The app.manifest asks Windows for administrator rights (UAC prompt),
//  so the install and uninstall scripts already run elevated.
//  Build it with build.ps1 (uses the C# compiler that ships with Windows).
//  Written in C# 5, the version that compiler understands.
// ============================================================

using System;
using System.Diagnostics;
using System.IO;

class Launcher
{
    static int Main()
    {
        string dir  = AppDomain.CurrentDomain.BaseDirectory;
        string menu = Path.Combine(dir, "menu.ps1");

        if (!File.Exists(menu))
        {
            Console.ForegroundColor = ConsoleColor.Red;
            Console.WriteLine("menu.ps1 not found next to win11-catppuccin-tui.exe:");
            Console.WriteLine("  " + menu);
            Console.ResetColor();
            Console.WriteLine("Keep the .exe inside the rice folder. Press any key to exit...");
            Console.ReadKey(true);
            return 1;
        }

        // Windows PowerShell 5.1 is always there; PowerShell 7 may be removed by the uninstaller
        string powershell = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.System),
            @"WindowsPowerShell\v1.0\powershell.exe");

        ProcessStartInfo psi = new ProcessStartInfo(
            powershell,
            "-NoProfile -ExecutionPolicy Bypass -File \"" + menu + "\"");
        psi.UseShellExecute  = false;   // run inside this same console window
        psi.WorkingDirectory = dir;

        using (Process process = Process.Start(psi))
        {
            process.WaitForExit();
            return process.ExitCode;
        }
    }
}
