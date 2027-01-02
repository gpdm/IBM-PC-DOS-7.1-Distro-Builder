# SHARE.EXE DOS version check

Change the DOS version comparison from 7.0 to 7.10.

At file offset 11CFh, CMP AX,0007h (3D 07 00) becomes
CMP AX,0A07h (3D 07 0A). INT 21h function 30h returns the
major version in AL and the minor version in AH.

## Source and result

Both files are 8,720 bytes long. One byte changes at file offset 11D1h.

Source:

```
c9eaf11edd786c19aeca60846d28da91b96220fb6238ac69e0908b45b4792878
```

Result:

```
b93aef25afe8aa11b07ed4b085664613fdf034791374e7b4e2507f8222054e07
```
