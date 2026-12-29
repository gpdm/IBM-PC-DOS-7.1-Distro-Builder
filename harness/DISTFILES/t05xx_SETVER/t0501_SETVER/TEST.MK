# Case: t0501 t0501_SETVER
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t05xx t0501 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t05xx: .SYMBOLIC
    @echo [t05xx] SETVER: Patched version table device >> $(TESTLOG)

t0501: .SYMBOLIC
    @echo [t0501] SETVER resident and command line version table >> $(TESTLOG)
    C:\DOS\MEM.EXE /C > $(LOGS)\MEM.LOG
    @if exist $(LOGS)\SETVER.LOG del $(LOGS)\SETVER.LOG
    C:\HARNESS\ROUTPUT.COM $(LOGS)\SETVER.LOG C:\DOS\SETVER.EXE
    @type $(LOGS)\MEM.LOG > $(ARTIFACTS)\T0501.LOG
    @type $(LOGS)\SETVER.LOG >> $(ARTIFACTS)\T0501.LOG
    FIND "SETVER" $(LOGS)\MEM.LOG > NUL
    FIND "KERNEL.EXE" $(LOGS)\SETVER.LOG > NUL
    CALL NFIND.BAT "SETVER device not loaded." $(LOGS)\SETVER.LOG
    CALL NFIND.BAT "ERROR:" $(LOGS)\SETVER.LOG
    @echo [t0501] PASSED >> $(TESTLOG)
