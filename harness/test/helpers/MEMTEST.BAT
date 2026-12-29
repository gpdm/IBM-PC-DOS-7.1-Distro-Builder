@ECHO OFF
REM Usage: MEMTEST L|H N|U logfile N|Y
REM Run before WMAKE so DOS4GW cannot consume the XMS pool under test.
C:
CD \
IF NOT EXIST C:\LOGS\NUL MD C:\LOGS
IF NOT EXIST C:\LOGS\TEST\NUL MD C:\LOGS\TEST
IF NOT EXIST C:\LOGS\TEST\ARTIFACT\NUL MD C:\LOGS\TEST\ARTIFACT
VER > %3
FIND "7.1" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
MEM /C >> %3
IF ERRORLEVEL 1 GOTO FAIL

IF "%1"=="H" GOTO HIGH
FIND "The high memory area is available." %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
GOTO XMSTEST

:HIGH
FIND "PC DOS is resident in the high memory area." %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:XMSTEST
IF "%2"=="N" GOTO HITEST
FIND "EMM386" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:HITEST
REM HITEST always attempts HMA release even when reservation failed.
REM Only run it when DOS does not own the HMA.
IF "%1"=="H" GOTO XMS
HITEST.COM >> %3
IF ERRORLEVEL 1 GOTO FAIL

:XMS
XMSTEST.EXE >> %3
IF ERRORLEVEL 1 GOTO FAIL
FIND "Extended Memory Manager Found" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
FIND "XMM Test Completed" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

IF "%4"=="Y" GOTO RAM
FINDDISK RAMDRIVE >> %3
IF ERRORLEVEL 1 GOTO FAIL
FIND "no match" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
GOTO PASS

:RAM
CALL RAMTEST.BAT %3
FIND "RAMDrive round trip completed" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:PASS
ECHO Memory checks completed >> %3
GOTO END

:FAIL
ECHO Memory checks FAILED >> %3
:END
