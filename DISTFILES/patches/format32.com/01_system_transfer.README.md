# FORMAT32.COM system transfer

IBM PC DOS 7.1, build 1.32, 12/01/2003.

FORMAT32 has a hidden /S argument, which does the same as for classic
FORMAT, namely transferring the system files.

Anaysis has shown that it doesn't do so on the first run, i.e.
when formatting an unformatted partition to FAT32.

A second run would however then succeed to transfer the system files.

Fix was to update the FAT32 device parameters and DPB counts before copying the
system files. The original code calls the parameter update routine
after the system transfer.

Move the existing call to immediately after the first disk reset
and before the conditional system transfer. The final disk reset and
format statistics remain in place. No new DOS API is used.

The load module starts at file offset 03A0h. The control flow at
load module offsets 02B4h through 0321h is reordered. The two MZ
relocation entries at file offsets 0046h and 004Ah are updated
from 02FCh to 0309h and from 02DEh to 02EBh respectively.

## Source and result

Both files are 23,552 bytes long. 90 bytes change.

Source, FORMAT32.COM decompressed using DEARK:

```
5d828ab9cb69e98203e326cbce94c1ab4586ae54b529b5c8c47ca88ce8b34c46
```

Result:

```
d9403ee7d48ca939757350f6d4faa8393358fba60be0edab7aaa10d77028103a
```
