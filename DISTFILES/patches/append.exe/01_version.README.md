# APPEND.EXE DOS version check

Change the DOS version comparison from 7.0 to 7.10.

At file offset 1E52h, CMP AX,0007h (3D 07 00) becomes
CMP AX,0A07h (3D 07 0A). INT 21h function 30h returns the
major version in AL and the minor version in AH.

The separate major version check at file offset 22EFh accepts
DOS 5 and later and remains unchanged.

## Source and result

Both files are 12,306 bytes long. One byte changes at file offset 1E54h.

NOTE: APPEND.EXE is PKLITE compressed. File must be uncompressed before patching.

Source:

```
61ea00321607b64f32054d6f1ee415c4bddcf594352cca465eac6e9350debf0a
```

Result:

```
dd5754cc1b404836b508e39db2f9f9d9bd037fdc03da08b9d109cdaa028e9467
```
