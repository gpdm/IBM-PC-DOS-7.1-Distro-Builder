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
    VER > $(ARTIFACTS)\T0421.LOG
    FIND "7.1" $(ARTIFACTS)\T0421.LOG > NUL
    MEM /C >> $(ARTIFACTS)\T0421.LOG
    FIND "HIMEM" $(ARTIFACTS)\T0421.LOG > NUL
    FIND "The high memory area is available." $(ARTIFACTS)\T0421.LOG > NUL
    FIND "EMM386" $(ARTIFACTS)\T0421.LOG > NUL
# HITEST checks basic XMS functionality, including HMA allocation.
# Allocation is expected to fail when the HMA is already in use.
# Only XMS driver detection is asserted; other results are informational.
    HITEST.COM >> $(ARTIFACTS)\T0421.LOG
    FIND "is Installed" $(ARTIFACTS)\T0421.LOG > NUL
    XMSTEST.EXE >> $(ARTIFACTS)\T0421.LOG
    FIND "Extended Memory Manager Found" $(ARTIFACTS)\T0421.LOG > NUL
    FIND "Checking Handle " $(ARTIFACTS)\T0421.LOG > NUL
    FIND "Try Moves from Wrap Area" $(ARTIFACTS)\T0421.LOG > NUL
    FIND "XMM Test Completed" $(ARTIFACTS)\T0421.LOG > NUL
    FIND "Got HMA with Request of" $(ARTIFACTS)\T0421.LOG > NUL
    CALL NFIND.BAT "Error Code" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Comparison Failed" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Unexpected success" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Move Extended with Odd Length" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Move Extended with Length too long" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Move Extended Base+Length too large" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Move Extended from Invalid Handle" $(ARTIFACTS)\T0421.LOG /I
    CALL NFIND.BAT "Move Extended overflowing end of Conventional" $(ARTIFACTS)\T0421.LOG /I
    @echo [t0421] PASSED >> $(TESTLOG)
