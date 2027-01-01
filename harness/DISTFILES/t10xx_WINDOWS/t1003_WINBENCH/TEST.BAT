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
REM Save away RUNEXIT log before we do the next unattended RUNEXIT for the benchmark
REM NOTE: WB95INST.WCM creates %BOOT_DRIVE%\LOGS\TEST\ARTIFACT\WB95INST.LOG already,
REM       that's why the current RUNEXIT.LOG needs to be appended to it
TYPE C:\RUNEXIT.LOG >> %BOOT_DRIVE%\LOGS\TEST\ARTIFACT\WB95INST.LOG

REM Configure ZD WinBench 95
COPY /Y C:\HARNESS\WB95.INI C:\WINDOWS\WB95.INI

REM Run the WinBench 95 benchmark
WIN C:\HARNESS\RUNEXIT /LOG C:\ZDBENCH\WB95\WB95.EXE AUTO C:\HARNESS\RUNSTAB.INI
REM And again, saving away the RUNEXIT log.
REM And again, append to the target, as  %BOOT_DRIVE%\LOGS\TEST\ARTIFACT\WBRESULT.LOG
REM is created by the actual WinBench benchmark run.
TYPE C:\RUNEXIT.LOG >> %BOOT_DRIVE%\LOGS\TEST\ARTIFACT\WBRESULT.LOG

WMAKE -f TEST.MK test
:END