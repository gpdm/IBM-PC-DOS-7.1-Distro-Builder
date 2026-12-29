# Case: t0412 t0412_HIMEM_RAMDRIVE_HIGH
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0412 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0412: .SYMBOLIC
    @echo [t0412] HIMEM DOS=HIGH without EMM386 and XMS RAMDrive >> $(TESTLOG)
    FIND "Memory checks completed" $(ARTIFACTS)\T0412.LOG > NUL
    @echo [t0412] PASSED >> $(TESTLOG)
