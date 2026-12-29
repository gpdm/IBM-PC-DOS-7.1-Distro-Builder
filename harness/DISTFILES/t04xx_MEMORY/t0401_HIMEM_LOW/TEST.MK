# Case: t0401 t0401_HIMEM_LOW
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0401 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0401: .SYMBOLIC
    @echo [t0401] HIMEM DOS=LOW without EMM386 without RAMDrive >> $(TESTLOG)
    FIND "Memory checks completed" $(ARTIFACTS)\T0401.LOG > NUL
    @echo [t0401] PASSED >> $(TESTLOG)
