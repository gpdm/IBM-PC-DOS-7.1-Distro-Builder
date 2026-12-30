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
    FIND "HIMEM" $(ARTIFACTS)\T0412.LOG | FIND "816" > NUL
    FIND "PC DOS is resident in the high memory area." $(ARTIFACTS)\T0412.LOG > NUL
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "EMM386"
    # HITEST checks HMA allocation but releases the HMA even if the request failed.
    # With DOS=HIGH, this could release the HMA owned by DOS.
    # HITEST is therefore excluded from this regression test.
    XMSTEST.EXE >> $(ARTIFACTS)\T0412.LOG
    FIND "Extended Memory Manager Found" $(ARTIFACTS)\T0412.LOG > NUL
    FIND "Checking Handle " $(ARTIFACTS)\T0412.LOG > NUL
    FIND "Try Moves from Wrap Area" $(ARTIFACTS)\T0412.LOG > NUL
    FIND "XMM Test Completed" $(ARTIFACTS)\T0412.LOG > NUL
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Comparison Failed"
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Unexpected success"
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Move Extended with Odd Length"
    # Temporarily disabled due to a suspected false positive in XMSTEST.
    # The same behaviour occurs with the original IBM HIMEM.SYS.
    # See https://github.com/gpdm/IBM-PC-DOS-7.1-Distro-Builder/issues/2
    #    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Move Extended with Length too long"
    #    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Move Extended Base+Length too large"
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Move Extended from Invalid Handle"
    CALL NFIND.BAT $(ARTIFACTS)\T0412.LOG "Move Extended overflowing end of Conventional"
    COMMAND.COM /C $(BOOT_DRIVE)\ASSERTRS\NORAMDRV.BAT >> $(ARTIFACTS)\T0412.LOG
    COMMAND.COM /C $(BOOT_DRIVE)\HARNESS\RAMTEST.BAT >> $(ARTIFACTS)\T0412.LOG
    FIND "RAMDrive round trip completed" $(ARTIFACTS)\T0412.LOG > NUL
    @echo [t0412] PASSED >> $(TESTLOG)
