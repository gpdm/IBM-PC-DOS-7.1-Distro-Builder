# Case: t0321 t0321_BOOT
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0321 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0321: .SYMBOLIC
    @echo [t0321] Boot the FAT32 hard disk after SYS  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0321.LOG
    FIND "7.1" $(ARTIFACTS)\T0321.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0321.LOG
    @echo [t0321] PASSED  >> $(TESTLOG)
