# PC DOS 7.1 regression test plan, for harness/testreport.py.
# Test IDs are stable. Gaps are intentional.

BOOT: t00xx t0001
FLOPPY: t01xx t0101 t0111 t0121 t0122
HDD_FAT16: t02xx t0201 t0211

!include ../DISTFILES/t00xx_BOOT/t0001_BOOT/TEST.MK
!include ../DISTFILES/t01xx_FLOPPY/t0101_FORMAT/TEST.MK
!include ../DISTFILES/t01xx_FLOPPY/t0111_SYS/TEST.MK
!include ../DISTFILES/t01xx_FLOPPY/t0121_BOOT_FORMAT/TEST.MK
!include ../DISTFILES/t01xx_FLOPPY/t0122_BOOT_SYS/TEST.MK
!include ../DISTFILES/t02xx_HDD_FAT16/t0201_FORMAT/TEST.MK
!include ../DISTFILES/t02xx_HDD_FAT16/t0211_SYS/TEST.MK
