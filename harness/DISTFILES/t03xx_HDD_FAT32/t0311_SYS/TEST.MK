# Case: t0311 t0311_SYS
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t03xx t0311 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t03xx: .SYMBOLIC
    @echo [t03xx] HDD_FAT32: FAT32 hard disk partitioning and system transfer  >> $(TESTLOG)

t0311: .SYMBOLIC
    @echo [t0311] SYS C: on FAT32 must fail  >> $(TESTLOG)
    @A:\HARNESS\ROUTPUT.COM $(ARTIFACTS)\T0311.LOG A:\COMMAND.COM /C A:\ASSERTRS\SYSFAIL.BAT C:
    @FIND "Not able to SYS to FAT32 file system" $(ARTIFACTS)\T0311.LOG > NUL
    @FIND "SYS failed as expected on C:" $(ARTIFACTS)\T0311.LOG > NUL
    @echo [t0311] PASSED  >> $(TESTLOG)
