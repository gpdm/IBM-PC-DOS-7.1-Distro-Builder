# SYS.COM DOS version checks

Extend the accepted running DOS version range to PC DOS 7.10 and update
the IBMBIO version word comparison for the PC DOS 7.1 system files.

At file offset 04EEh, CMP AX,0700h (3D 00 07) becomes
CMP AX,070Ah (3D 0A 07). The version bytes have been exchanged by
XCHG AL,AH immediately before the comparison. The original lower
version limit of DOS 3.20 remains unchanged.

At file offset 08A7h, CMP WORD PTR [23F3h],0007h
(83 3E F3 23 07) becomes CMP WORD PTR [23F3h],0A07h
(81 3E F3 23 07 0A). This checks the version word at offset 0003h
of IBMBIO.COM. PC DOS 7.0 stores 07 00, while PC DOS 7.1 stores
07 0A.

The following conditional jump is retained and its displacement is
adjusted from 75 0F to 75 0E, preserving the original jump target
at file offset 08BDh.

To accommodate the additional byte in the CMP instruction,
MOV CX,0000h (B9 00 00) is replaced by XOR CX,CX (33 C9).
The subsequent MOV DX,CX remains at file offset 08B4h.
Both sequences occupy 15 bytes; no subsequent code is relocated.

## Source and result

Both files are 14,304 bytes long. 10 bytes change.

NOTE: SYS.COM is PKLITE compressed. File must be uncompressed before patching.

Source:

```
af1697ee92fa54008cb5c4786d6b597f2ef511ef99eeebee3641d00bbfb00ff9
```

Result:

```
912a33172b4a74cd2b4221d380ee6cbb87fcc51cd1c34c62c1c0d55adeb3ddf0
```
