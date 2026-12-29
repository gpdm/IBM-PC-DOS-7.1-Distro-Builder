# Case: t0332 t0332_BOOT
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0332 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0332: .SYMBOLIC
    @echo [t0332] FAT32 Boot Test (Single Format)  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0332.LOG
    FIND "7.1" $(ARTIFACTS)\T0332.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0332.LOG
    @echo [t0332] PASSED  >> $(TESTLOG)
