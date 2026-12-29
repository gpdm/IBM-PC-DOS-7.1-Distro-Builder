# Case: t0301 t0301_FORMAT32
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep formatprep t03xx t0301 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

formatprep: .SYMBOLIC
# The host already collected the partition phase summary.
    @if exist $(TESTLOG) del $(TESTLOG)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

wipe: prep .SYMBOLIC
    @echo DEBUG: Wipe MBR  >> $(ARTIFACTS)\T0301.LOG
    DEBUG < A:\HARNESS\DISKWIPE.DBG >> $(ARTIFACTS)\T0301.LOG
    @echo WIPED>A:\WIPE.TAG

partition: prep t03xx .SYMBOLIC
    @echo STARTED>A:\PART.TAG
    @echo [t0301] FDISK32 + FORMAT32  >> $(TESTLOG)
    @echo FDISK32 1 /PRI:1000  >> $(ARTIFACTS)\T0301.LOG
    FDISK32 1 /PRI:1000 >> $(ARTIFACTS)\T0301.LOG

rebooted: .SYMBOLIC
    @echo REBOOTED>A:\PART.OK

t0301: .SYMBOLIC
    @echo [t0301] FDISK32 + FORMAT32  >> $(TESTLOG)
    FDISK32 /STATUS >> $(ARTIFACTS)\T0301.LOG
    FORMAT32 C: /AUTOTEST >> $(ARTIFACTS)\T0301.LOG
    @echo [t0301] PASSED  >> $(TESTLOG)
