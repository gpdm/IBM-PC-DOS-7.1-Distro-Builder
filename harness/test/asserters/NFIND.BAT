@ECHO OFF
REM ---------------------------------------------------------------------------
REM NFIND.BAT - negative FIND assertion helper
REM
REM Usage: CALL NFIND.BAT file "text"
REM
REM Passes when FIND does not find the requested text in the file.
REM Fails when the text is found, or when FIND itself fails.
REM
REM Inverts FIND's normal success semantics:
REM   FIND 0  = text found      -> assertion FAIL
REM   FIND 1  = text not found  -> assertion PASS
REM   FIND 2+ = FIND error      -> assertion FAIL
REM ---------------------------------------------------------------------------

REM PC DOS COMMAND.COM splits quoted text into separate batch parameters.
REM Keep the filename and join the remaining parameters into the search text.
SET NFIND_FILE=%1
SHIFT
SET NFIND_TEXT=%1

:LOOP
SHIFT
IF [%1]==[] GOTO SEARCH
SET NFIND_TEXT=%NFIND_TEXT% %1
GOTO LOOP

:SEARCH
FIND %NFIND_TEXT% %NFIND_FILE% > NUL

IF ERRORLEVEL 2 GOTO FIND_ERROR
IF ERRORLEVEL 1 GOTO PASS

ECHO Assertion failed, unexpected text found: %NFIND_TEXT%
GOTO FAIL

:FIND_ERROR
ECHO Assertion failed, FIND could not inspect: %NFIND_FILE%
GOTO FAIL

:PASS
SET NFIND_FILE=
SET NFIND_TEXT=
REM Targeting basic DOS compatability. We can't use EXIT /B with a proper exit code, because it is not supported.
REM FIND returns zero when the known label is found.
FIND ":PASS" \ASSERTRS\NFIND.BAT > NUL
GOTO END

:FAIL
SET NFIND_FILE=
SET NFIND_TEXT=
REM Targeting basic DOS compatability. We can't use EXIT /B with a proper exit code, because it is not supported.
REM Instead, we use a dummy FIND command to return a non-zero exit code to the caller
REM Silly trick, but makes it work in old DOS versions
FIND "__ASSERT_NEVER_MATCH__" NUL > NUL

:END
