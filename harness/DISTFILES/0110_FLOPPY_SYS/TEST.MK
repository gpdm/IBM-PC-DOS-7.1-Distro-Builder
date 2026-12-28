# Case: 0110_FLOPPY_SYS
# A: donor system, B: preformatted FAT12 floppy.
test: .SYMBOLIC
    SYS B:
    @CALL SYSFILES.BAT B:
