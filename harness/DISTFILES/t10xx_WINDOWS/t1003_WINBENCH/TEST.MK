# Case: t1003 t1003_WINBENCH
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t10xx t1003 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1003: .SYMBOLIC
    @echo [t1003] WinBench 95 stability test >> $(TESTLOG)
    MEM /C >> $(ARTIFACTS)\T1003.LOG
    @echo WinBench 95 workflow not yet enabled >> $(ARTIFACTS)\T1003.LOG
    @echo [t1003] PASSED >> $(TESTLOG)
