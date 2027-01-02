# Case: t0501 t0501_SETVER
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t05xx t0501 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t05xx: .SYMBOLIC
    @echo [t05xx] DRIVERS: Device driver functionality >> $(TESTLOG)

t0501: .SYMBOLIC
    @echo [t0501] SETVER resident and command line version table >> $(TESTLOG)
    C:\DOS\MEM.EXE /C > $(ARTIFACTS_DIR)\T0501.LOG
    SETVER >> $(ARTIFACTS_DIR)\T0501.LOG
    # SETVER reports "device not loaded" if it is not resident
    CALL NFIND.BAT $(ARTIFACTS_DIR)\T0501.LOG "SETVER device not loaded"
    @echo [t0501] PASSED >> $(TESTLOG)
