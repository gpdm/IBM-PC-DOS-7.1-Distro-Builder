# Case: t0121 t0121_BOOT_FORMAT
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0121 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0121: .SYMBOLIC
    @echo [t0121] Boot FORMAT floppy  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0121.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0121.LOG > NUL
    @CALL SYSFILES.BAT A: >> $(ARTIFACTS_DIR)\T0121.LOG
    @echo [t0121] PASSED  >> $(TESTLOG)
