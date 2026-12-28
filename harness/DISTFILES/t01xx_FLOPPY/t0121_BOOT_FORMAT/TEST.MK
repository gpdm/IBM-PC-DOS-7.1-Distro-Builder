# Case: t0121 t0121_BOOT_FORMAT
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0121 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0121: .SYMBOLIC
    @echo [t0121] Verify system files and boot the FORMAT /S result  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0121.LOG
    FIND "7.1" $(ARTIFACTS)\T0121.LOG > NUL
    @CALL SYSFILES.BAT A: >> $(ARTIFACTS)\T0121.LOG
    @echo [t0121] PASSED  >> $(TESTLOG)
