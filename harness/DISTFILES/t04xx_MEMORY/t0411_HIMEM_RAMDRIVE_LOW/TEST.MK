# Case: t0411 t0411_HIMEM_RAMDRIVE_LOW
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0411 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0411: .SYMBOLIC
    @echo [t0411] HIMEM DOS=LOW without EMM386 and XMS RAMDrive >> $(TESTLOG)
    FIND "Memory checks completed" $(ARTIFACTS)\T0411.LOG > NUL
    @echo [t0411] PASSED >> $(TESTLOG)
