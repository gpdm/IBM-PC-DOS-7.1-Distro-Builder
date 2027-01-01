# Case: t1001 t1001_INSTALL
LOG_ROOT_DIR = $(BOOT_DRIVE)\LOGS
TEST_ROOT_DIR = $(LOG_ROOT_DIR)\TEST
ARTIFACTS_DIR = $(TEST_ROOT_DIR)\ARTIFACT
TESTLOG = $(TEST_ROOT_DIR)\TEST.LOG

all: test .SYMBOLIC
start: prep t10xx t1001 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist $(LOG_ROOT_DIR)\NUL mkdir $(LOG_ROOT_DIR)
    @if not exist $(TEST_ROOT_DIR)\NUL mkdir $(TEST_ROOT_DIR)
    @if not exist $(ARTIFACTS_DIR)\NUL mkdir $(ARTIFACTS_DIR)
    @if exist $(TESTLOG) del $(TESTLOG)

t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1001: .SYMBOLIC
    @echo [t1001] Unattended Windows 3.11 installation >> $(TESTLOG)

test: .SYMBOLIC
    @echo Windows Setup returned to DOS >> $(ARTIFACTS_DIR)\T1001.LOG
    DIR C:\WINDOWS >> $(ARTIFACTS_DIR)\T1001.LOG
    DIR C:\WINDOWS\SYSTEM >> $(ARTIFACTS_DIR)\T1001.LOG
    @echo [t1001] PASSED >> $(TESTLOG)
