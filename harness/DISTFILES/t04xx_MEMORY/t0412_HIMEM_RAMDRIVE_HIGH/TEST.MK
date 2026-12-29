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
    VER > $(ARTIFACTS)\T0412.LOG
    FIND "7.1" $(ARTIFACTS)\T0412.LOG > NUL
    MEM /C >> $(ARTIFACTS)\T0412.LOG
    FIND "HIMEM" $(ARTIFACTS)\T0412.LOG > NUL
    FIND "PC DOS is resident in the high memory area." $(ARTIFACTS)\T0412.LOG > NUL
    CALL NFIND.BAT "EMM386" $(ARTIFACTS)\T0412.LOG
# HITEST checks HMA allocation but releases the HMA even if the request failed.
# With DOS=HIGH, this could release the HMA owned by DOS.
# HITEST is therefore excluded from this regression test.
    XMSTEST.EXE >> $(ARTIFACTS)\T0412.LOG
    FIND "Extended Memory Manager Found" $(ARTIFACTS)\T0412.LOG > NUL
    FIND "Checking Handle " $(ARTIFACTS)\T0412.LOG > NUL
    FIND "Try Moves from Wrap Area" $(ARTIFACTS)\T0412.LOG > NUL
    FIND "XMM Test Completed" $(ARTIFACTS)\T0412.LOG > NUL
    CALL NFIND.BAT "Comparison Failed" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Unexpected success" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Move Extended with Odd Length" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Move Extended with Length too long" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Move Extended Base+Length too large" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Move Extended from Invalid Handle" $(ARTIFACTS)\T0412.LOG /I
    CALL NFIND.BAT "Move Extended overflowing end of Conventional" $(ARTIFACTS)\T0412.LOG /I
    CALL NORAMDRV.BAT $(ARTIFACTS)\T0412.LOG
    CALL RAMTEST.BAT $(ARTIFACTS)\T0412.LOG
    FIND "RAMDrive round trip completed" $(ARTIFACTS)\T0412.LOG > NUL
    @echo [t0412] PASSED >> $(TESTLOG)
