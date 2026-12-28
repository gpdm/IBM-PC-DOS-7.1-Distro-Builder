# Case: t0221 t0221_BOOT_FORMAT
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t02xx t0221 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t02xx: .SYMBOLIC
    @echo [t02xx] HDD_FAT16: FAT16 hard disk partitioning and system transfer  >> $(TESTLOG)

t0221: .SYMBOLIC
    @echo [t0221] Boot the FAT16 FORMAT /S result  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0221.LOG
    FIND "7.1" $(ARTIFACTS)\T0221.LOG > NUL
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0221.LOG
    @echo [t0221] PASSED  >> $(TESTLOG)
