# Case: t0432 t0432_HIMEM_EMM386_RAMDRIVE_HIGH
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t04xx t0432 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t04xx: .SYMBOLIC
    @echo [t04xx] MEMORY: HIMEM, HMA, UMB and XMS RAMDrive >> $(TESTLOG)

t0432: .SYMBOLIC
    @echo [t0432] HIMEM DOS=HIGH,UMB with EMM386 NOEMS and XMS RAMDrive >> $(TESTLOG)
    VER > $(ARTIFACTS_DIR)\T0432.LOG
    FIND "7.1" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    MEM /C >> $(ARTIFACTS_DIR)\T0432.LOG
    FIND "HIMEM" $(ARTIFACTS_DIR)\T0432.LOG | FIND "816" > NUL
    FIND "PC DOS is resident in the high memory area." $(ARTIFACTS_DIR)\T0432.LOG > NUL
    FIND "EMM386" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    # HITEST checks HMA allocation but releases the HMA even if the request failed.
    # With DOS=HIGH, this could release the HMA owned by DOS.
    # HITEST is therefore excluded from this regression test.
    XMSTEST.EXE >> $(ARTIFACTS_DIR)\T0432.LOG
    FIND "Extended Memory Manager Found" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    FIND "Checking Handle " $(ARTIFACTS_DIR)\T0432.LOG > NUL
    FIND "Try Moves from Wrap Area" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    FIND "XMM Test Completed" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Comparison Failed"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Unexpected success"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Move Extended with Odd Length"
    # Temporarily disabled due to a suspected false positive in XMSTEST.
    # The same behaviour occurs with the original IBM HIMEM.SYS.
    # See https://github.com/gpdm/IBM-PC-DOS-7.1-Distro-Builder/issues/2
    #    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Move Extended with Length too long"
    #    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Move Extended Base+Length too large"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Move Extended from Invalid Handle"
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0432.LOG "Move Extended overflowing end of Conventional"
    COMMAND.COM /C $(BOOT_DRIVE)\ASSERTRS\NORAMDRV.BAT >> $(ARTIFACTS_DIR)\T0432.LOG
    COMMAND.COM /C $(BOOT_DRIVE)\HARNESS\RAMTEST.BAT >> $(ARTIFACTS_DIR)\T0432.LOG
    FIND "RAMDrive round trip completed" $(ARTIFACTS_DIR)\T0432.LOG > NUL
    @echo [t0432] PASSED >> $(TESTLOG)
