# HIMEM.SYS loader address

Rebase the SGTK HIMEM.SYS HMA relocation address from A000h to C000h, so the driver can relocate correctly with the larger PC DOS 7.1 kernel.

## Source and result

Both files are 14,592 bytes long. The patch changes 161 bytes.

Source, IBM ServerGuide Scripting Toolkit 1.3.07:

```
f758d0fce53b5879747c38aa64662109fe7d2d504cae16dc410bf227873a2fb9
```

Result, tested HIMEMTS2.SYS revision:

```
5284eb584654eb1292b26a769147e6bef0fc91e77b2534767f44f1255a7f7b6f
```