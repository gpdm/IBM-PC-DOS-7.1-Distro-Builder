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
    FIND "HIMEM" $(ARTIFACTS)\T0421.LOG | FIND "3,264" > NUL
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
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Error Code"
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Comparison Failed"
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Unexpected success"
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Move Extended with Odd Length"
    # Temporarily disabled due to a suspected false positive in XMSTEST.
    # The same behaviour occurs with the original IBM HIMEM.SYS.
    # See https://github.com/gpdm/IBM-PC-DOS-7.1-Distro-Builder/issues/2
    #    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Move Extended with Length too long"
    #    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Move Extended Base+Length too large"
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Move Extended from Invalid Handle"
    CALL NFIND.BAT $(ARTIFACTS)\T0421.LOG "Move Extended overflowing end of Conventional"
    @echo [t0421] PASSED >> $(TESTLOG)
