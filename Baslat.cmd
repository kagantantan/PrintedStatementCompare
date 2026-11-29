@echo off
rem Ekstre Karsilastir: Windows icin cift tikla baslatici.
rem   Baslat.cmd            kurar (gerekirse), derler, uygulamayi acar ve tarayiciyi baslatir
rem   Baslat.cmd hazirla    yalnizca kurar ve derler; uygulamayi acmaz (otomatik denetim bunu kullanir)
setlocal
chcp 65001 >nul
title Ekstre Karşılaştır

rem Proje klasorune gec. "cd" ag yolunda (\\sunucu\paylasim\...) calismaz: cmd o zaman C:\Windows'ta kalir ve npm
rem orada package.json arar. "pushd" ag yoluna gecici bir surucu harfi baglar, yerel klasorde de aynen calisir.
pushd "%~dp0" 2>nul
if not "%errorlevel%"=="0" goto :klasor_yok
set "KONUM=%~dp0"
if "%KONUM:~0,2%"=="\\" echo Not: proje bir ağ klasöründe duruyor. Çalışır, ama kurulum yavaş olabilir; yerel diske çıkarmak daha iyidir.

rem ZIP acilmadan icinden calistirilirsa Windows yalnizca bu dosyayi gecici bir klasore cikarir; proje dosyalari yanimizda olmaz.
if not exist "package.json" goto :proje_yok

rem Hata denetimi hep sifirla karsilastirir: npm'in hata kodu negatif olabilir (or. -4058)
rem ve "errorlevel 1" sinamasi negatif kodu hata saymaz.
where node >nul 2>nul
if not "%errorlevel%"=="0" goto :node_yok

node -e "const [a,b]=process.versions.node.split('.').map(Number);process.exit(a>22||(a===22&&b>=13)?0:1)"
if not "%errorlevel%"=="0" goto :node_eski

if exist "node_modules\" goto :derle
echo.
echo Bağımlılıklar kuruluyor. Bu yalnızca ilk açılışta yapılır ve birkaç dakika sürebilir...
call npm install
if not "%errorlevel%"=="0" goto :kurulum_hatasi

:derle
echo.
echo Arayüz derleniyor...
call npm run build
if not "%errorlevel%"=="0" goto :derleme_hatasi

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

:klasor_yok
echo.
echo Proje klasörüne geçilemedi: %~dp0
echo ZIP dosyasını yerel diskte bir klasöre çıkarıp oradaki Baslat.cmd dosyasını çalıştırın.
goto :hata

:proje_yok
echo.
echo Proje dosyaları bu dosyanın yanında değil.
echo Büyük olasılıkla Baslat.cmd, ZIP dosyası açılmadan içinden çalıştırıldı.
echo.
echo Yapılacak: ZIP dosyasına sağ tıklayın, "Tümünü ayıkla" deyin,
echo sonra çıkan klasörün içindeki Baslat.cmd dosyasına çift tıklayın.
goto :hata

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
