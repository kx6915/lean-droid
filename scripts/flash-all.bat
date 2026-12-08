@echo off
rem flash-all.bat -- lean-droid one-click fastboot flash (Windows).
rem
rem !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
rem WARNING -- READ THIS BEFORE RUNNING:
rem   - This script ERASES ALL USER DATA (fastboot -w at the end).
rem     Back up everything first. Unlocking the bootloader already
rem     erases data; this script erases it again on first install.
rem   - Only run this on the device named in LEAN_DEVICE below.
rem     Flashing the wrong device's images can BRICK the phone.
rem   - Only run this from inside an extracted lean-droid fastboot
rem     package (the directory that contains boot.img, dtbo.img,
rem     vbmeta.img, vendor_boot.img, recovery.img, system.img and
rem     SHA256SUMS). Do NOT run it from another directory.
rem   - This is a TEMPLATE for Pixel devices, NOT verified on a real
rem     phone (v0.1, 2026-12-08). Partition names are the Pixel-generic
rem     set verified from LineageOS install guides. Per-device
rem     adaptation is REQUIRED: set LEAN_DEVICE, and delete / adjust
rem     the vendor_kernel_boot step if your device has no such
rem     partition. See docs\FLASHING.md.
rem !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
rem
rem Usage:
rem   cd lean-droid-<version>-<codename>-fastboot
rem   certutil -hashfile boot.img SHA256   (verify by hand, see below)
rem   adb -d reboot bootloader
rem   flash-all.bat
rem
rem What it does, in order:
rem   1. checks `fastboot` exists
rem   2. checks `fastboot devices` sees a phone
rem   3. reads `fastboot getvar product` and compares it with
rem      LEAN_DEVICE; mismatch -> exit, no flashing
rem   4. verifies every .img against SHA256SUMS with certutil;
rem      mismatch -> exit
rem   5. flashes dtbo, vbmeta, boot, vendor_boot,
rem      vendor_kernel_boot (only if the file exists),
rem      recovery, system -- in that order
rem   6. fastboot -w (wipe userdata) -- first install only
rem   7. fastboot reboot
rem
rem Any step that fails stops the script immediately (every fastboot
rem call is followed by an error check) and prints which step failed.
rem Do NOT re-run the script blindly after a failure; read the error
rem first (docs\FLASHING.md section 6).
setlocal EnableDelayedExpansion

rem ------------------------------------------------------------------
rem Per-device configuration -- CHANGE THIS for your device.
rem ------------------------------------------------------------------
rem Device codename this package is for. Default is the template
rem value for Pixel 7 (panther). Flashing any other device with this
rem value unchanged is refused by the check in step 3 below.
rem Valid examples (Pixel only, from LineageOS guides):
rem   panther = Pixel 7, cheetah = Pixel 7 Pro, lynx = Pixel 7a
rem   oriole = Pixel 6, raven = Pixel 6 Pro, bluejay = Pixel 6a
rem   redfin = Pixel 5, barbet = Pixel 5a
if "%LEAN_DEVICE%"=="" set LEAN_DEVICE=panther

rem Set to 0 to skip the wipe. First install must wipe; do NOT use
rem this script for upgrades (use recovery sideload instead,
rem see docs\FLASHING.md section 4).
if "%LEAN_WIPE%"=="" set LEAN_WIPE=1

echo lean-droid flash-all.bat
echo   device: %LEAN_DEVICE%
echo   wipe: %LEAN_WIPE% (1 = fastboot -w, first install)
echo.
echo WARNING: this will ERASE ALL USER DATA on the phone.
echo Press Ctrl-C now to stop. Continuing in 5 seconds...
timeout /t 5 /nobreak >nul

rem 1. fastboot exists?
echo ==^> checking fastboot
where fastboot >nul 2>&1
if errorlevel 1 (
  echo ERROR: fastboot not found. Install Google SDK Platform-Tools first.
  exit /b 1
)

rem 2. phone connected in fastboot mode?
echo ==^> checking fastboot devices
fastboot devices | findstr /r "fastboot" >nul
if errorlevel 1 (
  echo ERROR: no device in fastboot mode. Run "adb -d reboot bootloader" first, then check "fastboot devices".
  exit /b 1
)
fastboot devices

rem 3. codename check -- the most important safety check.
echo ==^> checking device codename (expecting %LEAN_DEVICE%)
for /f "tokens=2" %%A in ('fastboot getvar product 2^>^&1 ^| findstr /i "^product:"') do set PRODUCT=%%A
if "%PRODUCT%"=="" (
  echo ERROR: could not read device codename (fastboot getvar product returned nothing).
  exit /b 1
)
echo   device reports product: %PRODUCT%
if not "%PRODUCT%"=="%LEAN_DEVICE%" (
  echo ERROR: codename mismatch: package is for "%LEAN_DEVICE%" but phone reports "%PRODUCT%". Refusing to flash (cross-flashing bricks phones). Download the package for "%PRODUCT%" instead.
  exit /b 1
)

rem 4. files present?
echo ==^> checking package files
for %%F in (dtbo.img vbmeta.img boot.img vendor_boot.img recovery.img system.img) do (
  if not exist %%F (
    echo ERROR: missing required image: %%F
    exit /b 1
  )
)
if exist vendor_kernel_boot.img (
  echo   optional image present: vendor_kernel_boot.img
) else (
  echo   optional image absent, will skip: vendor_kernel_boot.img
)
if not exist SHA256SUMS (
  echo ERROR: missing SHA256SUMS. Do not flash a package without checksums.
  exit /b 1
)

rem 5. SHA256 verification -- every image must match.
rem    certutil -hashfile prints the hash on the second line; we
rem    compare it (case-insensitive) with the first field of the
rem    matching line in SHA256SUMS. Any mismatch stops the script.
echo ==^> verifying SHA256SUMS
for %%F in (dtbo.img vbmeta.img boot.img vendor_boot.img recovery.img system.img vendor_kernel_boot.img) do (
  if exist %%F (
    call :CHECK_SHA %%F
    if errorlevel 1 exit /b 1
  )
)
echo   SHA256 verification OK.
goto FLASH

:CHECK_SHA
rem %1 = filename. Sets errorlevel 1 on mismatch or missing entry.
set "F=%~1"
set "GOT="
for /f "skip=1 tokens=1" %%H in ('certutil -hashfile "%F%" SHA256 ^| findstr /v /c:"CertUtil"') do (
  if "!GOT!"=="" set "GOT=%%H"
)
if "!GOT!"=="" (
  echo ERROR: certutil could not hash %F%.
  exit /b 1
)
set "WANT="
for /f "tokens=1" %%W in ('findstr /i /c:"%F%" SHA256SUMS') do set "WANT=%%W"
if "!WANT!"=="" (
  echo ERROR: no SHA256 entry for %F% in SHA256SUMS.
  exit /b 1
)
if /i not "!GOT!"=="!WANT!" (
  echo ERROR: SHA256 mismatch for %F%.
  echo   expected: !WANT!
  echo   got:      !GOT!
  echo   Do not flash. Delete and re-download the package.
  exit /b 1
)
echo   %F%: OK
exit /b 0

:FLASH
rem 6. flash, in order. Do not reorder these steps.
rem    Partition notes (Pixel-generic, template):
rem      dtbo, vbmeta, boot, vendor_boot: Pixel-generic
rem      vendor_kernel_boot: Pixel 7 series only; skipped above if
rem        the file is absent. Flashing a non-existent partition
rem        fails the whole script, which is why it is conditional.
rem      recovery, system: Pixel-generic
rem    RK3588 boards and other non-Pixel devices have DIFFERENT
rem    partition names. Do NOT run this script on them unchanged.
echo ==^> flashing dtbo
fastboot flash dtbo dtbo.img || goto FAIL
echo ==^> flashing vbmeta
fastboot flash vbmeta vbmeta.img || goto FAIL
echo ==^> flashing boot
fastboot flash boot boot.img || goto FAIL
echo ==^> flashing vendor_boot
fastboot flash vendor_boot vendor_boot.img || goto FAIL
if exist vendor_kernel_boot.img (
  echo ==^> flashing vendor_kernel_boot
  fastboot flash vendor_kernel_boot vendor_kernel_boot.img || goto FAIL
) else (
  echo   skipping vendor_kernel_boot (no such image in this package)
)
echo ==^> flashing recovery
fastboot flash recovery recovery.img || goto FAIL
echo ==^> flashing system
fastboot flash system system.img || goto FAIL

rem 7. wipe (first install only).
if "%LEAN_WIPE%"=="1" (
  echo ==^> wiping userdata (fastboot -w)
  fastboot -w || goto FAIL
) else (
  echo   skipping wipe (LEAN_WIPE=0). Only do this if you know why.
)

rem 8. reboot.
echo ==^> rebooting
fastboot reboot || goto FAIL

echo.
echo Done. First boot is slow -- wait patiently, do not unplug.
echo Then check docs\FLASHING.md section 3.3 (version, Wi-Fi, calls, camera).
exit /b 0

:FAIL
echo ERROR: flashing failed at the step above. Do NOT re-run blindly; read docs\FLASHING.md section 6 first.
exit /b 1
