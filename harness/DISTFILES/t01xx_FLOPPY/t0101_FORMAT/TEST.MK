# Case: t0101 t0101_FORMAT
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0101 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0101: .SYMBOLIC
    @echo [t0101] Transfer system files using FORMAT B: /S  >> $(TESTLOG)
    FORMAT B: /S /AUTOTEST > $(ARTIFACTS)\T0101.LOG
    @CALL SYSFILES.BAT B: >> $(ARTIFACTS)\T0101.LOG
    @echo [t0101] PASSED  >> $(TESTLOG)
