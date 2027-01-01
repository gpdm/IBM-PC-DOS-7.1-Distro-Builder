# Case: t0211 t0211_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep formatprep t02xx t0211 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

formatprep: .SYMBOLIC
# The host already collected the partition phase summary.
    @if exist $(TESTLOG) del $(TESTLOG)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

wipe: prep .SYMBOLIC
    @echo DEBUG: Wipe MBR  >> $(ARTIFACTS_DIR)\T0211.LOG
    DEBUG < A:\HARNESS\DISKWIPE.DBG >> $(ARTIFACTS_DIR)\T0211.LOG
    @echo WIPED>A:\WIPE.TAG

partition: prep t02xx .SYMBOLIC
    @echo STARTED>A:\PART.TAG
    @echo [t0211] FDISK + FORMAT C: + SYS C:  >> $(TESTLOG)
    @echo FDISK  >> $(ARTIFACTS_DIR)\T0211.LOG
    FDISK < A:\HARNESS\FDISK.SCR >> $(ARTIFACTS_DIR)\T0211.LOG

rebooted: .SYMBOLIC
    @echo REBOOTED>A:\PART.OK

t0211: .SYMBOLIC
    @echo [t0211] FDISK + FORMAT C: + SYS C:  >> $(TESTLOG)
    FORMAT C: /AUTOTEST >> $(ARTIFACTS_DIR)\T0211.LOG
    SYS C: >> $(ARTIFACTS_DIR)\T0211.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0211.LOG
    @echo [t0211] PASSED  >> $(TESTLOG)
