#Requires AutoHotkey v2.0
#SingleInstance Off
#Include %A_LineFile%\..\..\..\core\OneOnly.ahk
#NoTrayIcon
SetControlDelay -1
SetWinDelay -1
SetMouseDelay -1
SetKeyDelay -1
ListLines 0
ProcessSetPriority "High"
KeyHistory 0
SendMode "Event"
SetTitleMatchMode 1
global toggle := false, host := A_Args.Length ? Integer(A_Args[1]) : 0
if !DllCall("IsWindow", "ptr", host)
    ExitApp
SetTimer () => DllCall("IsWindow", "ptr", host) ? 0 : ExitApp(), 500
OnMessage(0x8093, (*) => ExitApp())
DllCall("PostMessage", "ptr", host, "uint", 0x8097, "ptr", A_ScriptHwnd, "ptr", 0)

MButton:: {
    global toggle := !toggle
    ToolTip "AutoClicker: " (toggle ? "ACTIVE" : "OFF")
    SetTimer () => ToolTip(), -900
}

#HotIf WinActive("Roblox") && toggle
~*LButton:: {
    KeyWait "LButton", "T0.1"
    while toggle && GetKeyState("LButton", "P") {
        Click
        Sleep 1
    }
}
#HotIf
