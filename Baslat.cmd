@echo off
rem Ekstre Karsilastir: Windows icin cift tikla baslatici.
rem   Baslat.cmd            kurar (gerekirse), derler, uygulamayi acar ve tarayiciyi baslatir
rem   Baslat.cmd hazirla    yalnizca kurar ve derler; uygulamayi acmaz (otomatik denetim bunu kullanir)
setlocal
chcp 65001 >nul
cd /d "%~dp0"
title Ekstre Karşılaştır

where node >nul 2>nul
if errorlevel 1 goto :node_yok

node -e "const [a,b]=process.versions.node.split('.').map(Number);process.exit(a>22||(a===22&&b>=13)?0:1)"
if errorlevel 1 goto :node_eski

if exist "node_modules\" goto :derle
echo.
echo Bağımlılıklar kuruluyor. Bu yalnızca ilk açılışta yapılır ve birkaç dakika sürebilir...
call npm install
if errorlevel 1 goto :kurulum_hatasi

:derle
echo.
echo Arayüz derleniyor...
call npm run build
if errorlevel 1 goto :derleme_hatasi

if /i "%~1"=="hazirla" goto :hazir

echo.
echo Uygulama açılıyor. Tarayıcı birkaç saniye içinde kendiliğinden açılır.
echo Açılmazsa şu adresi tarayıcıya yazın: http://127.0.0.1:8790
echo Kapatmak için bu pencereyi kapatın.
start "" /b cmd /c "timeout /t 5 /nobreak >nul & start http://127.0.0.1:8790"
call npm start
goto :bekle

:hazir
echo.
echo Hazır: kurulum ve derleme tamam.
exit /b 0

:node_yok
echo.
echo Node.js bulunamadı.
echo Node.js 22.13 ya da daha yenisini kurun, sonra bu dosyayı yeniden çalıştırın: https://nodejs.org
goto :hata

:node_eski
echo.
for /f "delims=" %%v in ('node -v') do echo Bu bilgisayardaki Node.js %%v eski.
echo Node.js 22.13 ya da daha yenisi gerekir: https://nodejs.org
goto :hata

:kurulum_hatasi
echo.
echo Kurulum başarısız oldu. İnternet ya da kurum paket deposu erişimini kontrol edin.
echo Kurum deposu kullanıyorsanız: npm config set registry ^<depo adresi^>
goto :hata

:derleme_hatasi
echo.
echo Arayüz derlenemedi. Yukarıdaki hata mesajına bakın.
goto :hata

:hata
if /i "%~1"=="hazirla" exit /b 1
echo.
pause
exit /b 1

:bekle
echo.
pause
