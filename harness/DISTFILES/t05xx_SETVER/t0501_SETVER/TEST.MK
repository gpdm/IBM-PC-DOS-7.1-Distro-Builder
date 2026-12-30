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
    C:\DOS\MEM.EXE /C > $(ARTIFACTS)\T0501.LOG
    SETVER >> $(ARTIFACTS)\T0501.LOG
    # SETVER reports "device not loaded" if it is not resident
    CALL NFIND.BAT $(ARTIFACTS)\T0501.LOG "SETVER device not loaded"
    @echo [t0501] PASSED >> $(TESTLOG)
