@ECHO OFF
REM Usage: MEMTEST L|H N|U logfile N|Y
REM Run before WMAKE so DOS4GW cannot consume the XMS pool under test.
ECHO Preparing memory test log directories
C:
CD \
ECHO Checking C:\LOGS
IF NOT EXIST C:\LOGS\NUL MD C:\LOGS
ECHO Checking C:\LOGS\TEST
IF NOT EXIST C:\LOGS\TEST\NUL MD C:\LOGS\TEST
ECHO Checking C:\LOGS\TEST\ARTIFACT
IF NOT EXIST C:\LOGS\TEST\ARTIFACT\NUL MD C:\LOGS\TEST\ARTIFACT
ECHO Checking PC DOS version
VER > %3
FIND "7.1" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
ECHO Recording resident drivers and memory layout
MEM /C >> %3
IF ERRORLEVEL 1 GOTO FAIL

ECHO Checking HMA ownership
IF "%1"=="H" GOTO HIGH
FIND "The high memory area is available." %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
GOTO XMSTEST

:HIGH
FIND "PC DOS is resident in the high memory area." %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:XMSTEST
ECHO Checking EMM386 when requested
IF "%2"=="N" GOTO HITEST
FIND "EMM386" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:HITEST
REM HITEST always attempts HMA release even when reservation failed.
REM Only run it when DOS does not own the HMA.
IF "%1"=="H" GOTO XMS
ECHO Running Microsoft HMA test
HITEST.COM >> %3
IF ERRORLEVEL 1 GOTO FAIL

:XMS
ECHO Running Microsoft XMS allocation and data integrity test
XMSTEST.EXE >> %3
IF ERRORLEVEL 1 GOTO FAIL
FIND "Extended Memory Manager Found" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
FIND "XMM Test Completed" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

IF "%4"=="Y" GOTO RAM
ECHO Checking that no RAMDrive exists
FINDDISK RAMDRIVE >> %3
IF ERRORLEVEL 1 GOTO FAIL
FIND "no match" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL
GOTO PASS

:RAM
ECHO Running RAMDrive backup and restore test
CALL RAMTEST.BAT %3
FIND "RAMDrive round trip completed" %3 > NUL
IF ERRORLEVEL 1 GOTO FAIL

:PASS
ECHO Memory checks completed
ECHO Memory checks completed >> %3
GOTO END

:FAIL
ECHO Memory checks FAILED
ECHO Memory checks FAILED >> %3
:END
