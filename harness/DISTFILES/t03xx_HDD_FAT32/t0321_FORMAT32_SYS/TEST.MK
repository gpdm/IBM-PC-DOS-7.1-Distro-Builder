# Case: t0321 t0321_FORMAT32_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0321 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0321: .SYMBOLIC
    @echo [t0321] FORMAT32 C: /Q /S  >> $(TESTLOG)
    FORMAT32 C: /Q /S /AUTOTEST > $(ARTIFACTS_DIR)\T0321.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0321.LOG
    @echo [t0321] PASSED  >> $(TESTLOG)
