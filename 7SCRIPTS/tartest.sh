ARCHIVE="$1"  # adapte le nom ici

tar -tzvf "$ARCHIVE" | awk '
$1 ~ /^d/ { next }  # ignore les répertoires
{
  size = $4
  name = $7
  for (i = 8; i <= NF; i++) name = name " " $i

  cmd = "test -e \"" name "\""
  exists = (system(cmd) == 0)

  if (exists) {
    cmd = "stat -c%s \"" name "\" 2>/dev/null"
    cmd | getline lsize
    close(cmd)

    if (lsize == size)      status = "EXISTE=même taille"
    else if (lsize > size)  status = "EXISTE>ARCHIVE"
    else                    status = "ARCHIVE>EXISTE"
  } else {
    lsize = "-"
    status = "NOUVEAU"
  }

  printf "%-60s %10s %10s  %s\n", name, size, lsize, status
}'
