@ECHO OFF
REM Usage: RAMTEST logfile
REM Use the RAMDrive detected during AUTOEXEC.BAT.
IF "%BOOT_DRIVE%"=="" GOTO FAIL
IF "%RAM_DRIVE%"=="" GOTO FAIL
IF "%RAM_DRIVE%"=="%BOOT_DRIVE%" GOTO FAIL
ECHO Using RAMDrive %RAM_DRIVE%
ECHO Using RAMDrive %RAM_DRIVE% >> %1
ECHO Checking that RAMDrive and HDD work directories are empty
IF EXIST %RAM_DRIVE%\DOS\NUL GOTO FAIL
IF EXIST %RAM_DRIVE%\*.* GOTO FAIL
IF EXIST %BOOT_DRIVE%\BACKUP\NUL GOTO FAIL
IF EXIST %BOOT_DRIVE%\RESTORED\NUL GOTO FAIL

ECHO Creating RAMDrive DOS directory
MD %RAM_DRIVE%\DOS
IF NOT EXIST %RAM_DRIVE%\DOS\NUL GOTO FAIL
ECHO Copying DOS payload to RAMDrive
XCOPY %BOOT_DRIVE%\DOS\*.* %RAM_DRIVE%\DOS\ /S /E /V >> %1
IF ERRORLEVEL 1 GOTO FAIL
ECHO RAMDrive copy completed
ECHO RAMDrive copy completed >> %1

ECHO Backing up RAMDrive to %BOOT_DRIVE%
BACKUP.COM %RAM_DRIVE%\*.* %BOOT_DRIVE% /S >> %1
IF ERRORLEVEL 1 GOTO FAIL
IF NOT EXIST %BOOT_DRIVE%\BACKUP\BACKUP.001 GOTO FAIL
IF NOT EXIST %BOOT_DRIVE%\BACKUP\CONTROL.001 GOTO FAIL
ECHO Backup completed
ECHO Backup completed >> %1

ECHO Deleting RAMDrive payload
DELTREE /Y %RAM_DRIVE%\DOS >> %1
IF ERRORLEVEL 1 GOTO FAIL
IF EXIST %RAM_DRIVE%\DOS\NUL GOTO FAIL
IF EXIST %RAM_DRIVE%\*.* GOTO FAIL
ECHO RAMDrive contents deleted
ECHO RAMDrive contents deleted >> %1

ECHO Restoring RAMDrive payload
RESTORE.COM %BOOT_DRIVE% %RAM_DRIVE%\*.* /S >> %1
IF ERRORLEVEL 1 GOTO FAIL
IF NOT EXIST %RAM_DRIVE%\DOS\NUL GOTO FAIL
ECHO Restore completed
ECHO Restore completed >> %1

ECHO Preparing HDD readback directory
MD %BOOT_DRIVE%\RESTORED
IF NOT EXIST %BOOT_DRIVE%\RESTORED\NUL GOTO FAIL
ECHO Copying restored payload to HDD for binary comparison
XCOPY %RAM_DRIVE%\DOS\*.* %BOOT_DRIVE%\RESTORED\ /S /E /V >> %1
IF ERRORLEVEL 1 GOTO FAIL
%BOOT_DRIVE%
CD \
ECHO RAMDrive round trip completed
ECHO RAMDrive round trip completed >> %1
GOTO END

:FAIL
%BOOT_DRIVE%
CD \
ECHO RAMDrive round trip FAILED
ECHO RAMDrive round trip FAILED >> %1
:END
