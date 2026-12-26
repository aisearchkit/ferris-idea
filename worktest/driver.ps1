# Runs in the signed-in user's session: real mouse and key events (SendInput) and pictures of the screen.
# With -Steps: does the actions of one file, one a line, pictures and log.txt go to -Out. Without: waits for io\NNN.cmd files.
param([switch]$CheckOnly, [string]$Steps, [string]$Out = 'C:\worktest\io')
$ErrorActionPreference = 'Stop'
$io = $Out; New-Item -ItemType Directory -Force $io | Out-Null; $pic = 0
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class In {
  [StructLayout(LayoutKind.Sequential)] struct MI { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct KI { public ushort vk, scan; public uint flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Explicit)] struct U { [FieldOffset(0)] public MI m; [FieldOffset(0)] public KI k; }
  [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public U u; }
  [DllImport("user32.dll", SetLastError=true)] static extern uint SendInput(uint n, INPUT[] i, int size);
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] static extern short VkKeyScanExW(char c, IntPtr hkl);
  [DllImport("user32.dll")] static extern uint MapVirtualKeyExW(uint c, uint t, IntPtr hkl);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr GetKeyboardLayout(uint tid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr LoadKeyboardLayoutW(string id, uint f);
  [DllImport("user32.dll")] static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static void UseLayout(string id) { PostMessageW(GetForegroundWindow(), 0x50, IntPtr.Zero, LoadKeyboardLayoutW(id, 1)); }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string name; public ushort spec, drv, size, extra; public uint fields; public int x, y; public uint orient, fixedOut;
    public short color, duplex, yres, tt, collate; [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string form; public ushort logpix; public uint bpp, w, h, flags, freq;
    public uint a, b, c, d, e, f, g, i; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string d, int n, ref DEVMODE m);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int ChangeDisplaySettingsW(ref DEVMODE m, uint f);
  public static int Display(uint w, uint h) { var m = new DEVMODE(); m.size = (ushort)Marshal.SizeOf(typeof(DEVMODE)); EnumDisplaySettingsW(null, -1, ref m); m.w = w; m.h = h; m.fields = 0x180000; return ChangeDisplaySettingsW(ref m, 0); }
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowW(string c, string t);
  public static bool Close(string t) { var h = FindWindowW(null, t); return h != IntPtr.Zero && PostMessageW(h, 0x10, IntPtr.Zero, IntPtr.Zero); }
  delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EP p, IntPtr l);
  public struct RECT { public int l, t, r, b; }
  static void Send(INPUT i) { if (SendInput(1, new[]{i}, Marshal.SizeOf(typeof(INPUT))) != 1) throw new Exception("SendInput refused, error " + Marshal.GetLastWin32Error()); }
  static IntPtr Layout() { uint p; return GetKeyboardLayout(GetWindowThreadProcessId(GetForegroundWindow(), out p)); }
  public static string LayoutName() { return "0x" + Layout().ToInt64().ToString("X"); }
  static readonly HashSet<ushort> Ext = new HashSet<ushort>{0x21,0x22,0x23,0x24,0x25,0x26,0x27,0x28,0x2D,0x2E,0x5B,0x5C,0x5D,0xA3,0xA5};
  public static void Key(ushort vk, bool up) {
    var i = new INPUT(); i.type = 1; i.u.k.vk = vk; i.u.k.scan = (ushort)MapVirtualKeyExW(vk, 0, Layout());
    i.u.k.flags = (up ? 2u : 0u) | (Ext.Contains(vk) ? 1u : 0u); Send(i);
  }
  // a character the way a keyboard makes it in the layout of the front window; false when the layout has no key for it
  public static bool Char(char c) {
    if (c == '\n') { Key(0x0D, false); Key(0x0D, true); return true; }
    short r = VkKeyScanExW(c, Layout()); if (r == -1) return false;
    ushort vk = (ushort)(r & 0xFF); int s = (r >> 8) & 0xFF; var mods = new List<ushort>();
    if ((s & 6) == 6) mods.Add(0xA5); else { if ((s & 2) != 0) mods.Add(0x11); if ((s & 4) != 0) mods.Add(0x12); }
    if ((s & 1) != 0) mods.Add(0x10);
    foreach (var m in mods) Key(m, false); Key(vk, false); Key(vk, true);
    mods.Reverse(); foreach (var m in mods) Key(m, true); return true;
  }
  public static void Mouse(int x, int y, uint flags, int data) {
    var i = new INPUT(); i.type = 0; i.u.m.flags = flags; i.u.m.data = unchecked((uint)data);
    if ((flags & 1) != 0) { i.u.m.flags |= 0x8000; i.u.m.dx = (int)((x * 65536L + 32768) / GetSystemMetrics(0)); i.u.m.dy = (int)((y * 65536L + 32768) / GetSystemMetrics(1)); }
    Send(i);
  }
  public static int[] Front() { RECT r; GetWindowRect(GetForegroundWindow(), out r); return new[]{Math.Max(0, r.l), Math.Max(0, r.t), Math.Min(GetSystemMetrics(0), r.r), Math.Min(GetSystemMetrics(1), r.b)}; }
  [StructLayout(LayoutKind.Sequential)] struct GTI { public int size, flags; public IntPtr active, focus, capture, menu, move, caret; public RECT r; }
  [DllImport("user32.dll")] static extern bool GetGUIThreadInfo(uint tid, ref GTI g);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  static string Name(IntPtr h) { if (h == IntPtr.Zero) return "none"; uint p; GetWindowThreadProcessId(h, out p); var c = new StringBuilder(200); GetClassNameW(h, c, 200); return h.ToInt64().ToString("X") + " pid " + p + " class " + c; }
  public static string Focus(string proc) {
    var f = GetForegroundWindow(); var g = new GTI(); g.size = Marshal.SizeOf(typeof(GTI)); GetGUIThreadInfo(0, ref g);
    var s = "front " + Name(f) + "; keys go to " + Name(g.focus) + "; active " + Name(g.active) + " flags " + g.flags + "\n";
    EnumWindows((h, l) => { uint q; var t = GetWindowThreadProcessId(h, out q); if (IsWindowVisible(h) && System.Diagnostics.Process.GetProcessById((int)q).ProcessName == proc) {
      var k = new GTI(); k.size = g.size; GetGUIThreadInfo(t, ref k); s += proc + " window " + Name(h) + ": focus of its thread " + Name(k.focus) + ", active " + Name(k.active) + "\n"; } return true; }, IntPtr.Zero);
    return s; }
  public static string Windows() {
    var sb = new StringBuilder(); var f = GetForegroundWindow();
    EnumWindows((h, l) => { var t = new StringBuilder(300); GetWindowTextW(h, t, 300);
      if (IsWindowVisible(h) && t.Length > 0) { RECT r; uint p; GetWindowRect(h, out r); GetWindowThreadProcessId(h, out p);
        sb.AppendLine((h == f ? "* " : "  ") + "pid " + p + " [" + r.l + "," + r.t + "," + r.r + "," + r.b + "] dpi " + GetDpiForWindow(h) + " " + t); }
      return true; }, IntPtr.Zero);
    return sb.ToString();
  }
}
'@
[void][In]::SetProcessDpiAwarenessContext([IntPtr](-4))
if ($CheckOnly) { 'driver compiles'; exit 0 }
$vk = @{ ctrl=0x11; shift=0x10; alt=0x12; altgr=0xA5; win=0x5B; enter=0x0D; esc=0x1B; tab=9; space=0x20; back=8; del=0x2E; ins=0x2D; insert=0x2D; slash=0x6F
  up=0x26; down=0x28; left=0x25; right=0x27; home=0x24; end=0x23; pgup=0x21; pgdn=0x22; menu=0x5D; comma=0xBC; period=0xBE; minus=0xBD; plus=0xBB; backquote=0xC0 }
1..12 | ForEach-Object { $vk["f$_"] = 0x6F + $_ }
function KeyCode([string]$n) { if ($vk.ContainsKey($n)) { [uint16]$vk[$n] } elseif ($n -match '^[a-z0-9]$') { [uint16][char]$n.ToUpper() } else { throw "unknown key $n" } }
function Combo([string]$c) {
  $k = @($c.ToLower().Split('+') | ForEach-Object { KeyCode $_ })
  foreach ($x in $k) { [In]::Key($x, $false); Start-Sleep -Milliseconds 25 }
  [array]::Reverse($k); foreach ($x in $k) { [In]::Key($x, $true); Start-Sleep -Milliseconds 15 }
}
function Shot([string]$name) {
  $w = [In]::GetSystemMetrics(0); $h = [In]::GetSystemMetrics(1)
  $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save("$io\$name.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $b.Dispose(); "picture $name ${w}x$h"
}
# Text on the screen, by the recognition that is part of Windows: finds what a person would read and click.
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
function Await($op, [type]$t) { $k = $asTask.MakeGenericMethod($t).Invoke($null, @($op)); [void]$k.Wait(); $k.Result }
function Read-Screen {
  # only the front window: what lies behind it is not read
  $q = [In]::Front(); $w = $q[2] - $q[0]; $h = $q[3] - $q[1]; $f = "$io\ocr.png"; $z = 2; if ($w -lt 20 -or $h -lt 20) { return }
  $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($q[0], $q[1], 0, 0, $b.Size); $g.Dispose()
  $c = New-Object Drawing.Bitmap $b, ($w * $z), ($h * $z); $c.Save($f); $b.Dispose(); $c.Dispose()
  $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($f)) ([Windows.Storage.StorageFile])
  $st = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
  $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($st)) ([Windows.Graphics.Imaging.BitmapDecoder])
  $bmp = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
  $eng = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
  if (-not $eng) { $eng = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new('en-US')) }
  $r = Await ($eng.RecognizeAsync($bmp)) ([Windows.Media.Ocr.OcrResult]); $st.Dispose(); Remove-Item $f
  foreach ($l in $r.Lines) { $ws = @($l.Words); [pscustomobject]@{ Text = $l.Text; Words = $ws; Z = $z; L = $q[0]; T = $q[1] } }
}
# The middle of the n-th place where the words stand one after the other; text#2 is the second place from the top.
function Find-Text([string]$t) {
  $n = 1; if ($t -match '^(.*)#(\d+)$') { $t = $Matches[1]; $n = [int]$Matches[2] }
  $want = @($t.ToLower() -split ' '); $hits = @()
  foreach ($l in Read-Screen) { for ($i = 0; $i -le $l.Words.Count - $want.Count; $i++) {
    $ok = $true; for ($j = 0; $j -lt $want.Count; $j++) { if ($l.Words[$i + $j].Text.ToLower().Trim('.,:') -ne $want[$j].Trim('.,:')) { $ok = $false; break } }
    if ($ok) { $a = $l.Words[$i].BoundingRect; $e = $l.Words[$i + $want.Count - 1].BoundingRect
      $hits += [pscustomobject]@{ X = [int](($a.X + $e.X + $e.Width) / 2 / $l.Z + $l.L); Y = [int](($a.Y + $a.Height / 2) / $l.Z + $l.T) } } } }
  $hits = @($hits | Sort-Object Y, X); if ($hits.Count -ge $n) { $hits[$n - 1] }
}
function On-Text([string]$t, [string]$do) {
  $end = (Get-Date).AddSeconds(6); do { $p = Find-Text $t; if ($p) { break }; Start-Sleep -Milliseconds 400 } while ((Get-Date) -lt $end)
  if ($p) { "text '$t' at $($p.X),$($p.Y)"; Act "$do $($p.X) $($p.Y)" } else { "NOT ON THE SCREEN: '$t'" }
}
function Act([string]$line) {
  $w, $rest = $line -split ' ', 2; $a = @(if ($rest) { $rest -split ' ' })
  switch ($w) {
    'move'   { [In]::Mouse($a[0], $a[1], 1, 0) }
    'click'  { [In]::Mouse($a[0], $a[1], 1, 0); Start-Sleep -Milliseconds 120; [In]::Mouse(0,0,2,0); Start-Sleep -Milliseconds 60; [In]::Mouse(0,0,4,0) }
    'double' { [In]::Mouse($a[0], $a[1], 1, 0); Start-Sleep -Milliseconds 120; 1..2 | ForEach-Object { [In]::Mouse(0,0,2,0); Start-Sleep -Milliseconds 40; [In]::Mouse(0,0,4,0); Start-Sleep -Milliseconds 60 } }
    'right'  { [In]::Mouse($a[0], $a[1], 1, 0); Start-Sleep -Milliseconds 120; [In]::Mouse(0,0,8,0); Start-Sleep -Milliseconds 60; [In]::Mouse(0,0,16,0) }
    'drag'   { [In]::Mouse($a[0], $a[1], 1, 0); Start-Sleep -Milliseconds 150; [In]::Mouse(0,0,2,0)
               1..20 | ForEach-Object { [In]::Mouse([int]($a[0]) + ([int]$a[2] - [int]$a[0]) * $_ / 20, [int]($a[1]) + ([int]$a[3] - [int]$a[1]) * $_ / 20, 1, 0); Start-Sleep -Milliseconds 25 }
               Start-Sleep -Milliseconds 200; [In]::Mouse(0,0,4,0) }
    'wheel'  { [In]::Mouse($a[0], $a[1], 1, 0); [In]::Mouse(0,0,0x800, 120 * [int]$a[2]) }
    'key'    { foreach ($c in $a) { Combo $c; Start-Sleep -Milliseconds 80 } }
    'type'   { foreach ($c in $rest.ToCharArray()) { if (-not [In]::Char($c)) { "NO KEY for U+{0:X4} in layout {1}" -f [int]$c, [In]::LayoutName() }; Start-Sleep -Milliseconds 25 } }
    'wait'   { Start-Sleep -Milliseconds ([int]$a[0]) }
    'shot'   { Shot $a[0] }
    'see'    { $script:pic++; $n = '{0:00}-{1}' -f $script:pic, ($rest -replace '[^A-Za-z0-9]+', '-'); Shot $n }
    'ctrlalt'{ foreach ($c in $a) { Combo "ctrl+alt+$c"; Start-Sleep -Milliseconds 80 } }
    'on'     { On-Text $rest 'click' }
    'double-on' { On-Text $rest 'double' }
    'right-on' { On-Text $rest 'right' }
    'await'  { $end = (Get-Date).AddSeconds(30); $p = $null; while (-not $p -and (Get-Date) -lt $end) { $p = Find-Text $rest; if (-not $p) { Start-Sleep -Milliseconds 500 } }; if ($p) { "there: '$rest'" } else { "NOT THERE after 30 s: '$rest'" } }
    'read'   { Read-Screen | ForEach-Object { $a = $_.Words[0].BoundingRect; "  [{0},{1}] {2}" -f [int]($a.X / $_.Z + $_.L), [int]($a.Y / $_.Z + $_.T), $_.Text } }
    'close'  { "closed '$rest': $([In]::Close($rest))" }
    'layout' { [In]::UseLayout($rest); Start-Sleep -Milliseconds 400; "layout $([In]::LayoutName())" }
    'display'{ "display $rest`: $([In]::Display([uint32]$a[0], [uint32]$a[1]))" }
    'run'    { try { Invoke-Expression $rest 2>&1 | Out-String } catch { "error: $_" } }
    'windows'{ "layout $([In]::LayoutName())"; [In]::Windows() }
    'focus'  { [In]::Focus($rest) }
    'quit'   { $script:done = $true }
    default  { throw "unknown action $w" }
  }
}
if ($Steps) {
  foreach ($l in [IO.File]::ReadAllLines($Steps, [Text.Encoding]::UTF8)) {
    if (-not $l -or $l.StartsWith('#')) { continue }
    $r = try { Act $l | Out-String } catch { "ERROR: $_`n" }
    $t = "$(Get-Date -Format 'HH:mm:ss') $l`n" + $(if ($r) { ($r.TrimEnd() -replace '(?m)^', '    ') + "`n" }); Write-Host -NoNewline $t
    [IO.File]::AppendAllText("$io\log.txt", $t)
  }
  exit 0
}
Get-ChildItem $io -Filter *.cmd -ErrorAction SilentlyContinue | Remove-Item
$done = $false; 'ready' | Set-Content "$io\ready.txt"; $last = Get-Date
while (-not $done -and ((Get-Date) - $last).TotalHours -lt 3) {
  foreach ($f in Get-ChildItem $io -Filter *.cmd | Sort-Object Name) {
    $last = Get-Date
    $out = try { foreach ($l in [IO.File]::ReadAllLines($f.FullName, [Text.Encoding]::UTF8)) { if ($l) { Act $l } } } catch { "STOPPED: $_" }
    Remove-Item $f.FullName; ($out | Out-String) | Set-Content -Encoding utf8 "$io\$($f.BaseName).tmp"; Move-Item -Force "$io\$($f.BaseName).tmp" "$io\$($f.BaseName).out"
  }
  Start-Sleep -Milliseconds 150
}
Remove-Item "$io\ready.txt"
