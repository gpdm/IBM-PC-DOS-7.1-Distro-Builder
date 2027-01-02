# Case: t0502 t0502_ANSI
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t05xx t0502 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t05xx: .SYMBOLIC
    @echo [t05xx] DRIVERS: Device driver functionality >> $(TESTLOG)

t0502: .SYMBOLIC
    @echo [t0502] ANSI.SYS cursor positioning and colour attributes >> $(TESTLOG)
    C:\DOS\MEM.EXE /C > $(ARTIFACTS_DIR)\T0502.LOG
    @TYPE C:\HARNESS\ANSI.TXT
    # Row 11, column 1 in 80-column VGA text memory: X, red on black.
    @C:\DOS\DEBUG.COM < C:\HARNESS\ANSI.DBG >> $(ARTIFACTS_DIR)\T0502.LOG
    FIND "B800:0640" $(ARTIFACTS_DIR)\T0502.LOG | FIND "58 04" > NUL
    @echo [t0502] PASSED >> $(TESTLOG)
