# Case: t0222 t0222_BOOT_SYS
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t02xx t0222 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

t0222: .SYMBOLIC
    @echo [t0222] Boot the FAT16 SYS result  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0222.LOG
    FIND "7.1" $(ARTIFACTS)\T0222.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0222.LOG
    @echo [t0222] PASSED  >> $(TESTLOG)
