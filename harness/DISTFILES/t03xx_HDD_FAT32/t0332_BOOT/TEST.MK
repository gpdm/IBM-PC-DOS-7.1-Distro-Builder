# Case: t0332 t0332_BOOT
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0332 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0332: .SYMBOLIC
    @echo [t0332] FAT32 Boot Test (Single Format)  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0332.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0332.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0332.LOG
    @echo [t0332] PASSED  >> $(TESTLOG)
