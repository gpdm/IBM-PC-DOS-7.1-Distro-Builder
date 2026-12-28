# Case: t0122 t0122_BOOT_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0122 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0122: .SYMBOLIC
    @echo [t0122] Verify system files and boot the SYS result  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0122.LOG
    FIND "7.1" $(ARTIFACTS)\T0122.LOG > NUL
    @CALL SYSFILES.BAT A: >> $(ARTIFACTS)\T0122.LOG
    @echo [t0122] PASSED  >> $(TESTLOG)
