# Case: 0200_HD_FORMAT
# Initial boot: partition the blank HDD using IBM FDISK.
# DOSBox-X AUTOTYPE supplies the menu keys.
partition: .SYMBOLIC
    FDISK

# Second run, after FDISK reboot and host partition table verification.
test: .SYMBOLIC
    FORMAT C: /S /AUTOTEST
    @CALL SYSFILES.BAT C:
