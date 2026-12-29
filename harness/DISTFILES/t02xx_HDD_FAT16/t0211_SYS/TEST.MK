# Case: t0211 t0211_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep formatprep t02xx t0211 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

formatprep: .SYMBOLIC
# The host already collected the partition phase summary.
    @if exist $(TESTLOG) del $(TESTLOG)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

wipe: prep .SYMBOLIC
    @echo DEBUG: Wipe MBR  >> $(ARTIFACTS)\T0211.LOG
    DEBUG < A:\HARNESS\DISKWIPE.DBG >> $(ARTIFACTS)\T0211.LOG
    @echo WIPED>A:\WIPE.TAG

partition: prep t02xx .SYMBOLIC
    @echo STARTED>A:\PART.TAG
    @echo [t0211] FDISK + FORMAT C: + SYS C:  >> $(TESTLOG)
    @echo FDISK  >> $(ARTIFACTS)\T0211.LOG
    FDISK < A:\HARNESS\FDISK.SCR >> $(ARTIFACTS)\T0211.LOG

rebooted: .SYMBOLIC
    @echo REBOOTED>A:\PART.OK

t0211: .SYMBOLIC
    @echo [t0211] FDISK + FORMAT C: + SYS C:  >> $(TESTLOG)
    FORMAT C: /AUTOTEST >> $(ARTIFACTS)\T0211.LOG
    SYS C: >> $(ARTIFACTS)\T0211.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0211.LOG
    @echo [t0211] PASSED  >> $(TESTLOG)
