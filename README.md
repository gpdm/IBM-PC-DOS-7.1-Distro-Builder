# IBM PC DOS 7.1 Distribution Builder

This is my take on what an official distribution of IBM PC DOS 7.1 might have looked like, based on IBM's own DOS files.

## Why this project exists

I've wanted to do this for quite some time, ever since I first came across the unofficial MS-DOS 7.1 distribution by CDU many years ago.

Rather than putting together a DOS distribution packed with additional utilities, I wanted to stay as close as possible to what IBM itself might have released. I doubt IBM would have made much of a fuss about PC DOS 7.1 or introduced a whole bunch of new features. I'd imagine it to have been more of a gentle evolution of IBM PC DOS 7.0 and PC DOS 2000.

This is, of course, an unofficial project, and something I do purely for fun.

For some background, see also [this episode](https://www.youtube.com/watch?v=mv83DXTeScg) and [this one](https://www.youtube.com/watch?v=FzjKLzEr1xg) on my YouTube channel, [THE PHINTAGE COLLECTOR](https://www.youtube.com/@THEPHINTAGECOLLECTOR).

## Where things stand

This is still a work in progress. The builder uses IBM PC DOS 2000 as a starting point, overlaid with the PC DOS 7.1 files from the IBM ServerGuide Scripting Toolkit 1.3.07.

Some fixes I've made so far:

* `SYS.COM`, adapt the version checks to PC DOS 7.1.
* `SETVER.EXE`, fix the DOS version check.
* `HIMEM.SYS`, fix HMA relocation with the larger PC DOS 7.1 kernel.
* `FORMAT32.COM`, fix system transfer with the /S option when formatting a previously unformatted FAT32 partition.

Further patches will follow as I come across things that need fixing. For more details see [DISTFILES/patches](DISTFILES/patches/).

## Build on Linux and macOS

### Prerequisites

Requirements: Bash 3.2 or newer, curl, bsdtar (libarchive), mtools and standard shell and checksum utilities, including `shasum`. Building also requires Deark, xxd and patch. For regression testing, DOSBox-X and GNU diffutils are required. The test utilities are fetched automatically.

Install the additional dependencies, for example:

#### macOS (Homebrew)

```sh
brew install mtools deark

# If bsdtar is not available
brew install libarchive
export PATH="$(brew --prefix libarchive)/bin:$PATH"

# Regression tests
brew install diffutils dosbox-x
export DOSBOX_BIN="$(command -v dosbox-x)"

# Optional JUnit reporting
brew install uv
```

The remaining standard tools are usually already available on macOS. Make sure GNU `diff` is on your PATH for the regression tests.

#### Ubuntu

```sh
sudo apt-get update
sudo apt-get install -y mtools curl libarchive-tools libdigest-sha-perl \
  xxd patch git build-essential
```

For Deark, I use version 1.7.3 in my CI builds. If it is not available through your package manager, build it from source:

```sh
git clone --depth 1 --branch v1.7.3 \
  https://github.com/jsummers/deark.git /tmp/deark
make -C /tmp/deark -j"$(nproc)"
sudo install -m 755 /tmp/deark/deark /usr/local/bin/deark
```

For regression testing:

```sh
sudo apt-get install -y diffutils
sudo snap install dosbox-x
export DOSBOX_BIN="$(command -v dosbox-x)"
```

For optional JUnit reporting, install [uv](https://docs.astral.sh/uv/getting-started/installation/). For example, on Ubuntu:

```sh
sudo apt-get install -y python3-venv
python3 -m venv "$HOME/.local/venvs/pcdos-uv"
"$HOME/.local/venvs/pcdos-uv/bin/pip" install uv
export PATH="$HOME/.local/venvs/pcdos-uv/bin:$PATH"
```

For unattended runs without a graphical desktop, install `xvfb` and `xauth` and use `xvfb-run -a ./test.sh`.

### Original source files

Before building, create the `BUILD/cache/` directory and provide your own copies of the following files:

| File | Contents |
| --- | --- |
| `pcdos2000.iso` | Original IBM PC DOS 2000 CD image, containing `DOSFILES/` and `IMAGES/`. |
| `w311inst.zip` | Windows 3.11 installation files. |

To prepare `w311inst.zip`, copy the contents of all original Windows 3.11 installation floppy disks into a single common directory. Create a ZIP archive of the contents of that directory, so that `SETUP.EXE` and the remaining installation files reside directly in the root of the archive, rather than in separate disk directories.

Place both files in `BUILD/cache/`.

Both files are marked as local in [sources.conf](sources.conf). The builder neither downloads them nor checks their checksums. All other build inputs are downloaded and verified as defined in the source table.

### Build

```sh
./build.sh
```

The builder extracts the source archives using bsdtar, assembles the DOS files and applies the binary patches. Windows 3.11 setup files are extracted for the regression tests. Use `--no-refresh` to reuse verified downloads in `BUILD/cache/`.

Some original executables are compressed with PKLITE or other packers. Deark decompresses those that need patching where supported. The other executables are left as supplied. The framework supports UPX, but patched executables are not recompressed at present.

The resulting DOS files are placed in `BUILD/payload/`. The builder does not yet produce a disk set for distribution.

## Regression tests

After building the payload, run:

```sh
./test.sh
```

The test harness creates its own floppy and hard disk images and runs the tests in DOSBox-X. It covers system transfer and booting from floppy and FAT16 and FAT32 hard disks, HIMEM, EMM386, XMS RAM disks and SETVER.

The Windows tests include unattended installation and starting and exiting Windows 3.11, followed by a WinBench 95 stability test. I'm not interested in benchmark scores here, but in whether the patched HIMEM let's us properly run Windows, and that PC DOS 7.1 remains generally stable under a sustained Windows workload.

If DOSBox-X is not installed in the default macOS application location, set `DOSBOX_BIN` to the path of its executable.

### Interactive tests

For troubleshooting individual test cases, use:

```sh
./test-interactive.sh
```

Or run a specific test directly:

```sh
./test.sh --interactive t0501
```

The harness automatically runs any prerequisite tests before starting the selected test in interactive mode. You can rerun `TEST.BAT` inside DOS and use `FDAPM POWEROFF` to shutdown when done.

Build and test logs are written to `LOGS/BUILD/` and `LOGS/TEST/` respectively.


## Sources and licensing

I only provide the build framework, test harness and patches, not a ready to use PC DOS distribution. No original IBM DOS or Microsoft Windows binaries are included in this repository.
The build framework "IBM PC DOS 7.1 Distribution Builder" is free software distributed under the terms of the GNU General Public License, version 3 or any later version (GPL-3.0-or-later).

Copyright (C) 2026 Gianpaolo Del Matto (THE PHINTAGE COLLECTOR).

See [LICENSE](LICENSE) for the full license text.

Although various copies of IBM PC DOS and Microsoft Windows can be found on the Internet, you should of course own valid licences and the original media yourself.

The upstream sources, versions and checksums are listed in [sources.conf](sources.conf) and [harness/sources.conf](harness/sources.conf). All third party components retain their respective terms and licenses. See [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) for further details.

## Further reading

Some useful references: [VOGONS](https://www.vogons.org/viewtopic.php?t=93030), [BetaArchive](https://www.betaarchive.com/forum/viewtopic.php?t=41632), [Wikipedia](https://en.wikipedia.org/wiki/IBM_PC_DOS#PC_DOS_7.1) and the [Internet Archive](https://archive.org/details/pcdos-71_202408/1596021768.or.13082.png).

