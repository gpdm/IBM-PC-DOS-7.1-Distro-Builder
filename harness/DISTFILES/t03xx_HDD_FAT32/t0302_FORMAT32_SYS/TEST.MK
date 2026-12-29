# Case: t0302 t0302_FORMAT32_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0302 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

partition: prep t03xx .SYMBOLIC
    @echo [t0302] FDISK32 + FORMAT32 C: /Q /S (Single Format)  >> $(TESTLOG)
    @echo FDISK32 1 /PRI:1000  >> $(ARTIFACTS)\T0302.LOG
    FDISK32 1 /PRI:1000 >> $(ARTIFACTS)\T0302.LOG

t0302: .SYMBOLIC
    @echo [t0302] FDISK32 + FORMAT32 C: /Q /S (Single Format)  >> $(TESTLOG)
    FDISK32 /STATUS >> $(ARTIFACTS)\T0302.LOG
    FORMAT32 C: /Q /S /AUTOTEST >> $(ARTIFACTS)\T0302.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0302.LOG
    @echo [t0302] PASSED  >> $(TESTLOG)
