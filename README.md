# Roundabout Lane Connector stutter fix for Cities: Skylines II

This community patch stops a repeated compatibility check in Roundabout Lane Connector 1.0.1 that can freeze the game every second or two, even at the title menu. It has been tested on Windows with Cities: Skylines II 1.7.0f1 and Traffic 0.2.14. The script needs the original DLL from [Roundabout Lane Connector on Paradox Mods](https://mods.paradoxplaza.com/mods/163421/Windows).

## Apply or restore the patch

1. Save and quit Cities: Skylines II to the desktop.
2. Download this repository as a ZIP, extract it, and open PowerShell in the extracted folder.
3. Run `.\RoundaboutRetryFix.ps1`.
4. Launch the game with Roundabout Lane Connector and Traffic enabled.

If Windows PowerShell blocks the script, review the source and unblock this file with `Unblock-File -LiteralPath .\RoundaboutRetryFix.ps1`. If the session reports a `Restricted` execution policy, `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned` opens a session with a process-scoped policy. [PowerShell execution policies](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies)

The script checks the exact DLL build and keeps the verified original next to it as `RoundaboutLaneConnector.dll.retry-fix.bak`. Run `.\RoundaboutRetryFix.ps1 -Restore` with the game closed to restore that backup. Use `-WhatIf` to preview the change or `-DllPath` if your installed `RoundaboutLaneConnector.dll` is in another directory. The default location targets Paradox Mods package `163421_2`.

Paradox Mods may replace the patched file when it updates or repairs the download. The patch accepts only the tested build. The compatibility guard still applies, so the custom lane editor still requires a supported version of Traffic. [Published compatibility requirements](https://mods.paradoxplaza.com/mods/163421/Windows)

## What changed

In `PatchWatchSystem.OnUpdate`, the periodic retry could skip the existing `ShouldRetry` check after the hook had rejected an unsupported Traffic version. The patch changes one branch operand so the periodic attempt respects `ShouldRetry`. The patch keeps the existing settings-change and manual reapply paths.

The repeated `compatibility guard` warning stopped after the patch. In a 22-second PresentMon capture with a city running at 2× speed, the follow-up had zero frame gaps of 100 ms or longer. The before capture had 18. The follow-up city playset also used a rebuilt Transit Planner and had Traffic Lights Enhancement disabled. A separate title-menu check of the retry fix also recorded zero gaps of 100 ms or longer over 20 seconds.

Roundabout Lane Connector is by **philous**. This repository contains the patcher source and instructions under the MIT license.
