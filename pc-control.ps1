param([Parameter(Mandatory=$true)][string]$Operation, [string]$Argument = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$source = @'
using System;
using System.Runtime.InteropServices;
public static class PcInput {
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, int data, UIntPtr extra);
  [DllImport("user32.dll", SetLastError=true)] public static extern uint SendInput(uint count, INPUT[] inputs, int size);
  [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public U u; }
  [StructLayout(LayoutKind.Explicit)] public struct U { [FieldOffset(0)] public KEYBDINPUT ki; }
  [StructLayout(LayoutKind.Sequential)] public struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public UIntPtr dwExtraInfo; }
  public static void Unicode(string text) {
    foreach (char c in text) {
      INPUT down = new INPUT { type=1, u=new U { ki=new KEYBDINPUT { wScan=c, dwFlags=4 } } };
      INPUT up = new INPUT { type=1, u=new U { ki=new KEYBDINPUT { wScan=c, dwFlags=6 } } };
      SendInput(1, new INPUT[]{down}, Marshal.SizeOf(typeof(INPUT)));
      SendInput(1, new INPUT[]{up}, Marshal.SizeOf(typeof(INPUT)));
    }
  }
  public static void Key(ushort vk, bool down) {
    INPUT i = new INPUT { type=1, u=new U { ki=new KEYBDINPUT { wVk=vk, dwFlags=down ? 0u : 2u } } };
    SendInput(1, new INPUT[]{i}, Marshal.SizeOf(typeof(INPUT)));
  }
}
'@
Add-Type -TypeDefinition $source
switch ($Operation) {
  'snapshot' {
    $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $capture = New-Object System.Drawing.Bitmap($bounds.Width, $bounds.Height)
    $captureGraphics = [System.Drawing.Graphics]::FromImage($capture)
    $captureGraphics.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
    $scale = [Math]::Min(1.0, [Math]::Min(1280.0 / $bounds.Width, 800.0 / $bounds.Height))
    $width = [Math]::Max(1, [int]($bounds.Width * $scale))
    $height = [Math]::Max(1, [int]($bounds.Height * $scale))
    $bitmap = New-Object System.Drawing.Bitmap($width, $height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.DrawImage($capture, 0, 0, $width, $height)
    $stream = New-Object System.IO.MemoryStream
    $jpeg = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
    $encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]72)
    $bitmap.Save($stream, $jpeg, $encoderParams)
    [Console]::Out.Write([Convert]::ToBase64String($stream.ToArray()))
    $encoderParams.Dispose(); $stream.Dispose(); $graphics.Dispose(); $bitmap.Dispose(); $captureGraphics.Dispose(); $capture.Dispose()
  }
  'click' {
    $parts = $Argument.Split(','); $x = [int]$parts[0]; $y = [int]$parts[1]; $button = $parts[2]
    [void][PcInput]::SetCursorPos($x, $y)
    if ($button -eq 'right') { [PcInput]::mouse_event(8,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 40; [PcInput]::mouse_event(16,0,0,0,[UIntPtr]::Zero) }
    else { [PcInput]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 40; [PcInput]::mouse_event(4,0,0,0,[UIntPtr]::Zero) }
  }
  'scroll' { [PcInput]::mouse_event(0x0800,0,0,[int]$Argument,[UIntPtr]::Zero) }
  'type' { [PcInput]::Unicode([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Argument))) }
  'key' {
    $combo = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Argument))
    $map = @{ ENTER=0x0D; TAB=0x09; ESC=0x1B; ESCAPE=0x1B; SPACE=0x20; BACKSPACE=0x08; DELETE=0x2E; HOME=0x24; END=0x23; PAGEUP=0x21; PAGEDOWN=0x22; UP=0x26; DOWN=0x28; LEFT=0x25; RIGHT=0x27; CTRL=0x11; ALT=0x12; SHIFT=0x10; WIN=0x5B }
    $keys = $combo.Split('+'); $target = $keys[-1]
    if ($target -match '^F([1-9]|1[0-2])$') { $vk = 0x70 + [int]$Matches[1] - 1 }
    elseif ($target -match '^[A-Z]$') { $vk = [int][char]$target }
    elseif ($target -match '^[0-9]$') { $vk = [int][char]$target }
    else { $vk = $map[$target] }
    if (-not $vk) { throw 'Unsupported key.' }
    $pressed = @()
    foreach ($modifier in $keys[0..([Math]::Max(0,$keys.Length-2))]) {
      if ($keys.Length -gt 1 -and $map.ContainsKey($modifier)) { [PcInput]::Key([ushort]$map[$modifier], $true); $pressed += [ushort]$map[$modifier] }
    }
    [PcInput]::Key([ushort]$vk, $true); Start-Sleep -Milliseconds 35; [PcInput]::Key([ushort]$vk, $false)
    if ($pressed.Count -gt 0) {
      for ($i = $pressed.Count - 1; $i -ge 0; $i--) { [PcInput]::Key([ushort]$pressed[$i], $false) }
    }
  }
  default { throw "Unknown operation: $Operation" }
}
