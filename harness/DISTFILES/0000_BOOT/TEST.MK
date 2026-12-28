# Case: 0000_BOOT
# Verify the baseline kernel and WMAKE can start.
test: .SYMBOLIC
    VER > A:\VERSION.LOG
    FIND "7.1" A:\VERSION.LOG
