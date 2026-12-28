# Case: 0210_HD_SYS
# Initial boot: partition the blank HDD using IBM FDISK.
partition: .SYMBOLIC
    FDISK

# Second run: format without system transfer, then use SYS.
test: .SYMBOLIC
    FORMAT C: /AUTOTEST
    SYS C:
    @CALL SYSFILES.BAT C:
