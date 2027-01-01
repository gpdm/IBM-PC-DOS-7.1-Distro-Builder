# Case: t0111 t0111_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0111 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0111: .SYMBOLIC
    @echo [t0111] SYS B:  >> $(TESTLOG)
    SYS B: > $(ARTIFACTS_DIR)\T0111.LOG
    @CALL SYSFILES.BAT B: >> $(ARTIFACTS_DIR)\T0111.LOG
    @echo [t0111] PASSED  >> $(TESTLOG)
