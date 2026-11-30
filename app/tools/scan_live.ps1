# Versecraft — scanner en direct : lit en continu une zone de l'écran avec l'OCR intégré de Windows.
# Lancé en arrière-plan (fenêtre cachée) par l'app. Lecture des pixels seulement : rien n'est envoyé au jeu.
#   -Data : dossier data de l'app
#   -Mode : "snap" = capture tout l'écran dans scan_ecran.png (pour choisir la zone) puis quitte
#           "live" = boucle : capture la zone de scan_zone.txt, OCR, écrit scan_live.txt
param([string]$Data, [string]$Mode = "live", [int]$Delay = 0)

$ErrorActionPreference = 'Stop'
$zoneFile = Join-Path $Data 'scan_zone.txt'
$outFile  = Join-Path $Data 'scan_live.txt'
$tmpFile  = Join-Path $Data 'scan_live.tmp'
$viewPng  = Join-Path $Data 'scan_vue.png'
$hb       = Join-Path $Data 'scan_heartbeat.txt'
$stop     = Join-Path $Data 'scan_stop.txt'
$status   = Join-Path $Data 'scan_statut.txt'

function Say($msg) { Set-Content -Path $status -Value $msg -Encoding UTF8 }

# Coordonnées en vrais pixels (écrans à 125 %, 150 %…)
try {
  Add-Type -Namespace SCC -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
  [SCC.Dpi]::SetProcessDPIAware() | Out-Null
} catch {}
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

if ($Mode -eq 'snap') {
  if ($Delay -gt 0) { Start-Sleep -Seconds $Delay }   # le temps de retourner dans le jeu
  try {
    $vs = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $bmp = New-Object System.Drawing.Bitmap $vs.Width, $vs.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($vs.X, $vs.Y, 0, 0, $bmp.Size)
    $g.Dispose()
    $bmp.Save((Join-Path $Data 'scan_ecran.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $pb = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $info = @(("{0} {1} {2} {3}" -f $vs.X, $vs.Y, $vs.Width, $vs.Height), ("{0} {1} {2} {3}" -f $pb.X, $pb.Y, $pb.Width, $pb.Height))
    # chaque écran (plusieurs moniteurs) : "SCREEN x y l h"
    foreach ($sc in [System.Windows.Forms.Screen]::AllScreens) {
      $info += ("SCREEN {0} {1} {2} {3}" -f $sc.Bounds.X, $sc.Bounds.Y, $sc.Bounds.Width, $sc.Bounds.Height)
    }
    # fenêtre de Star Citizen (sa zone client), pour savoir sur quel écran est le jeu : "GAME x y l h"
    try {
      Add-Type -Namespace SCC -Name Wnd -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
[StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
'@
      $p = Get-Process -Name 'StarCitizen' -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Select-Object -First 1
      if ($p -and -not [SCC.Wnd]::IsIconic($p.MainWindowHandle)) {
        $r = New-Object SCC.Wnd+RECT
        $pt = New-Object SCC.Wnd+POINT
        if ([SCC.Wnd]::GetClientRect($p.MainWindowHandle, [ref]$r) -and [SCC.Wnd]::ClientToScreen($p.MainWindowHandle, [ref]$pt)) {
          if (($r.R - $r.L) -gt 200) { $info += ("GAME {0} {1} {2} {3}" -f $pt.X, $pt.Y, ($r.R - $r.L), ($r.B - $r.T)) }
        }
      }
    } catch {}
    Set-Content -Path (Join-Path $Data 'scan_ecran.txt') -Value ($info -join "`n") -Encoding ASCII
    Say "OK"
  } catch { Say "ERREUR: capture de l'écran impossible ($($_.Exception.Message))" }
  exit 0
}

try {
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
  $null = [Windows.Storage.FileAccessMode, Windows.Storage, ContentType = WindowsRuntime]
  $null = [Windows.Storage.Streams.IRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
  $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Globalization.Language, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.SoftwareBitmap, Windows.Graphics, ContentType = WindowsRuntime]
} catch { Say "ERREUR: composants WinRT indisponibles ($($_.Exception.Message))"; exit 1 }

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
})[0]
function Await($op, [Type]$t) {
  $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op))
  $task.Wait(-1) | Out-Null
  return $task.Result
}

$engine = $null
try { $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage((New-Object Windows.Globalization.Language 'en-US')) } catch {}
if (-not $engine) { $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages() }
if (-not $engine) { Say "ERREUR: aucun moteur OCR Windows (ajoute une langue avec la reconnaissance de texte)"; exit 1 }

# Zone + réglages relus à chaque tour :
#   "x y largeur hauteur intervalle_ms inverser(0/1) seuil overlay(0/1) overlay_x overlay_y taille_police"
function Get-Zone {
  if (-not (Test-Path $zoneFile)) { return $null }
  $p = ((Get-Content $zoneFile -Raw) -split '\s+') | Where-Object { $_ -ne '' }
  if ($p.Count -lt 4) { return $null }
  return @{ X = [int]$p[0]; Y = [int]$p[1]; W = [int]$p[2]; H = [int]$p[3];
            Ms = $(if ($p.Count -gt 4) { [int]$p[4] } else { 1000 });
            Inv = $(if ($p.Count -gt 5) { [int]$p[5] } else { 1 });
            Th = $(if ($p.Count -gt 6) { [double]$p[6] } else { 0.55 });
            Ov = $(if ($p.Count -gt 7) { [int]$p[7] } else { 0 });
            Ox = $(if ($p.Count -gt 8) { [int]$p[8] } else { [int]$p[0] });
            Oy = $(if ($p.Count -gt 9) { [int]$p[9] } else { [int]$p[1] + [int]$p[3] + 8 });
            Fs = $(if ($p.Count -gt 10) { [int]$p[10] } else { 16 }) }
}

# ---- Overlay : petite fenêtre au-dessus du jeu, sans bordure, transparente aux clics, sans prendre le focus
Add-Type -Namespace SCC -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
[DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
'@
$ovFile = Join-Path $Data 'scan_overlay.txt'
# Fenêtre d'overlay : ne prend jamais le focus (le jeu reste actif), laisse passer les clics, reste au-dessus,
# n'apparaît pas dans la barre des tâches. Opacité réglée explicitement (sinon une fenêtre « layered » est invisible).
$form = $null; $ovErr = $null
try {
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;
public class SccOverlay : Form {
  [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint key, byte alpha, uint flags);
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams {
    get {
      CreateParams cp = base.CreateParams;
      // WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_TOPMOST
      cp.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x8000000 | 0x8;
      return cp;
    }
  }
  protected override void OnHandleCreated(EventArgs e) {
    base.OnHandleCreated(e);
    SetLayeredWindowAttributes(this.Handle, 0, 230, 2);   // LWA_ALPHA : 90 % opaque
  }
}
'@
$form = New-Object SccOverlay
$form.FormBorderStyle = 'None'; $form.ShowInTaskbar = $false; $form.TopMost = $true
$form.StartPosition = 'Manual'; $form.BackColor = [System.Drawing.Color]::FromArgb(14, 17, 22)
$form.AutoSize = $true; $form.AutoSizeMode = 'GrowAndShrink'; $form.Padding = New-Object System.Windows.Forms.Padding 8, 5, 8, 6
$label = New-Object System.Windows.Forms.Label
$label.AutoSize = $true; $label.ForeColor = [System.Drawing.Color]::FromArgb(255, 170, 60)
$label.Font = New-Object System.Drawing.Font 'Segoe UI', 16, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$form.Controls.Add($label)
} catch { $ovErr = ("ERREUR overlay: " + $_.Exception.Message); $form = $null }
$ovShown = $false; $ovText = ''; $ovStamp = $null; $ovFs = 16
function Update-Overlay($z) {
  if (-not $form) { return }
  $want = ''
  if ($z -and $z.Ov -eq 1 -and (Test-Path $ovFile)) {
    $it = Get-Item $ovFile
    if ($ovStamp -ne $it.LastWriteTimeUtc) { $script:ovStamp = $it.LastWriteTimeUtc; $script:ovRead = (Get-Content $ovFile -Raw -Encoding UTF8) }
    $want = [string]$script:ovRead
    if ($want) { $want = $want.Trim() }
    # première ligne « @x y » : l'overlay se place à côté du nombre lu
    $script:ovPos = $null
    if ($want -match '^@(-?\d+)\s+(-?\d+)\s*\r?\n?') {
      $script:ovPos = @([int]$Matches[1], [int]$Matches[2])
      $want = $want.Substring($Matches[0].Length).Trim()
    }
  }
  if ($want) {
    if ($z.Fs -ne $script:ovFs) { $script:ovFs = $z.Fs; $label.Font = New-Object System.Drawing.Font 'Segoe UI', $z.Fs, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel) }
    if ($want -ne $script:ovText) { $label.Text = $want; $script:ovText = $want }
    # SWP_NOSIZE 1 | SWP_NOACTIVATE 0x10 | SWP_SHOWWINDOW 0x40 ; HWND_TOPMOST = -1
    $px = $z.Ox; $py = $z.Oy
    if ($script:ovPos) { $px = $script:ovPos[0]; $py = $script:ovPos[1] }
    $form.Location = New-Object System.Drawing.Point $px, $py
    if (-not $script:ovShown) { $form.Show(); $script:ovShown = $true }
    # garder au premier plan (le jeu peut repasser devant) : HWND_TOPMOST, sans bouger ni activer
    [SCC.Win]::SetWindowPos($form.Handle, [IntPtr](-1), 0, 0, 0, 0, 0x13) | Out-Null
  } elseif ($script:ovShown) { $form.Hide(); $script:ovShown = $false }
  [System.Windows.Forms.Application]::DoEvents()
}

Say "OK"
if ($ovErr) { Say $ovErr }
$last = ''
while ($true) {
  if (Test-Path $stop) { Remove-Item $stop -ErrorAction SilentlyContinue; break }
  if (-not (Test-Path $hb)) { break }
  if (((Get-Date) - (Get-Item $hb).LastWriteTime).TotalSeconds -gt 15) { break }   # l'app est fermée
  $z = Get-Zone
  if (-not $z -or $z.W -lt 8 -or $z.H -lt 8) { Update-Overlay $z; Start-Sleep -Milliseconds 500; continue }
  $t0 = Get-Date
  try {
    # 1. capture de la zone
    $src = New-Object System.Drawing.Bitmap $z.W, $z.H
    $g = [System.Drawing.Graphics]::FromImage($src)
    $g.CopyFromScreen($z.X, $z.Y, 0, 0, $src.Size)
    $g.Dispose()
    # 2. agrandie ×3 et passée en noir sur blanc (texte clair du HUD -> noir)
    # grande zone (le nombre suit la roche à l'écran) : moins agrandie pour rester rapide
    $zoom = [Math]::Max(1.0, [Math]::Min(3.0, 2600.0 / $z.W))
    $dw = [int]($z.W * $zoom); $dh = [int]($z.H * $zoom)
    $dst = New-Object System.Drawing.Bitmap $dw, $dh
    $g = [System.Drawing.Graphics]::FromImage($dst)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    # Inv 2 = canal rouge seulement : les chiffres du HUD sont presque blancs, le fond (cyan, bleu) a peu de rouge.
    #         Fonctionne sur fond sombre comme sur fond très clair (espace éclairé).
    # Inv 1 = luminosité, texte clair ; Inv 0 = luminosité, texte foncé
    $k = $(if ($z.Inv -ge 1) { -6.0 } else { 6.0 })
    $off = $(if ($z.Inv -ge 1) { 6.0 * $z.Th } else { -6.0 * $z.Th + 1 })
    $wr = 0.299; $wg = 0.587; $wb = 0.114
    if ($z.Inv -eq 2) { $wr = 1.0; $wg = 0.0; $wb = 0.0 }
    $m = [single[][]]@(
      [single[]]@(($k * $wr), ($k * $wr), ($k * $wr), 0, 0),
      [single[]]@(($k * $wg), ($k * $wg), ($k * $wg), 0, 0),
      [single[]]@(($k * $wb), ($k * $wb), ($k * $wb), 0, 0),
      [single[]]@(0, 0, 0, 1, 0),
      [single[]]@($off, $off, $off, 0, 1))
    $ia = New-Object System.Drawing.Imaging.ImageAttributes
    $ia.SetColorMatrix((New-Object System.Drawing.Imaging.ColorMatrix -ArgumentList (,$m)))
    $g.Clear([System.Drawing.Color]::White)
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $dw, $dh), 0, 0, $z.W, $z.H,
      [System.Drawing.GraphicsUnit]::Pixel, $ia)
    $g.Dispose(); $src.Dispose()
    $dst.Save($viewPng, [System.Drawing.Imaging.ImageFormat]::Png)
    $dst.Dispose()
    # 3. OCR
    $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($viewPng)) ([Windows.Storage.StorageFile])
    $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    try {
      $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
      $sb = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
      $res = Await ($engine.RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])
    } finally { $stream.Dispose() }
    # une ligne par texte lu : "L x y largeur hauteur texte" en pixels de l'écran
    $lines = @()
    foreach ($l in @($res.Lines)) {
      $x1 = [double]::MaxValue; $y1 = [double]::MaxValue; $x2 = 0.0; $y2 = 0.0
      foreach ($wd in @($l.Words)) {
        $b = $wd.BoundingRect
        $x1 = [Math]::Min($x1, [double]$b.X); $y1 = [Math]::Min($y1, [double]$b.Y)
        $x2 = [Math]::Max($x2, [double]$b.X + [double]$b.Width); $y2 = [Math]::Max($y2, [double]$b.Y + [double]$b.Height)
      }
      if ($x1 -eq [double]::MaxValue) { continue }
      $lines += ("L`t{0}`t{1}`t{2}`t{3}`t{4}" -f [int]($x1 / $zoom + $z.X), [int]($y1 / $zoom + $z.Y),
        [int](($x2 - $x1) / $zoom), [int](($y2 - $y1) / $zoom), [string]$l.Text)
    }
    $ms = [int]((Get-Date) - $t0).TotalMilliseconds
    $txt = ($lines -join "`n")
    # 4. résultat : "horodatage durée_ms" puis les lignes lues (écriture atomique)
    Set-Content -Path $tmpFile -Value (("{0} {1}" -f [DateTimeOffset]::Now.ToUnixTimeMilliseconds(), $ms) + "`n" + $txt) -Encoding UTF8
    Move-Item -Force $tmpFile $outFile
  } catch {
    Say ("ERREUR: " + $_.Exception.Message)
    Start-Sleep -Milliseconds 1000
  }
  # attente jusqu'au prochain tour, en tenant l'overlay à jour (l'app y écrit le résultat décodé)
  do {
    Update-Overlay $z
    Start-Sleep -Milliseconds 100
  } while (((Get-Date) - $t0).TotalMilliseconds -lt $z.Ms)
}
try { $form.Close(); $form.Dispose() } catch {}
