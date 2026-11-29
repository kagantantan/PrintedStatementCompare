@echo off
rem Kurulumsuz Windows paketini uretir: dist\ekstre-karsilastir-windows.zip
rem Gerekenler (yalniz paketi uretecek makinede): Node 22.13+ ve npm paket deposuna erisim.
rem Pakete bu makinedeki node.exe eklenir; kullanicinin makinesinde Node gerekmez.
rem Paket Windows'a ozgudur (node.exe ve cizim kutuphanesi); bu yuzden Windows'ta uretilir.
setlocal EnableExtensions
cd /d "%~dp0"
set "HEDEF=dist\ekstre-karsilastir"

echo [1/6] Bagimliliklar kuruluyor ve arayuz derleniyor...
call npm ci --no-audit --no-fund || goto :hata
call npm run build || goto :hata

echo [2/6] Klasor hazirlaniyor...
if exist dist rmdir /s /q dist
mkdir "%HEDEF%\uygulama" || goto :hata
mkdir "%HEDEF%\node" || goto :hata
copy /y package.json "%HEDEF%\uygulama\" >nul || goto :hata
copy /y package-lock.json "%HEDEF%\uygulama\" >nul || goto :hata
copy /y README.md "%HEDEF%\uygulama\" >nul || goto :hata
robocopy sunucu\src "%HEDEF%\uygulama\sunucu\src" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :hata
robocopy arayuz\dist "%HEDEF%\uygulama\arayuz\dist" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :hata
robocopy ornekler "%HEDEF%\uygulama\ornekler" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :hata
robocopy docs "%HEDEF%\uygulama\docs" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :hata

echo [3/6] Calisma zamani bagimliliklari kuruluyor (gelistirme araclari haric)...
pushd "%HEDEF%\uygulama"
call npm ci --omit=dev --no-audit --no-fund || (popd & goto :hata)
popd

echo [4/6] Node pakete ekleniyor...
set "NODEEXE="
for /f "delims=" %%n in ('where node.exe') do if not defined NODEEXE set "NODEEXE=%%n"
if not defined NODEEXE goto :hata
copy /y "%NODEEXE%" "%HEDEF%\node\node.exe" >nul || goto :hata
for %%i in ("%NODEEXE%") do if exist "%%~dpiLICENSE" copy /y "%%~dpiLICENSE" "%HEDEF%\node\LICENSE" >nul
"%HEDEF%\node\node.exe" -v || goto :hata

echo [5/6] Baslatici ekleniyor ve paket deneniyor...
copy /y dagitim\Baslat.bat "%HEDEF%\" >nul || goto :hata
copy /y dagitim\BENIOKU.txt "%HEDEF%\" >nul || goto :hata
rem Paketteki Node, paketteki bagimliliklarla uygulamanin surum denetimini gecebiliyor mu?
"%HEDEF%\node\node.exe" --use-system-ca -e "process.exit(0)" || goto :hata
if not exist "%HEDEF%\uygulama\node_modules\tsx\dist\cli.mjs" goto :hata

echo [6/6] Zip olusturuluyor...
powershell -NoProfile -Command "Compress-Archive -Path '%HEDEF%' -DestinationPath 'dist\ekstre-karsilastir-windows.zip' -Force" || goto :hata

echo.
echo Hazir: dist\ekstre-karsilastir-windows.zip
exit /b 0

:hata
echo.
echo [HATA] Paketleme basarisiz.
exit /b 1
