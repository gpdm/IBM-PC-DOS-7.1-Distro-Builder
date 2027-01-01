# Case: t0311 t0311_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0311 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0311: .SYMBOLIC
    @echo [t0311] SYS C: on FAT32 must fail  >> $(TESTLOG)
    @A:\HARNESS\ROUTPUT.COM $(ARTIFACTS_DIR)\T0311.LOG A:\COMMAND.COM /C A:\ASSERTRS\SYSFAIL.BAT C:
    @FIND "Not able to SYS to FAT32 file system" $(ARTIFACTS_DIR)\T0311.LOG > NUL
    @FIND "SYS failed as expected on C:" $(ARTIFACTS_DIR)\T0311.LOG > NUL
    @echo [t0311] PASSED  >> $(TESTLOG)
