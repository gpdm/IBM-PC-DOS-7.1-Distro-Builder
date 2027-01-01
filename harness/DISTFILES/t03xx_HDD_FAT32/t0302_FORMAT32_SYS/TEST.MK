# Case: t0302 t0302_FORMAT32_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep formatprep t03xx t0302 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

formatprep: .SYMBOLIC
# The host already collected the partition phase summary.
    @if exist $(TESTLOG) del $(TESTLOG)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

wipe: prep .SYMBOLIC
    @echo DEBUG: Wipe MBR  >> $(ARTIFACTS_DIR)\T0302.LOG
    DEBUG < A:\HARNESS\DISKWIPE.DBG >> $(ARTIFACTS_DIR)\T0302.LOG
    @echo WIPED>A:\WIPE.TAG

partition: prep t03xx .SYMBOLIC
    @echo STARTED>A:\PART.TAG
    @echo [t0302] FDISK32 + FORMAT32 C: /Q /S (Single Format)  >> $(TESTLOG)
    @echo FDISK32 1 /PRI:1000  >> $(ARTIFACTS_DIR)\T0302.LOG
    FDISK32 1 /PRI:1000 >> $(ARTIFACTS_DIR)\T0302.LOG

rebooted: .SYMBOLIC
    @echo REBOOTED>A:\PART.OK

t0302: .SYMBOLIC
    @echo [t0302] FDISK32 + FORMAT32 C: /Q /S (Single Format)  >> $(TESTLOG)
    FDISK32 /STATUS >> $(ARTIFACTS_DIR)\T0302.LOG
    FORMAT32 C: /Q /S /AUTOTEST >> $(ARTIFACTS_DIR)\T0302.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS_DIR)\T0302.LOG
    @echo [t0302] PASSED  >> $(TESTLOG)
