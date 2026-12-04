# Writes komorebi.bar.json (gitignored) from komorebi.bar.base.json (tracked),
# so the on/off state below never shows up in git. Edit the base file; the
# change reaches the bar within $Interval seconds.
#
# Keeps the Bluetooth button in komorebi.bar.json in step with Bluetooth:
# accent pink while a device is connected, grey otherwise (radio off, or on
# with nothing connected; turning the radio off disconnects everything).
#
# komorebi-bar can't colour one Applications button by state, so this draws
# the glyph into two PNGs and points the button's "icon" at one of them. The
# bar reloads its config when the file changes, and this only writes it when
# the state flips. (The bar caches images by path, hence two files rather
# than one redrawn file.)
#
# Started at login by setup-komorebi.ps1; a second copy exits straight away.
#   pwsh -NoProfile -WindowStyle Hidden -File bluetooth.ps1

param([int]$Interval = 5)

$mutex = [Threading.Mutex]::new($false, 'Local\komorebi-bar-bluetooth')
if (-not $mutex.WaitOne(0)) { return }

$dir = if ($env:KOMOREBI_CONFIG_HOME) { $env:KOMOREBI_CONFIG_HOME } else { $PSScriptRoot }
$base = Join-Path $dir 'komorebi.bar.base.json'
$bar = Join-Path $dir 'komorebi.bar.json'
$icons = Join-Path $dir 'icons'

# Colours from komorebi.bar.json's theme: base_0e (the accent) and base_04.
$states = @{
    on  = @{ colour = '#de1fcf'; icon = '$Env:KOMOREBI_CONFIG_HOME/icons/bluetooth-on.png' }
    off = @{ colour = '#9aa1ad'; icon = '$Env:KOMOREBI_CONFIG_HOME/icons/bluetooth-off.png' }
}

function New-GlyphIcon([string]$path, [string]$colour) {
    Add-Type -AssemblyName System.Drawing
    $font = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\DejaVuSansMNerdFont-Regular.ttf"
    if (-not (Test-Path $font)) { $font = "$env:WINDIR\Fonts\DejaVuSansMNerdFont-Regular.ttf" }
    $fonts = [Drawing.Text.PrivateFontCollection]::new()
    $fonts.AddFontFile($font)

    $size = 64
    $bmp = [Drawing.Bitmap]::new($size, $size)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([Drawing.Color]::Transparent)
    $f = [Drawing.Font]::new($fonts.Families[0], $size * 0.8, [Drawing.GraphicsUnit]::Pixel)
    $brush = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($colour))
    $format = [Drawing.StringFormat]::new()
    $format.Alignment = $format.LineAlignment = [Drawing.StringAlignment]::Center
    $g.DrawString([char]::ConvertFromUtf32(0xF00AF), $f, $brush,   # nf-md-bluetooth
        [Drawing.RectangleF]::new(0, 0, $size, $size), $format)
    $bmp.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose(); $f.Dispose(); $brush.Dispose(); $fonts.Dispose()
}

New-Item -ItemType Directory -Force $icons | Out-Null
foreach ($name in $states.Keys) {
    $png = Join-Path $icons "bluetooth-$name.png"
    if (-not (Test-Path $png)) { New-GlyphIcon $png $states[$name].colour }
}

# DEVPKEY_Device_IsConnected, on paired devices (not the adapter itself).
$isConnected = '{83DA6326-97A6-4088-9453-A1923F573B29} 15'
function Test-BluetoothConnected {
    $devices = Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue |
        Where-Object InstanceId -Match '^(BTHENUM|BTHLE)\\DEV_'
    [bool]($devices | Get-PnpDeviceProperty -KeyName $isConnected -ErrorAction SilentlyContinue |
        Where-Object Data -EQ $true)
}

# Matches the icon of the "Bluetooth" item, whatever it is set to now.
$pattern = '("name":\s*"Bluetooth",\s*"icon":\s*")[^"]*(")'

while ($true) {
    $want = $states[(Test-BluetoothConnected) ? 'on' : 'off'].icon
    $new = [regex]::Replace([IO.File]::ReadAllText($base), $pattern,
        { param($m) $m.Groups[1].Value + $want + $m.Groups[2].Value })
    $old = if (Test-Path $bar) { [IO.File]::ReadAllText($bar) }
    if ($new -ne $old) { [IO.File]::WriteAllText($bar, $new) }
    Start-Sleep $Interval
}
