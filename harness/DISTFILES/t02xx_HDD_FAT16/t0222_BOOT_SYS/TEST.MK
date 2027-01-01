# Case: t0222 t0222_BOOT_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t02xx t0222 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

t0222: .SYMBOLIC
    @echo [t0222] Boot FAT16 SYS HDD  >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0222.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0222.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0222.LOG
    @echo [t0222] PASSED  >> $(TESTLOG)
