# Case: t0504 t0504_DRIVER_SYS
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
test: prep t05xx t0504 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)

t05xx: .SYMBOLIC
    @echo [t05xx] DRIVERS: Device driver functionality >> $(TESTLOG)

t0504: .SYMBOLIC
    @echo [t0504] DRIVER.SYS logical floppy drive parameters >> $(TESTLOG)
    C:\DOS\MEM.EXE /C > $(ARTIFACTS_DIR)\T0504.LOG
    @C:\DOS\DEBUG.COM < C:\HARNESS\DRIVER.DBG >> $(ARTIFACTS_DIR)\T0504.LOG
    FIND "AX=0504" $(ARTIFACTS_DIR)\T0504.LOG > NUL
    @echo [t0504] PASSED >> $(TESTLOG)