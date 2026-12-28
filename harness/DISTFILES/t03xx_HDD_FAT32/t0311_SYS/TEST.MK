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
    @echo [t0311] Transfer system files using SYS C: on FAT32  >> $(TESTLOG)
    SYS C: > $(ARTIFACTS)\T0311.LOG
    @CALL SYSFILES.BAT C: >> $(ARTIFACTS)\T0311.LOG
    @echo [t0311] PASSED  >> $(TESTLOG)
