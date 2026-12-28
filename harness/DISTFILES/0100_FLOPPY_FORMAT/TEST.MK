# Case: 0100_FLOPPY_FORMAT
# A: donor system, B: blank floppy.
# /AUTOTEST is a candidate for unattended classic IBM FORMAT.
test: .SYMBOLIC
    FORMAT B: /S /AUTOTEST
    @CALL SYSFILES.BAT B:
