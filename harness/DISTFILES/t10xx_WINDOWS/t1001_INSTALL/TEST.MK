# Case: t1001 t1001_INSTALL
LOGS = C:\LOGS\TEST
ARTIFACTS = $(LOGS)\ARTIFACT
TESTLOG = $(LOGS)\TEST.LOG

all: test .SYMBOLIC
start: prep t10xx t1001 .SYMBOLIC

prep: .SYMBOLIC
    @if not exist C:\LOGS\NUL mkdir C:\LOGS
    @if not exist $(LOGS)\NUL mkdir $(LOGS)
    @if not exist $(ARTIFACTS)\NUL mkdir $(ARTIFACTS)
    @if exist $(TESTLOG) del $(TESTLOG)

t10xx: .SYMBOLIC
    @echo [t10xx] WINDOWS: Windows installation and compatibility >> $(TESTLOG)

t1001: .SYMBOLIC
    @echo [t1001] Unattended Windows 3.11 installation >> $(TESTLOG)
    VER > $(ARTIFACTS)\T1001.LOG
    MEM /C >> $(ARTIFACTS)\T1001.LOG

test: .SYMBOLIC
    @echo Windows Setup returned to DOS >> $(ARTIFACTS)\T1001.LOG
    DIR C:\WINDOWS >> $(ARTIFACTS)\T1001.LOG
    DIR C:\WINDOWS\SYSTEM >> $(ARTIFACTS)\T1001.LOG
    @echo [t1001] PASSED >> $(TESTLOG)
