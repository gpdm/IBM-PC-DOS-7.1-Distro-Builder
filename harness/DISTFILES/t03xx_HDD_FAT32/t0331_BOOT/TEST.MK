# Case: t0331 t0331_BOOT
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0331 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0331: .SYMBOLIC
    @echo [t0331] FAT32 Boot Test (Double Format)  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0331.LOG
    FIND "7.1" $(ARTIFACTS)\T0331.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0331.LOG
    @echo [t0331] PASSED  >> $(TESTLOG)
