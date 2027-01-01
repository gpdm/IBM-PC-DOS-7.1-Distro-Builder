# Case: t0122 t0122_BOOT_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t01xx t0122 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t01xx: .SYMBOLIC
    @echo [t01xx] FLOPPY: Floppy system transfer and boot verification  >> $(TESTLOG)

t0122: .SYMBOLIC
    @echo [t0122] Boot SYS floppy  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0122.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0122.LOG > NUL
    @CALL SYSFILES.BAT A: >> $(ARTIFACTS_DIR)\T0122.LOG
    @echo [t0122] PASSED  >> $(TESTLOG)
