# Case: t0111 t0111_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0111 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0111: .SYMBOLIC
    @echo [t0111] Transfer system files using SYS B:  >> $(TESTLOG)
    SYS B: > $(ARTIFACTS)\T0111.LOG
    @CALL SYSFILES.BAT B: >> $(ARTIFACTS)\T0111.LOG
    @echo [t0111] PASSED  >> $(TESTLOG)
