# Case: 0120_FLOPPY_BOOT
# Boot the actual FORMAT /S or SYS result as A:.
# The host injects only startup scripts and test tools, never system files.
test: .SYMBOLIC
    VER > A:\VERSION.LOG
    FIND "7.1" A:\VERSION.LOG
    @CALL SYSFILES.BAT A:
