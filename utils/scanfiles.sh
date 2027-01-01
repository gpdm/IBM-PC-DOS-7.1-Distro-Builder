#!/usr/bin/env bash
# Scan DOS executables for potential version checks.

set -euo pipefail
export LC_ALL=C

for tool in deark perl; do
    command -v "$tool" >/dev/null || { echo "ERROR: required tool missing: $tool" >&2; exit 1; }
done

scan_file () {
    perl -0777 -e '
    my %patterns = (
        "3D0700"       => "CMP AX,0007h",
        "3D0007"       => "CMP AX,0700h",
        "83F807"       => "CMP AX,7",
        "81F80700"     => "CMP AX,0007h",
        "81F80007"     => "CMP AX,0700h",
        "3C07"         => "CMP AL,7",
        "80F807"       => "CMP AL,7",
        "80FC07"       => "CMP AH,7",
        "80FB07"       => "CMP BL,7",
        "80FF07"       => "CMP BH,7",
        "83FB07"       => "CMP BX,7",
        "81FB0700"     => "CMP BX,0007h",
        "81FB0007"     => "CMP BX,0700h",
        "B430CD21"     => "GET DOS VERSION (INT 21h/AH=30h)",
        "B80030CD21"   => "GET DOS VERSION (INT 21h/AX=3000h)",
        "B80130CD21"   => "GET DOS VERSION (INT 21h/AX=3001h)",
        "B80633CD21"   => "GET TRUE DOS VERSION (INT 21h/AX=3306h)",
        "B433B006CD21" => "GET TRUE DOS VERSION (INT 21h/AX=3306h)",
        "B006B433CD21" => "GET TRUE DOS VERSION (INT 21h/AX=3306h)",
    );
    my $pattern = join("|", map { quotemeta(pack("H*", $_)) } sort keys %patterns);

    my ($file, $input) = @ARGV;
    open my $fh, "<:raw", $input or die "cannot read $input: $!\n";
    my $data = <$fh>;
    close $fh;
    exit 0 unless defined $data;

    my $label = $input eq $file ? $file : "$file  UNPACKED";

    while ($data =~ /$pattern/g) {
        my $offset = $-[0];
        my $end = $+[0];
        my $bytes = uc(unpack("H*", $&));
        my $start = $offset > 16 ? $offset - 16 : 0;
        my $before = uc(unpack("H*", substr($data, $start, $offset - $start)));
        my $after = uc(unpack("H*", substr($data, $end, 16)));

        printf "%s  Offset: %06Xh  Bytes: %s  %s\n",
            $label, $offset, $bytes, $patterns{$bytes};
        printf "    Context: %s [%s] %s\n", $before, $bytes, $after;
    }
    ' -- "$1" "$2"
}

project_dir="$(cd "$(dirname "$0")/.." && pwd -P)"
source_dir="$(cd "${1:-.}" && pwd -P)"
candidates="$project_dir/BUILD/patch_candidates"
mkdir -p "$candidates"
candidates="$(cd "$candidates" && pwd -P)"

case "$source_dir/" in
    "$candidates/"*) echo "ERROR: cannot scan the patch candidates directory" >&2; exit 1 ;;
esac

tmp="$(mktemp -d "${TMPDIR:-/tmp}/scanfiles.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
unpack_dir="$tmp/unpacked"

find "$source_dir" -path "$candidates" -prune -o \
    -type f \( -iname '*.exe' -o -iname '*.com' -o -iname '*.sys' \) -print0 |
(
    rc=0
    while IFS= read -r -d '' file; do
        input="$file"
        info="$(deark -l "$file" 2>&1)" || true

        if grep -Fq -e 'Standard warning about executable decompression' -e '"-opt execomp"' <<< "$info"; then
            mkdir "$unpack_dir"
            if ! info="$(deark -opt execomp -od "$unpack_dir" "$file" 2>&1)" ||
               ! grep -Fq 'Standard warning about executable decompression' <<< "$info"; then
                echo "ERROR: cannot decompress $file: $info" >&2
                rm -rf "$unpack_dir"
                rc=1
                continue
            fi

            unpacked=("$unpack_dir"/*)
            if [ "${#unpacked[@]}" -ne 1 ] || [ ! -f "${unpacked[0]}" ] || [ ! -s "${unpacked[0]}" ]; then
                echo "ERROR: unexpected decompression output: $file" >&2
                rm -rf "$unpack_dir"
                rc=1
                continue
            fi
            input="${unpacked[0]}"
        fi

        if ! matches="$(scan_file "$file" "$input")"; then
            rc=1
        elif [ -n "$matches" ]; then
            printf '%s\n' "$matches"
            dest="$candidates/${file#"$source_dir"/}"
            mkdir -p "${dest%/*}" && cp "$input" "$dest" || rc=1
        fi
        if [ "$input" != "$file" ]; then
            rm -rf "$unpack_dir"
        fi
    done
    exit "$rc"
)
