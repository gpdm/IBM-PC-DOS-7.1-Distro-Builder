# Case: t1002 t1002_START
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
start: prep t10xx t1002 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)
    @if exist $(TESTLOG) del $(TESTLOG)

t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1002: .SYMBOLIC
    @echo [t1002] Windows startup and shutdown >> $(TESTLOG)

test: .SYMBOLIC
    @echo Windows returned to DOS >> $(ARTIFACTS_DIR)\T1002.LOG
    TYPE C:\RUNEXIT.LOG >> $(ARTIFACTS_DIR)\T1002.LOG
    FIND "Application has started" $(ARTIFACTS_DIR)\T1002.LOG
    FIND "Application has ended" $(ARTIFACTS_DIR)\T1002.LOG
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T1002.LOG "Unable to exit Windows"
    @echo [t1002] PASSED >> $(TESTLOG)
