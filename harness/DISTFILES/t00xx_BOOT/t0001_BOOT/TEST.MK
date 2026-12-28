# Case: t0001 t0001_BOOT
LOGS = A:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t00xx t0001 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist A:\LOGS\NUL mkdir A:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t00xx: .SYMBOLIC
    @echo [t00xx] BOOT: Baseline boot and DOS environment  >> $(TESTLOG)

t0001: .SYMBOLIC
    @echo [t0001] Verify PC DOS 7.1 boot and WMAKE  >> $(TESTLOG)
    VER > $(ARTIFACTS)\T0001.LOG
    FIND "7.1" $(ARTIFACTS)\T0001.LOG > NUL
    @echo [t0001] PASSED  >> $(TESTLOG)
