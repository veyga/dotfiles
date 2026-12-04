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

; --- locking, with Win+L kept free --------------------------------------------
; Win+L is freed via the DisableLockWorkstation policy, but that policy blocks
; ALL locking: Ctrl+Alt+L, and also sleep/lid/power button, where Windows
; signs you out instead of locking (closing every window). So the policy is
; lifted only around those moments.

; allow-lock-toggle.ps1 grants only QueryValues+SetValue on the key. RegWrite
; asks for more (KEY_WRITE) and gets "access denied", so open it with
; KEY_SET_VALUE alone.
SetLockingAllowed(allowed) {
    hKey := 0
    ; -2147483647 = HKEY_CURRENT_USER (0x80000001, sign-extended for 64-bit)
    if DllCall("advapi32\RegOpenKeyExW", "Ptr", -2147483647
            , "Str", "Software\Microsoft\Windows\CurrentVersion\Policies\System"
            , "UInt", 0, "UInt", 0x0002, "Ptr*", &hKey) != 0
        return false
    val := Buffer(4)
    NumPut("UInt", allowed ? 0 : 1, val)
    r := DllCall("advapi32\RegSetValueExW", "Ptr", hKey, "Str", "DisableLockWorkstation"
            , "UInt", 0, "UInt", 4, "Ptr", val, "UInt", 4)
    DllCall("advapi32\RegCloseKey", "Ptr", hKey)
    return r = 0
}

; Ctrl+Alt+L locks the computer: lift the policy, lock, put it back.
^!l::
{
    if !SetLockingAllowed(true) {
        TrayTip "Can't change DisableLockWorkstation: run allow-lock-toggle.ps1", "keys.ahk"
        return
    }
    DllCall("LockWorkStation")
    Sleep 1000
    SetLockingAllowed(false)
}

; Sleep/lid/power button: allow locking when the screen turns off or the
; machine suspends, so Windows locks instead of signing out; block it again
; when the screen comes back on (by then the session is already locked).
SetLockingAllowed(false)   ; in case the script last exited with it allowed
displayGuid := Buffer(16)
DllCall("ole32\CLSIDFromString", "Str", "{6FE69556-704A-47A0-8F24-C28D936FDA47}", "Ptr", displayGuid) ; GUID_CONSOLE_DISPLAY_STATE
DllCall("RegisterPowerSettingNotification", "Ptr", A_ScriptHwnd, "Ptr", displayGuid, "UInt", 0, "Ptr")
OnMessage(0x218, OnPowerBroadcast)   ; WM_POWERBROADCAST

OnPowerBroadcast(wParam, lParam, *) {
    if wParam = 0x4                  ; PBT_APMSUSPEND
        SetLockingAllowed(true)
    else if wParam = 0x8013 {        ; PBT_POWERSETTINGCHANGE: display state
        state := NumGet(lParam, 20, "UInt")   ; 0 off, 1 on, 2 dimmed
        if state = 0
            SetLockingAllowed(true)
        else if state = 1
            SetLockingAllowed(false)
    }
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
