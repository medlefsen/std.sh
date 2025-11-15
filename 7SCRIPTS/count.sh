#!/bin/bash

awk_script='
{
    size_str=$3;
    size = strtonum(size_str);

    printf "%s\t%s\t%s %s %s %s %s %s\n", $1, size_str, $4, $5, $6, $7, $8, $9;

    total_size += size;
}
END {
    total_size_kb = total_size / 1024;
    total_size_mb = total_size_kb / 1024;
    total_size_gb = total_size_mb / 1024;

    if (total_size_gb >= 1) {
        printf "-------------------------------------\n";
        printf "Total size: %.2fG\n", total_size_gb;
    } else if (total_size_mb >= 1) {
        printf "-------------------------------------\n";
        printf "Total size: %.2fM\n", total_size_mb;
    } else if (total_size_kb >= 1) {
        printf "-------------------------------------\n";
        printf "Total size: %.2fK\n", total_size_kb;
    } else {
        printf "-------------------------------------\n";
        printf "Total size: %d bytes\n", total_size;
    }
}
'
echo "Archive to count files:"
tar -tvf $1 | awk -e "$awk_script" | sort -k2 -n
