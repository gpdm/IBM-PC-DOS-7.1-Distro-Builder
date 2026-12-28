# SETVER.EXE DOS version check

Change the DOS version comparison from 7.0 to 7.10.

At file offset 0A64h, the instruction CMP AX,0007h (3D 07 00)
becomes CMP AX,0A07h (3D 07 0A). INT 21h function 30h returns the
major version in AL and the minor version in AH.

## Source and result

Both files are 10,672 bytes long. One byte changes at file offset 0A66h.

Source:

```
e96cc3a5afebbc62680e9d4034d888281a7bcbeb5d00dead49743a88b1949ff3
```

Result:

```
9ccc31236087cd560246a38a9fb8cfc2d07c69845faafbf800add87e4d4e3386
```

The unified diff is against the hexadecimal dump produced by `xxd -g 1 -c 16`.
The patch was verified by applying it and reconstructing the binary.
DOS runtime behavior has not been retested.
