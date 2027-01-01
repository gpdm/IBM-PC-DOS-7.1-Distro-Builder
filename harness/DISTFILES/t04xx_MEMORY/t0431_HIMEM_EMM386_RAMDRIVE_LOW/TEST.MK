# Case: t0431 t0431_HIMEM_EMM386_RAMDRIVE_LOW
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0431 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0431: .SYMBOLIC
    @echo [t0431] HIMEM DOS=LOW,UMB with EMM386 NOEMS and XMS RAMDrive >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0431.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    MEM /C >> $(ARTIFACTS_DIR)\T0431.LOG
    FIND "HIMEM" $(ARTIFACTS_DIR)\T0431.LOG | FIND "3,264" > NUL
    FIND "The high memory area is available." $(ARTIFACTS_DIR)\T0431.LOG > NUL
    FIND "EMM386" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    # HITEST checks basic XMS functionality, including HMA allocation.
    # Allocation is expected to fail when the HMA is already in use.
    # Only XMS driver detection is asserted; other results are informational.
    HITEST.COM >> $(ARTIFACTS_DIR)\T0431.LOG
    FIND "is Installed" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    XMSTEST.EXE >> $(ARTIFACTS_DIR)\T0431.LOG
    FIND "Extended Memory Manager Found" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    FIND "Checking Handle " $(ARTIFACTS_DIR)\T0431.LOG > NUL
    FIND "Try Moves from Wrap Area" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    FIND "XMM Test Completed" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    FIND "Got HMA with Request of" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Error Code"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Comparison Failed"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Unexpected success"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Move Extended with Odd Length"
    # Temporarily disabled due to a suspected false positive in XMSTEST.
    # The same behaviour occurs with the original IBM HIMEM.SYS.
    # See https://github.com/gpdm/IBM-PC-DOS-7.1-Distro-Builder/issues/2
    #    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Move Extended with Length too long"
    #    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Move Extended Base+Length too large"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Move Extended from Invalid Handle"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0431.LOG "Move Extended overflowing end of Conventional"
    COMMAND.COM /C $(BOOT_DRIVE)\ASSERTRS\NORAMDRV.BAT >> $(ARTIFACTS_DIR)\T0431.LOG
    COMMAND.COM /C $(BOOT_DRIVE)\HARNESS\RAMTEST.BAT >> $(ARTIFACTS_DIR)\T0431.LOG
    FIND "RAMDrive round trip completed" $(ARTIFACTS_DIR)\T0431.LOG > NUL
    @echo [t0431] PASSED >> $(TESTLOG)
