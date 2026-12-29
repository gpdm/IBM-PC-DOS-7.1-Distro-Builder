# Case: t0421 t0421_HIMEM_EMM386_LOW
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0421 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0421: .SYMBOLIC
    @echo [t0421] HIMEM DOS=LOW,UMB with EMM386 NOEMS without RAMDrive >> $(TESTLOG)
    FIND "Memory checks completed" $(ARTIFACTS)\T0421.LOG > NUL
    @echo [t0421] PASSED >> $(TESTLOG)
