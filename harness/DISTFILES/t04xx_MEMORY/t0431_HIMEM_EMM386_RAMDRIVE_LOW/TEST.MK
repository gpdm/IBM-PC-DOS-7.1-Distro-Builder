# Case: t0431 t0431_HIMEM_EMM386_RAMDRIVE_LOW
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0431 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0431: .SYMBOLIC
    @echo [t0431] HIMEM DOS=LOW,UMB with EMM386 NOEMS and XMS RAMDrive >> $(TESTLOG)
    FIND "Memory checks completed" $(ARTIFACTS)\T0431.LOG > NUL
    @echo [t0431] PASSED >> $(TESTLOG)
