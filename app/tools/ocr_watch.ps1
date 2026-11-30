# Versecraft — lecture des captures d'écran du jeu avec l'OCR intégré de Windows 10/11
# Lance en arrière-plan (fenêtre cachée) par l'app. Lecture seule : aucun fichier du jeu n'est modifié.
#   -Dir   : dossier des captures (…\StarCitizen\LIVE\screenshots)
#   -Data  : dossier data de l'app (résultats, captures déjà lues, signal de vie)
#   -Mode  : "watch" = seulement les nouvelles captures ; "once" = toutes les captures du dossier puis quitte
param([string]$Dir, [string]$Data, [string]$Mode = "watch")

$ErrorActionPreference = 'Stop'
$out      = Join-Path $Data 'ocr_resultats.txt'
$seenFile = Join-Path $Data 'ocr_vus.txt'
$hb       = Join-Path $Data 'ocr_heartbeat.txt'
$stop     = Join-Path $Data 'ocr_stop.txt'
$status   = Join-Path $Data 'ocr_statut.txt'

function Say($msg) { Set-Content -Path $status -Value $msg -Encoding UTF8 }

try {
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
  $null = [Windows.Storage.FileAccessMode, Windows.Storage, ContentType = WindowsRuntime]
  $null = [Windows.Storage.Streams.IRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]
  $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Globalization.Language, Windows.Foundation, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.SoftwareBitmap, Windows.Graphics, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapTransform, Windows.Graphics, ContentType = WindowsRuntime]
  $null = [Windows.Graphics.Imaging.BitmapBounds, Windows.Graphics, ContentType = WindowsRuntime]
} catch { Say "ERREUR: composants WinRT indisponibles ($($_.Exception.Message))"; exit 1 }

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
})[0]
function Await($op, [Type]$t) {
  $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op))
  $task.Wait(-1) | Out-Null
  return $task.Result
}

# Moteur OCR : anglais (interface du jeu) sinon langue du profil Windows
$engine = $null
try { $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage((New-Object Windows.Globalization.Language 'en-US')) } catch {}
if (-not $engine) { $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages() }
if (-not $engine) { Say "ERREUR: aucun moteur OCR Windows (ajoute une langue avec la reconnaissance de texte)"; exit 1 }

# Lignes OCR d'un bitmap -> "y<TAB>x<TAB>texte" en coordonnées de l'image d'origine (÷ zoom, + décalage)
function Read-Lines($bmp, [double]$z, [double]$ox, [double]$oy, [bool]$words = $false) {
  $res = Await ($engine.RecognizeAsync($bmp)) ([Windows.Media.Ocr.OcrResult])
  $out = @()
  foreach ($l in @($res.Lines)) {
    if ($words) {
      # un élément par mot, x = CENTRE du mot (pour ranger les nombres dans les colonnes d'un tableau)
      foreach ($wd in @($l.Words)) {
        $b = $wd.BoundingRect
        $out += ("{0}`t{1}`t{2}" -f [int]([double]$b.Y / $z + $oy), [int](([double]$b.X + [double]$b.Width / 2) / $z + $ox), [string]$wd.Text)
      }
      continue
    }
    # coin haut-gauche de la ligne = plus petit X / Y de ses mots (un mot à la fois : pas d'indexation WinRT)
    $x = [double]::MaxValue; $y = [double]::MaxValue
    foreach ($wd in @($l.Words)) {
      $b = $wd.BoundingRect
      if ([double]$b.X -lt $x) { $x = [double]$b.X }
      if ([double]$b.Y -lt $y) { $y = [double]$b.Y }
    }
    if ($x -eq [double]::MaxValue) { continue }
    $out += ("{0}`t{1}`t{2}" -f [int]($y / $z + $oy), [int]($x / $z + $ox), [string]$l.Text)
  }
  return $out
}

function Get-Bitmap($dec, [double]$z, $bounds) {
  $w = [double]$dec.PixelWidth; $h = [double]$dec.PixelHeight
  $tf = New-Object Windows.Graphics.Imaging.BitmapTransform
  $tf.ScaledWidth = [uint32][Math]::Floor($w * $z)
  $tf.ScaledHeight = [uint32][Math]::Floor($h * $z)
  $tf.InterpolationMode = [Windows.Graphics.Imaging.BitmapInterpolationMode]::Fant
  if ($bounds) { $tf.Bounds = $bounds }
  return Await ($dec.GetSoftwareBitmapAsync(
      [Windows.Graphics.Imaging.BitmapPixelFormat]::Bgra8, [Windows.Graphics.Imaging.BitmapAlphaMode]::Premultiplied,
      $tf, [Windows.Graphics.Imaging.ExifOrientationMode]::IgnoreExifOrientation,
      [Windows.Graphics.Imaging.ColorManagementMode]::DoNotColorManage)) ([Windows.Graphics.Imaging.SoftwareBitmap])
}

# Découpe une zone, l'agrandit et la passe en noir sur blanc : le texte blanc des badges colorés
# devient noir, tout le reste (fonds teal/violet/jaune, décor) devient blanc. Puis OCR.
Add-Type -AssemblyName System.Drawing
$tmpPng = Join-Path $Data 'ocr_zone.png'
function Band-Lines([string]$path, [double]$x0, [double]$y0, [double]$bw, [double]$bh, [double]$z,
                    [double]$k = -5.0, [double]$off = 4.0, [bool]$words = $false) {
  $src = New-Object System.Drawing.Bitmap $path
  try {
    $x0 = [Math]::Max(0, $x0); $y0 = [Math]::Max(0, $y0)
    $bw = [Math]::Min($bw, $src.Width - $x0); $bh = [Math]::Min($bh, $src.Height - $y0)
    $dw = [int]($bw * $z); $dh = [int]($bh * $z)
    $dst = New-Object System.Drawing.Bitmap $dw, $dh
    $g = [System.Drawing.Graphics]::FromImage($dst)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    # sortie = 5 * gris - 4 puis inversé : gris >= 0.8 (texte blanc) -> noir ; gris <= 0.6 -> blanc
    $m = [single[][]]@(
      [single[]]@(($k * 0.299), ($k * 0.299), ($k * 0.299), 0, 0),
      [single[]]@(($k * 0.587), ($k * 0.587), ($k * 0.587), 0, 0),
      [single[]]@(($k * 0.114), ($k * 0.114), ($k * 0.114), 0, 0),
      [single[]]@(0, 0, 0, 1, 0),
      [single[]]@($off, $off, $off, 0, 1))
    $cm = New-Object System.Drawing.Imaging.ColorMatrix -ArgumentList (,$m)
    $ia = New-Object System.Drawing.Imaging.ImageAttributes
    $ia.SetColorMatrix($cm)
    $g.Clear([System.Drawing.Color]::White)
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $dw, $dh), [single]$x0, [single]$y0, [single]$bw, [single]$bh,
      [System.Drawing.GraphicsUnit]::Pixel, $ia)
    $g.Dispose()
    $dst.Save($tmpPng, [System.Drawing.Imaging.ImageFormat]::Png)
    $dst.Dispose()
  } finally { $src.Dispose() }
  $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($tmpPng)) ([Windows.Storage.StorageFile])
  $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
  try {
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    return @(Read-Lines (Get-Bitmap $dec 1.0 $null) $z $x0 $y0 $words)
  } finally { $stream.Dispose() }
}

# Ligne « Capacity: 1.00SCU » de l'infobulle (pas le compteur « CAPACITY: 262/5000 SCU » de l'écran)
function Find-Cap($ls) {
  foreach ($ln in $ls) {
    $t = ($ln -split "`t", 3)[2]
    if ($t -match '/') { continue }
    if ($t -cmatch 'apacit' -or $t -match '^\W*cap[\w,.]{0,5}[:;.]\s*\S*[s5]c') { return $ln }
  }
  return $null
}

function Ocr-File([string]$path) {
  $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
  $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
  try {
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $max = [double][Windows.Media.Ocr.OcrEngine]::MaxImageDimension
    $w = [double]$dec.PixelWidth; $h = [double]$dec.PixelHeight
    $scale = [Math]::Min(1.0, $max / [Math]::Max($w, $h))
    # 1re passe : image entière, pour trouver l'infobulle (« Capacity: »)
    $lines = @(Read-Lines (Get-Bitmap $dec $scale $null) $scale 0 0)
    # 2e passe : zoom x3 sur l'infobulle et la case survolée (petit texte coloré mieux lu)
    # Écran de raffinerie : tableau des commandes relu mot par mot (texte gris clair -> noir, x2)
    $refinery = $false
    foreach ($ln in $lines) { if ((($ln -split "`t", 3)[2]) -match 'REFINE?MENT|RAFFIN') { $refinery = $true; break } }
    if ($refinery) {
      try {
        $rw = @(Band-Lines $path ($w * 0.25) ($h * 0.18) ($w * 0.70) ($h * 0.62) 3.0 -4.0 2.4 $true)
        $lines += "@@WORDS"
        $lines += $rw
      } catch { $lines += ("@@WORDSERR`t" + $_.Exception.Message) }
      return $lines
    }
    $cap = Find-Cap $lines
    if (-not $cap) {
      # infobulle sur un fond chargé (cristaux…) : relire la moitié droite en noir sur blanc, x2
      try {
        $tl = @(Band-Lines $path ($w * 0.40) ($h * 0.12) ($w * 0.60) ($h * 0.80) 2.0)
        $lines += $tl
        $cap = Find-Cap $tl
      } catch {}
    }
    if ($cap) {
      try {
        $p = $cap -split "`t", 3
        $cy = [double]$p[0]; $cx = [double]$p[1]
        $z = 3.0
        $x0 = [Math]::Max(0, $cx - 520); $y0 = [Math]::Max(0, $cy - 90)
        $x1 = [Math]::Min($w, $cx + 980); $y1 = [Math]::Min($h, $cy + 150)
        $zb = New-Object Windows.Graphics.Imaging.BitmapBounds
        $zb.X = [uint32]($x0 * $z); $zb.Y = [uint32]($y0 * $z)
        $zb.Width = [uint32](($x1 - $x0) * $z); $zb.Height = [uint32](($y1 - $y0) * $z)
        $zl = @(Read-Lines (Get-Bitmap $dec $z $zb) $z $x0 $y0)
        $lines += "@@ZOOM"
        $lines += $zl
      } catch { $lines += ("@@ZOOMERR`t" + $_.Exception.Message) }
      # 3e passe : la ligne « Nom | qualité | quantité » seule, x4, en noir sur blanc (texte clair isolé)
      try {
        $bl = Band-Lines $path ($cx - 30) ($cy + 8) 760 80 4.0
        $lines += "@@BAND"
        $lines += $bl
      } catch { $lines += ("@@BANDERR`t" + $_.Exception.Message) }
    }
    return $lines
  } finally { $stream.Dispose() }
}

# "watch" : ignore les captures déjà présentes et celles déjà lues ; "once" : relit tout le dossier
$seen = @{}
if ($Mode -eq 'watch' -and (Test-Path $seenFile)) { Get-Content $seenFile -Encoding UTF8 | ForEach-Object { $seen[$_] = 1 } }

function Images { Get-ChildItem -Path $Dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(jpe?g|png|bmp)$' } | Sort-Object LastWriteTime }

if (-not (Test-Path $Dir)) { Say "ERREUR: dossier introuvable : $Dir"; exit 1 }
if (Test-Path $stop) { Remove-Item $stop -ErrorAction SilentlyContinue }

# En mode surveillance, les captures déjà présentes ne sont pas relues
if ($Mode -eq 'watch') {
  Images | ForEach-Object { $seen[$_.Name] = 1 }
}
Say ("ACTIF: " + $Mode + " " + $Dir)

$total = 0
while ($true) {
  if (Test-Path $stop) { break }
  if ($Mode -eq 'watch') {
    if (-not (Test-Path $hb)) { break }
    if (((Get-Date) - (Get-Item $hb).LastWriteTime).TotalSeconds -gt 25) { break }   # l'app est fermée
  }
  foreach ($img in @(Images)) {
    if ($seen[$img.Name]) { continue }
    Start-Sleep -Milliseconds 500   # laisser le jeu finir d'écrire l'image
    try { $lines = @(Ocr-File $img.FullName); $block = @(("@@IMAGE`t" + $img.Name)) + $lines + @("@@END") }
    catch { $block = @(("@@IMAGE`t" + $img.Name), ("@@ERROR`t" + $_.Exception.Message), "@@END") }
    Add-Content -Path $out -Value $block -Encoding UTF8
    $seen[$img.Name] = 1
    Add-Content -Path $seenFile -Value $img.Name -Encoding UTF8
    $total++
  }
  if ($Mode -ne 'watch') { break }
  Start-Sleep -Seconds 2
}
Say ("ARRET`t" + $total)
