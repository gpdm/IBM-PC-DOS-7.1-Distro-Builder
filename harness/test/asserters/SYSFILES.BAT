@ECHO OFF
REM Assert that the three DOS system files are present on the target.
IF NOT EXIST %1\IBMBIO.COM GOTO FAIL
IF NOT EXIST %1\IBMDOS.COM GOTO FAIL
IF NOT EXIST %1\COMMAND.COM GOTO FAIL
ECHO System files present on %1
FIND ":END" \ASSERTRS\SYSFILES.BAT > NUL
GOTO END
:FAIL
ECHO Missing DOS system files on %1
FIND "__ASSERT_NEVER_MATCH__" NUL > NUL
:END
