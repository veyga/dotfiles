# Writes komorebi.bar.json (gitignored) from komorebi.bar.base.json (tracked),
# so the on/off state below never shows up in git. Edit the base file; the
# change reaches the bar within $Interval seconds.
#
# Keeps the Bluetooth button in komorebi.bar.json in step with Bluetooth:
#   off        grey glyph
#   on         grey glyph with a pink question mark, nothing connected
#   connected  accent pink glyph
#
# komorebi-bar can't colour one Applications button by state, so this draws
# the glyph into PNGs and points the button's "icon" at one of them. The bar
# reloads its config when the file changes, and this only writes it when the
# state changes. (The bar caches images by path, hence one file per state
# rather than one redrawn file.) Delete icons/bluetooth-*.png to redraw them.
#
# Runs under Windows PowerShell 5.1, not pwsh: the radio's on/off state comes
# from WinRT (Windows.Devices.Radios), which pwsh 7 can't load.
# Started at login by setup-komorebi.ps1; a second copy exits straight away.
#   powershell.exe -NoProfile -WindowStyle Hidden -File bluetooth.ps1

param([int]$Interval = 5)

$mutex = [Threading.Mutex]::new($false, 'Local\komorebi-bar-bluetooth')
if (-not $mutex.WaitOne(0)) { return }

$dir = if ($env:KOMOREBI_CONFIG_HOME) { $env:KOMOREBI_CONFIG_HOME } else { $PSScriptRoot }
$base = Join-Path $dir 'komorebi.bar.base.json'
$bar = Join-Path $dir 'komorebi.bar.json'
$icons = Join-Path $dir 'icons'

# Colours from komorebi.bar.json's theme: base_0e (the accent) and base_04.
$pink = '#de1fcf'; $grey = '#9aa1ad'
$states = @{
    off       = @{ colour = $grey; mark = $null }
    on        = @{ colour = $grey; mark = $pink }
    connected = @{ colour = $pink; mark = $null }
}

function New-GlyphIcon([string]$path, [string]$colour, [string]$mark) {
    Add-Type -AssemblyName System.Drawing
    $font = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\DejaVuSansMNerdFont-Regular.ttf"
    if (-not (Test-Path $font)) { $font = "$env:WINDIR\Fonts\DejaVuSansMNerdFont-Regular.ttf" }
    $fonts = [Drawing.Text.PrivateFontCollection]::new()
    $fonts.AddFontFile($font)

    $size = 64
    $bmp = [Drawing.Bitmap]::new($size, $size)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([Drawing.Color]::Transparent)
    $f = [Drawing.Font]::new($fonts.Families[0], $size * 0.8, [Drawing.GraphicsUnit]::Pixel)
    $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($colour))
    $format = [Drawing.StringFormat]::new()
    $format.Alignment = $format.LineAlignment = [Drawing.StringAlignment]::Center
    $g.DrawString([char]::ConvertFromUtf32(0xF00AF), $f, $brush,   # nf-md-bluetooth
        [Drawing.RectangleF]::new(0, 0, $size, $size), $format)
    if ($mark) {
        # A bold question mark over the glyph's lower right.
        $q = [Drawing.Font]::new('Segoe UI', $size * 0.75, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
        $qBrush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($mark))
        $g.DrawString('?', $q, $qBrush,
            [Drawing.RectangleF]::new($size * 0.35, $size * 0.15, $size * 0.65, $size * 0.85), $format)
        $q.Dispose(); $qBrush.Dispose()
    }
    $bmp.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose(); $f.Dispose(); $brush.Dispose(); $fonts.Dispose()
}

New-Item -ItemType Directory -Force $icons | Out-Null
foreach ($name in $states.Keys) {
    $png = Join-Path $icons "bluetooth-$name.png"
    if (-not (Test-Path $png)) { New-GlyphIcon $png $states[$name].colour $states[$name].mark }
}

# The Bluetooth radio, through WinRT; $null if there is no adapter. Its State
# stays current, so this is looked up once.
function Get-BluetoothRadio {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Devices.Radios.Radio, Windows.System.Devices, ContentType = WindowsRuntime]
    $asTask = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
        $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
    $list = [Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]]
    $task = $asTask.MakeGenericMethod($list).Invoke($null, @([Windows.Devices.Radios.Radio]::GetRadiosAsync()))
    $task.Result | Where-Object Kind -EQ 'Bluetooth' | Select-Object -First 1
}

# DEVPKEY_Device_IsConnected, on paired devices (not the adapter itself).
$isConnected = '{83DA6326-97A6-4088-9453-A1923F573B29} 15'
function Test-BluetoothConnected {
    $devices = Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue |
        Where-Object InstanceId -Match '^(BTHENUM|BTHLE)\\DEV_'
    [bool]($devices | Get-PnpDeviceProperty -KeyName $isConnected -ErrorAction SilentlyContinue |
        Where-Object Data -EQ $true)
}

function Get-BluetoothState {
    # An adapter plugged in later is picked up on the next pass.
    if (-not $script:radio) { $script:radio = Get-BluetoothRadio }
    if (-not $script:radio -or "$($script:radio.State)" -ne 'On') { return 'off' }
    if (Test-BluetoothConnected) { 'connected' } else { 'on' }
}

# Matches the icon of the "Bluetooth" item, whatever it is set to now.
$pattern = '("name":\s*"Bluetooth",\s*"icon":\s*")[^"]*(")'
$utf8 = [Text.UTF8Encoding]::new($false)

while ($true) {
    $want = '$Env:KOMOREBI_CONFIG_HOME/icons/bluetooth-' + (Get-BluetoothState) + '.png'
    $new = [regex]::Replace([IO.File]::ReadAllText($base), $pattern,
        { param($m) $m.Groups[1].Value + $want + $m.Groups[2].Value })
    $old = if (Test-Path $bar) { [IO.File]::ReadAllText($bar) }
    if ($new -ne $old) { [IO.File]::WriteAllText($bar, $new, $utf8) }
    Start-Sleep $Interval
}
