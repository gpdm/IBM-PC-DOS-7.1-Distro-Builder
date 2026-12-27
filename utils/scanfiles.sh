#!/usr/bin/env bash
# Scan files for potential PC DOS version checks.

set -euo pipefail
export LC_ALL=C

find "${1:-.}" -type f -exec perl -0777 -e '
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

    for my $file (@ARGV) {
        open my $fh, "<:raw", $file or die "cannot read $file: $!\n";
        my $data = <$fh>;
        close $fh;
        next unless defined $data;

        while ($data =~ /$pattern/g) {
            my $offset = $-[0];
            my $end = $+[0];
            my $bytes = uc(unpack("H*", $&));
            my $start = $offset > 16 ? $offset - 16 : 0;
            my $before = uc(unpack("H*", substr($data, $start, $offset - $start)));
            my $after = uc(unpack("H*", substr($data, $end, 16)));

            printf "%s  Offset: %06Xh  Bytes: %s  %s\n",
                $file, $offset, $bytes, $patterns{$bytes};
            printf "    Context: %s [%s] %s\n", $before, $bytes, $after;
        }
    }
' -- {} +
