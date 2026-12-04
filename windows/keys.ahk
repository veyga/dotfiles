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

; Left Ctrl+V vs Right Ctrl+V in Alacritty
;   Left Ctrl+V  -> Alacritty pastes the clipboard (binding in alacritty.toml).
;   Right Ctrl+V -> the program gets a raw Ctrl+V: visual block in vim/nvim,
;                   rectangle select in psmux copy mode.
; How: Alacritty can't tell left and right Ctrl apart, so this hotkey sends
; F13 (no physical F13 key exists) and alacritty.toml maps F13 to the Ctrl+V
; character (chars = "\u0016").
; Gotchas found while setting it up:
;   - "Right Ctrl" is the Copilot key, remapped in Windows settings. It holds
;     LWin+LShift(+F23) as well as RCtrl, so F13 reaches Alacritty as
;     Shift+Win+F13: alacritty.toml binds F13 with those modifiers too.
;   - Alacritty windows that are already open don't reload alacritty.toml
;     (it's symlinked), so test config changes in a new window.
;   - Alt+Shift+K (KeyHistory, above) shows what keys actually arrive.
#HotIf WinActive("ahk_exe alacritty.exe")
>^v::Send "{F13}"   ; Send lifts the held RCtrl for F13, then restores it
#HotIf

; F7 toggles the touchpad (external mice keep working).
; Ctrl+Win+F24 is Windows 11's built-in precision-touchpad toggle; the state
; it lands in is read back from the registry for the toast.
F7::
{
    Send "^#{F24}"
    Sleep 300
    key := "HKCU\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad\Status"
    try on := RegRead(key, "Enabled")
    catch
        on := -1
    TrayTip on = -1 ? "Touchpad toggled" : on ? "Touchpad ON" : "Touchpad OFF", "keys.ahk", "Mute"
    SetTimer HideTrayTip, -1000   ; Windows ignores toast duration; dismiss it ourselves
}

; Windows 10/11 only drop a toast early if the tray icon briefly disappears.
HideTrayTip() {
    TrayTip
    A_IconHidden := true
    Sleep 200
    A_IconHidden := false
}

; CommandPallete in powertoys launcher via Win+Space
#Space::Send "#!{Space}"

; Pressing Win alone no longer opens Start; Win+key combos still work
; You can still open Start with Ctrl+Esc, or with your new launcher.
~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"
