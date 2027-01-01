# Case: t1003 t1003_WINBENCH
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t10xx t1003 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)
    @if exist $(TESTLOG) del $(TESTLOG)
    
t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1003: .SYMBOLIC
    @echo [t1003] WinBench 95 stability test >> $(TESTLOG)

    # Verify WinBench installation
    FIND "PASSED: WinBench 95 installation complete" $(ARTIFACTS_DIR)\WB95INST.LOG
    FIND "Application has started" $(ARTIFACTS_DIR)\WB95INST.LOG
    FIND "Application has ended" $(ARTIFACTS_DIR)\WB95INST.LOG
    CALL NFIND.BAT $(ARTIFACTS_DIR)\WB95INST.LOG Unable to exit Windows
    TYPE $(ARTIFACTS_DIR)\WB95INST.LOG >> $(ARTIFACTS_DIR)\t1003.LOG

    # Verify WinBench execution
    FIND "Application has started" $(ARTIFACTS_DIR)\WBBENCH.LOG
    FIND "Application has ended" $(ARTIFACTS_DIR)\WBBENCH.LOG
    CALL NFIND.BAT $(ARTIFACTS_DIR)\WBBENCH.LOG Unable to exit Windows
    TYPE $(ARTIFACTS_DIR)\WBBENCH.LOG >> $(ARTIFACTS_DIR)\t1003.LOG

    # Verify graphics benchmark results
    FIND "stability test" $(ARTIFACTS_DIR)\WBRESULT.LOG
    TYPE $(ARTIFACTS_DIR)\WBRESULT.LOG >> $(ARTIFACTS_DIR)\t1003.LOG

    @echo [t1003] PASSED >> $(TESTLOG)