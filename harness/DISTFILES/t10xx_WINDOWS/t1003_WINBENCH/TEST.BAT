@ECHO OFF
%BOOT_DRIVE%
CD \

REM Make sure the necessary directories and environment are precreated
REM Normally not needed, except now that certain automated steps
REM must be run ahead in Windows, which need the directory structure to exist.
WMAKE -f TEST.MK prep
IF ERRORLEVEL 1 GOTO END

REM Install ZD WinBench 95
WIN C:\HARNESS\RUNEXIT /LOG C:\WINCMD\WINCMD.EXE C:\HARNESS\WB95INST.WCM

REM Configure ZD WinBench 95
COPY /Y C:\HARNESS\WB95.INI C:\WINDOWS\WB95.INI

REM Run the WinBench 95 benchmark
WIN C:\HARNESS\RUNEXIT /LOG C:\ZDBENCH\WB95\WB95.EXE AUTO C:\HARNESS\RUNSTAB.INI

WMAKE -f TEST.MK test
:END