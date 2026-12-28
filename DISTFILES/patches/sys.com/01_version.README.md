# SYS.COM DOS version checks

Accept PC DOS 7.10 in the running DOS version check and bypass the
IBMBIO version byte comparison.

At file offset 04EEh, CMP AX,0700h (3D 00 07) becomes
CMP AX,070Ah (3D 0A 07). The version bytes have been exchanged by
XCHG AL,AH immediately before the comparison.

At file offset 08ACh, the conditional jump JNE (75 0F) following
the IBMBIO version check becomes two NOP instructions (90 90).

## Source and result

Both files are 14,304 bytes long. Three bytes change.

NOTE: SYS.COM is PKLITE compressed. File must be uncompressed before patching.

Source:

```
af1697ee92fa54008cb5c4786d6b597f2ef511ef99eeebee3641d00bbfb00ff9
```

Result:

```
ee882587eea3258f890a19fc09d033628d300bc135a687508b9b818ab9890be5
```