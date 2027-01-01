# Case: t0101 t0101_FORMAT
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0101 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0101: .SYMBOLIC
    @echo [t0101] FORMAT B: /S  >> $(TESTLOG)
    FORMAT B: /S /AUTOTEST > $(ARTIFACTS_DIR)\T0101.LOG
    @CALL SYSFILES.BAT B: >> $(ARTIFACTS_DIR)\T0101.LOG
    @echo [t0101] PASSED  >> $(TESTLOG)
