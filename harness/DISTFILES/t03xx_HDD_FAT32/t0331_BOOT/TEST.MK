# Case: t0331 t0331_BOOT
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0331 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0331: .SYMBOLIC
    @echo [t0331] FAT32 Boot Test (Double Format)  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0331.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0331.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0331.LOG
    @echo [t0331] PASSED  >> $(TESTLOG)
