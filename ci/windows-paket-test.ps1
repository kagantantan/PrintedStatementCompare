# Kurulumsuz Windows paketini uctan uca dener (GitHub'in Windows makinesinde):
#   paketi Turkce karakterli ve bosluklu bir klasore acar,
#   PATH'te Node yokken Baslat.bat ile uygulamayi baslatir,
#   arayuzun sunuldugunu ve ornek ekstrelerin karsilastirildigini dogrular,
#   Baslat.bat'in hata mesajlarini (port dolu, paket eksik) dener.
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path "$PSScriptRoot\..").Path
$port = 8795
$kalan = 0
# Kalan denetimler ve beklenmeyen hatalar GitHub'da not olarak da gorunur (gunluk acilmadan okunabilsin diye).
function Not-Yaz([string]$duzey, [string]$metin) {
    $tek = ($metin -replace "`r", '' -replace "`n", '%0A')
    if ($tek.Length -gt 1500) { $tek = $tek.Substring(0, 1500) }
    Write-Host "::$duzey title=Paket testi::$tek"
}
function Denet([string]$ad, [bool]$tamam, [string]$ayrinti = '') {
    if (-not $tamam) { $script:kalan++; Not-Yaz 'error' "KALDI: $ad $ayrinti" }
    Write-Host ("[{0}] {1} {2}" -f $(if ($tamam) { 'OK' } else { 'XX' }), $ad, $ayrinti)
}
function Gunluk-Not() {
    $yol = Join-Path $script:uyg 'baslat.log'
    if (Test-Path $yol) { Not-Yaz 'notice' ("baslat.log: " + ((Get-Content $yol | Select-Object -First 30) -join "`n")) }
}
trap {
    Not-Yaz 'error' "Beklenmeyen hata ($($_.InvocationInfo.ScriptLineNumber). satir): $_"
    Gunluk-Not
    exit 1
}

# --- Paketi ac: kullanici klasorlerinde bosluk ve Turkce harf olabilir
$taban = Join-Path $env:RUNNER_TEMP 'Kullanıcı Klasörü\Ekstre Testi'
New-Item -ItemType Directory -Force $taban | Out-Null
Expand-Archive -Path "$repo\dist\ekstre-karsilastir-windows.zip" -DestinationPath $taban -Force
$uyg = Join-Path $taban 'ekstre-karsilastir'
Denet 'Zip acildi' (Test-Path "$uyg\Baslat.bat") $uyg
Denet 'Pakette Node var' (Test-Path "$uyg\node\node.exe") (& "$uyg\node\node.exe" -v)
Denet 'Pakette bagimliliklar var' (Test-Path "$uyg\uygulama\node_modules\tsx\dist\cli.mjs")
Denet 'Pakette gelistirme araclari yok' (-not (Test-Path "$uyg\uygulama\node_modules\vitest"))
$boyut = [math]::Round((Get-Item "$repo\dist\ekstre-karsilastir-windows.zip").Length / 1MB)
Denet 'Zip boyutu makul' ($boyut -lt 200) "$boyut MB"

function Bat-Calistir([string]$arguman) {
    Push-Location $uyg
    try { return (cmd.exe /c "echo.| Baslat.bat $arguman" 2>&1 | Out-String) } finally { Pop-Location }
}

# --- Node kurulu olmayan makine: PATH'te Node yok, yalnizca paketteki Node
$eskiPath = $env:PATH
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot"
$env:EKSTRE_TARAYICI_ACMA = '1'
$env:EKSTRE_AYAR_KLASORU = Join-Path $env:RUNNER_TEMP 'ekstre-ayar'
Denet 'PATH''te Node yok' (-not (Get-Command node -ErrorAction SilentlyContinue))

$surec = Start-Process cmd.exe -ArgumentList '/c', "Baslat.bat $port > baslat.log 2>&1" -WorkingDirectory $uyg -PassThru -WindowStyle Hidden
$adres = "http://127.0.0.1:$port"
$hazir = $false
for ($i = 0; $i -lt 90 -and -not $hazir; $i++) {
    Start-Sleep -Seconds 1
    try { $saglik = Invoke-RestMethod "$adres/api/v1/saglik" -TimeoutSec 3; $hazir = $true } catch { }
}
Denet 'Node kurulu olmayan makinede Baslat.bat ile acildi' $hazir "$i sn"

try {
    if ($hazir) {
        Denet 'Surum bildiriliyor' ($saglik.durum -eq 'ayakta') $saglik.surum
        $sayfa = Invoke-WebRequest "$adres/" -UseBasicParsing
        Denet 'Arayuz sunuluyor' ($sayfa.Content -match 'id="kok"')

        function Ornek([string]$ad) { @{ ad = $ad; pdf_base64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$uyg\uygulama\ornekler\$ad")) } }
        $govde = @{ mod = 'donusum'; llm = $false; a = (Ornek 'ekstre-eski.pdf'); b = (Ornek 'ekstre-yeni.pdf') } | ConvertTo-Json -Depth 5
        $rapor = Invoke-RestMethod "$adres/api/karsilastir" -Method Post -ContentType 'application/json' -Body $govde -TimeoutSec 120
        $kritik = @($rapor.bulgular | Where-Object { $_.onem -eq 'kritik' }).Count
        $gorsel = @($rapor.farklar | Where-Object { $_.tur -eq 'gorsel' }).Count
        Denet 'Ornek ekstreler karsilastirildi' ($rapor.hukum.durum -eq 'sorun' -and $kritik -eq 4) $rapor.hukum.metin
        Denet 'Goruntu farki paketten calisiyor (eksik logo)' ($gorsel -gt 0) "$gorsel bolge; uyari: $($rapor.uyarilar -join ' ')"

        $ayni = @{ mod = 'donusum'; llm = $false; a = (Ornek 'ekstre-eski.pdf'); b = (Ornek 'ekstre-eski.pdf') } | ConvertTo-Json -Depth 5
        $temiz = Invoke-RestMethod "$adres/api/karsilastir" -Method Post -ContentType 'application/json' -Body $ayni -TimeoutSec 120
        Denet 'Ayni dosyada fark yok' ($temiz.hukum.durum -eq 'temiz')

        # Uygulama acikken ikinci kez baslatma: port dolu uyarisi
        $cikti = Bat-Calistir "$port"
        Denet 'Port doluyken uyari' ($cikti -match 'portu kullanimda') (($cikti -split "`n" | Where-Object { $_ -match 'HATA' }) -join ' ').Trim()
    }
} finally {
    if ($surec -and -not $surec.HasExited) { taskkill /T /F /PID $surec.Id 2>&1 | Out-Null }
    # Port bosalana ve node.exe birakilana kadar bekle (en cok 20 sn).
    for ($b = 0; $b -lt 20; $b++) {
        Start-Sleep -Seconds 1
        if (-not (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)) { break }
    }
}
if (-not $hazir) { Gunluk-Not }

# --- Paket eksik acilmissa (node klasoru yok) anlasilir mesaj
for ($b = 0; $b -lt 20; $b++) {
    try { Rename-Item "$uyg\node" 'node.yedek'; break } catch { Start-Sleep -Seconds 1 }
}
Denet 'Uygulama kapandi (node klasoru serbest)' (Test-Path "$uyg\node.yedek")
$cikti = Bat-Calistir ''
Denet 'Paket eksikse uyari' ($cikti -match 'Paket eksik') (($cikti -split "`n" | Where-Object { $_ -match 'HATA' }) -join ' ').Trim()
Rename-Item "$uyg\node.yedek" 'node'
$env:PATH = $eskiPath

Write-Host ''
if (Test-Path "$uyg\baslat.log") { Write-Host '--- baslat.log'; Get-Content "$uyg\baslat.log" | Select-Object -First 25 | Write-Host; Copy-Item "$uyg\baslat.log" "$repo\baslat.log" -Force }
if ($kalan -gt 0) { Gunluk-Not; Write-Host "$kalan denetim KALDI."; exit 1 }
Write-Host 'Paket testi gecti.'
# Acik cikis kodu: yoksa GitHub, son calisan komutun kodunu (yukaridaki bilerek hata veren deneme: 1) adimin sonucu sayar.
exit 0
