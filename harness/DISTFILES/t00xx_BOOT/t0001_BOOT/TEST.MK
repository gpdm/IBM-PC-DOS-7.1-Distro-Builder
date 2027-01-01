# Case: t0001 t0001_BOOT
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t00xx t0001 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t00xx: .SYMBOLIC
    @echo [t00xx] BOOT: Baseline boot and DOS environment  >> $(TESTLOG)

t0001: .SYMBOLIC
    @echo [t0001] PC DOS 7.1 boot and WMAKE  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0001.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0001.LOG > NUL
    @echo [t0001] PASSED  >> $(TESTLOG)
