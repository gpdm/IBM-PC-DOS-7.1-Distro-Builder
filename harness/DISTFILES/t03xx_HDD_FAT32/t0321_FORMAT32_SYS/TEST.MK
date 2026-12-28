# Case: t0321 t0321_FORMAT32_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0321 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0321: .SYMBOLIC
    @echo [t0321] FORMAT32 C: /Q /S  >> $(TESTLOG)
    FORMAT32 C: /Q /S /AUTOTEST > $(ARTIFACTS)\T0321.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0321.LOG
    @echo [t0321] PASSED  >> $(TESTLOG)
