#Requires AutoHotkey v2.0
#SingleInstance Force

!+r::Reload   ; Alt+Shift+R reloads this script

CapsLock::Esc
Esc::CapsLock

; Copilot key (sends LShift+LWin+F23) -> Right Ctrl
*<+<#F23::
{
    Send "{Blind}{LShift up}{LWin up}{RCtrl down}"
    KeyWait "F23"
    Send "{RCtrl up}"
}

; CommandPallete in powertoys launcher via Win+Space
#Space::Send "#!{Space}"

; Pressing Win alone no longer opens Start; Win+key combos still work
; You can still open Start with Ctrl+Esc, or with your new launcher.
~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"
