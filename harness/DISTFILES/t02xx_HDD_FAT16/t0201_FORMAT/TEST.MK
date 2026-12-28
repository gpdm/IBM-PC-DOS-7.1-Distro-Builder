# Case: t0201 t0201_FORMAT
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t02xx t0201 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

partition: prep t02xx .SYMBOLIC
    @echo [t0201] FDISK and FORMAT C: /S on FAT16  >> $(TESTLOG)
    @echo FDISK  >> $(ARTIFACTS)\T0201.LOG
    FDISK >> $(ARTIFACTS)\T0201.LOG

t0201: .SYMBOLIC
    @echo [t0201] FDISK and FORMAT C: /S on FAT16  >> $(TESTLOG)
    FORMAT C: /S /AUTOTEST >> $(ARTIFACTS)\T0201.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0201.LOG
    @echo [t0201] PASSED  >> $(TESTLOG)
