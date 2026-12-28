# IBM PC DOS 7.1 Distribution Builder

This is the initial version of the IBM PC DOS 7.1 distribution builder, based on the shared TPC DOS build library.

At this stage the builder downloads and verifies the two upstream archives, then extracts the PC DOS 2000 CD and the IBM ServerGuide Scripting Toolkit into `BUILD/extracted/`.

Run `./build.sh` to acquire and extract the sources. Use `./build.sh --no-refresh` to reuse verified archives already in `BUILD/cache/`.

The existing build framework tools and 7-Zip (either `7z` or `7zz`) are required.

The builder does not yet assemble a payload, apply patches or create disk images. No IBM software is included in this project archive. The source archives and extracted files remain local to the build environment.

Known limitation in this snapshot: the unmodified common.sh 0.3.1 source loader still requires a component named `bootsector`. The source table intentionally contains only the two real IBM sources. Until the shared check is moved to the boot sector preparation stage, `build.sh` stops at `load_sources`. No dummy component has been added.


Some extra valuable links:

https://www.vogons.org/viewtopic.php?t=93030

https://en.wikipedia.org/wiki/IBM_PC_DOS#PC_DOS_7.1

https://archive.org/details/pcdos-71_202408/1596021768.or.13082.png

https://www.betaarchive.com/forum/viewtopic.php?t=41632



A Thinkpad recovery utility, which also contains a subset of IBM DOS 7.1:

https://thinkpads.com/support/Thinkpad-Drivers/download.lenovo.com/lenovo/content/ddfm/R50e.html
download:
https://thinkpads.com/support/drivers/rnr31_rrd.exe

See also: https://forum.thinkpads.com/viewtopic.php?p=381791&sid=4c539bc27119c868c5688c01b24e06dd#p381791
