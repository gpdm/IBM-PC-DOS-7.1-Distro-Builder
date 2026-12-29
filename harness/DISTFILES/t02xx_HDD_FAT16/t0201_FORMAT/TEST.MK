# Case: t0201 t0201_FORMAT
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep formatprep t02xx t0201 .SYMBOLIC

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
    @echo DEBUG: Wipe MBR  >> $(ARTIFACTS)\T0201.LOG
    DEBUG < A:\HARNESS\DISKWIPE.DBG >> $(ARTIFACTS)\T0201.LOG
    @echo WIPED>A:\WIPE.TAG

partition: prep t02xx .SYMBOLIC
    @echo STARTED>A:\PART.TAG
    @echo [t0201] FDISK + FORMAT C: /S  >> $(TESTLOG)
    @echo FDISK  >> $(ARTIFACTS)\T0201.LOG
    FDISK < A:\HARNESS\FDISK.SCR >> $(ARTIFACTS)\T0201.LOG

rebooted: .SYMBOLIC
    @echo REBOOTED>A:\PART.OK

t0201: .SYMBOLIC
    @echo [t0201] FDISK + FORMAT C: /S  >> $(TESTLOG)
    FORMAT C: /S /AUTOTEST >> $(ARTIFACTS)\T0201.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0201.LOG
    @echo [t0201] PASSED  >> $(TESTLOG)
