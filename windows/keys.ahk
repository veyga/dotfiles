#Requires AutoHotkey v2.0
#SingleInstance Force

!+r::Reload   ; Alt+Shift+R reloads this script
!+k::KeyHistory   ; Alt+Shift+K shows recent keys (debug remaps; F5 refreshes)

CapsLock::Esc
Esc::CapsLock

; you can set copilot to right control via settings
; Copilot key (sends LShift+LWin+F23) -> Right Ctrl
; Wildcard (no <+<# requirement) so auto-repeats still match after Shift/Win
; are released; otherwise they leak through and trigger Copilot hold-to-talk.
;*F23::Send "{Blind}{LShift up}{LWin up}{RCtrl down}"
;*F23 up::Send "{Blind}{RCtrl up}"

; Ctrl+Alt+L locks the computer.
; Win+L is freed via the DisableLockWorkstation policy, but that policy blocks
; ALL locking, so briefly lift it, lock, then put it back.
^!l::
{
    key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System"
    RegWrite 0, "REG_DWORD", key, "DisableLockWorkstation"
    DllCall("LockWorkStation")
    Sleep 1000
    RegWrite 1, "REG_DWORD", key, "DisableLockWorkstation"
}

; Win+N: new window of the focused app, like Cmd+N on macOS. Taking it here
; also stops Win+N opening notifications (NoWinKeys doesn't cover that one).
; Most apps (Chrome, Explorer, ...) open a new window on Ctrl+N; terminals need
; Ctrl+N for the shell/nvim, so they get a fresh process instead.
#n::
{
    exe := ""
    try exe := StrLower(WinGetProcessName("A"))
    switch exe {
        case "alacritty.exe": Run "alacritty", EnvGet("USERPROFILE")
        default: Send "^n"
    }
}

; Alacritty: Left Ctrl+V pastes (alacritty.toml), Right Ctrl+V reaches the
; program as a raw Ctrl+V (vim visual block). Alacritty can't tell the two
; Ctrls apart, so send F13 instead; alacritty.toml maps F13 to Ctrl+V (0x16).
#HotIf WinActive("ahk_exe alacritty.exe")
>^v::Send "{F13}"   ; Send lifts the held RCtrl for F13, then restores it
#HotIf

; CommandPallete in powertoys launcher via Win+Space
#Space::Send "#!{Space}"

; Pressing Win alone no longer opens Start; Win+key combos still work
; You can still open Start with Ctrl+Esc, or with your new launcher.
~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"
