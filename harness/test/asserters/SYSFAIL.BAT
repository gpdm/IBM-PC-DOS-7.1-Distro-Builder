@ECHO OFF
REM Assert that SYS rejects the formatted FAT32 target.
IF NOT EXIST A:\SYS.COM GOTO MISSING
A:\SYS.COM %1
IF ERRORLEVEL 1 GOTO PASS
ECHO SYS unexpectedly succeeded on %1
GOTO FAIL
:MISSING
ECHO Missing SYS.COM on A:
:FAIL
FIND "__ASSERT_NEVER_MATCH__" NUL > NUL
GOTO END
:PASS
ECHO SYS failed as expected on %1
FIND ":PASS" A:\ASSERTRS\SYSFAIL.BAT > NUL
:END
