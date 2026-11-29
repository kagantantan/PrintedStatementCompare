@echo off
setlocal EnableExtensions
title Ekstre Karsilastir
rem Kurulumsuz Windows paketinin baslaticisi. Node paketin icindeki "node" klasorunde gelir;
rem bilgisayarda Node, npm, yonetici yetkisi ya da internet gerekmez.
rem   Baslat.bat          uygulamayi 8790 portunda acar ve tarayiciyi baslatir
rem   Baslat.bat 9000     baska port

rem Klasor bir ag paylasiminda olabilir (ornegin \\sunucu\profil\Downloads). "cd" ag adresine gecemez;
rem "pushd" gecici bir surucu harfi atayarak gecer. Kapanirken "popd" bu harfi geri birakir.
pushd "%~dp0" || (
  echo  [HATA] Uygulama klasorune gecilemedi.
  pause
  exit /b 1
)

if not "%~1"=="" set "EKSTRE_PORT=%~1"
if not defined EKSTRE_PORT set "EKSTRE_PORT=8790"

if not exist "uygulama\sunucu\src\index.ts" goto :paket_eksik
if not exist "node\node.exe" goto :paket_eksik

"node\node.exe" -v >nul 2>&1
if not "%errorlevel%"=="0" (
  echo.
  echo  [HATA] Paketteki Node calistirilamadi: node\node.exe
  echo         Kurum guvenlik yazilimi engelliyor olabilir. BT ekibine danisin.
  echo.
  pause
  popd
  exit /b 1
)

netstat -ano | findstr /r /c:":%EKSTRE_PORT% .*LISTENING" >nul
if "%errorlevel%"=="0" (
  echo.
  echo  [HATA] %EKSTRE_PORT% portu kullanimda. Uygulama zaten acik olabilir: http://127.0.0.1:%EKSTRE_PORT%/
  echo         Baska port icin:  Baslat.bat 9000
  echo.
  pause
  popd
  exit /b 1
)

echo.
echo  Ekstre Karsilastir baslatiliyor...
echo  Adres : http://127.0.0.1:%EKSTRE_PORT%/
echo  Kapatmak icin bu pencerede Ctrl+C ya da pencereyi kapatin.
echo.

rem Tarayici birkac saniye sonra acilir. Otomatik denetimde acilmasin diye EKSTRE_TARAYICI_ACMA tanimlanir.
if not defined EKSTRE_TARAYICI_ACMA start "" /b cmd /c "ping -n 5 127.0.0.1 >nul & start http://127.0.0.1:%EKSTRE_PORT%/"

rem --use-system-ca: kurum ici HTTPS sertifikalari Windows sertifika deposundan okunur (kurum LLM'i icin).
rem Yollar goreli verilir; calisma klasoru yukarida "pushd" ile ayarlandi.
"node\node.exe" --use-system-ca "uygulama\node_modules\tsx\dist\cli.mjs" "uygulama\sunucu\src\index.ts" --port %EKSTRE_PORT%
if not "%errorlevel%"=="0" (
  echo.
  echo  [HATA] Uygulama hata ile kapandi. Yukaridaki mesaja bakin.
  pause
)
popd
endlocal
goto :eof

:paket_eksik
echo.
echo  [HATA] Paket eksik: "node" ya da "uygulama" klasoru bulunamadi.
echo         Zip dosyasi acilmadan icinden calistirilmis olabilir. Zip'e sag tiklayip
echo         "Tumunu ayikla" deyin, sonra cikan klasordeki Baslat.bat dosyasina cift tiklayin.
echo         Klasoru tasidiysaniz "node" ve "uygulama" klasorlerini de birlikte tasiyin.
echo.
pause
popd
exit /b 1
