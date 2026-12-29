@ECHO OFF
REM Usage: CALL NORAMDRV.BAT logfile
REM Invert FINDDISK: fail when no RAMDrive is found.
ECHO Checking that RAMDrive exists
FINDDISK RAMDRIVE >> %1
IF ERRORLEVEL 1 GOTO PASS

ECHO Assertion failed, no RAMDrive found
FIND "__ASSERT_NEVER_MATCH__" NUL > NUL
GOTO END

:PASS
FIND ":PASS" \ASSERTRS\NORAMDRV.BAT > NUL

:END
