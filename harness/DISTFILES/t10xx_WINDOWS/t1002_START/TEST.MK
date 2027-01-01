# Case: t1002 t1002_START
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
start: prep t10xx t1002 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)
    @if exist $(TESTLOG) del $(TESTLOG)

t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1002: .SYMBOLIC
    @echo [t1002] Windows startup and shutdown >> $(TESTLOG)

test: .SYMBOLIC
    @echo Windows returned to DOS >> $(ARTIFACTS)\T1002.LOG
    TYPE C:\RUNEXIT.LOG >> $(ARTIFACTS)\T1002.LOG
    FIND "Application has started" C:\RUNEXIT.LOG
    FIND "Application has ended" C:\RUNEXIT.LOG
    CALL NFIND.BAT C:\RUNEXIT.LOG "Unable to exit Windows"
    @echo [t1002] PASSED >> $(TESTLOG)
