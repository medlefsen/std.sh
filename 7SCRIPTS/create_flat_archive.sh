#!/usr/bin/env bash
# create_flat_archive.sh
# Usage:
#   ./create_flat_archive.sh /chemin/de/base sortie.tar.gz
# Example:
#   ./create_flat_archive.sh /home/cam/mon-projet mondocs-20251030.tar.gz

set -euo pipefail

BASE="${1:-.}"          # chemin racine où chercher
OUT="${2:-archive_docs.tar.gz}"
TMPDIR="$(mktemp -d "${TMPDIR:-/tmp}/flatdocs.XXXXXX")"
MANIFEST="$TMPDIR/MANIFEST.csv"
LOG="$TMPDIR/process.log"
MAX_NAME_CHARS=40       # longueur max du segment principal du nom de fichier
DATEFMT="%Y%m%d"        # format date courte
EXTS="md txt odt"       # extensions to include (space-separated)

echo "BASE=$BASE" >"$LOG"
echo "TMPDIR=$TMPDIR" >>"$LOG"
echo "OUT=$OUT" >>"$LOG"
echo "date,orig_path,archive_name,birth_or_mtime,used_type,sha256" >"$MANIFEST"

# sanitize function: keep letters/numbers/._- and replace others with _
sanitize() {
  local s="$1"
  # transliterate spaces and slashes
  s="${s// /_}"
  # replace illegal chars
  s="$(echo "$s" | sed -E 's/[^A-Za-z0-9._-]/_/g')"
  # collapse multiple underscores
  s="$(echo "$s" | sed -E 's/_{2,}/_/g')"
  echo "$s"
}

# get_birth_or_mtime <file>
# outputs: "<date_ISO>;<type>" where type is BIRTH or MTIME
get_birth_or_mtime() {
  local f="$1"
  local birth=""
  local mtime=""
  # Try GNU stat %w (birth time) ; if not supported it returns '-' on some systems
  if birth="$(stat -c %w -- "$f" 2>/dev/null)" && [ "$birth" != "-" ]; then
    echo "${birth};BIRTH" && return 0
  fi
  # Try BSD stat (mac / *BSD) -f %B gives epoch seconds for birth
  if birth="$(stat -f %B -- "$f" 2>/dev/null  || true)"; then
    # If stat -f returned numeric epoch and >0
    if [[ "$birth" =~ ^[0-9]+$ ]] && [ "$birth" -gt 0 ]; then
      # convert epoch to ISO
      birth_iso="$(date -d "@$birth" --iso-8601=seconds 2>/dev/null || date -r "$birth" --iso-8601=seconds 2>/dev/null || true)"
      if [ -n "$birth_iso" ]; then
        echo "${birth_iso};BIRTH" && return 0
      fi
    fi
  fi
  # fallback to mtime
  if mtime="$(stat -c %y -- "$f" 2>/dev/null || stat -f %Sm -- "$f" 2>/dev/null)"; then
    echo "${mtime};MTIME" && return 0
  fi
  # last resort: now
  echo "$(date --iso-8601=seconds);NOW"
}

# function to create unique filename in TMPDIR
make_archive_name() {
  local orig="$1"
  local birth_iso="$2"
  local used_type="$3"

  local base="$(basename "$orig")"
  local name_noext="${base%.*}"
  local ext="${base##*.}"

  # shorten name
  local short="$(echo "$name_noext" | cut -c1-$MAX_NAME_CHARS)"
  short="$(sanitize "$short")"

  # encode path fragment: relative dirname, replace / by __ and keep only last 3 components
  local rel="$(realpath --relative-to="$BASE" "$orig" 2>/dev/null || echo "$orig")"
  local dirpart="$(dirname "$rel")"
  # keep last up to 3 path components
  local dirshort="$(echo "$dirpart" | awk -F'/' '{n=NF; start=(n>3? n-2:1); out=$start; for(i=start+1;i<=n;i++) out=out"__"$i; print out}')"
  dirshort="$(sanitize "$dirshort")"

  # short date YYYYMMDD from birth_iso or mtime
  local shortdate
  if shortdate="$(date -d "$birth_iso" +"$DATEFMT" 2>/dev/null || date -r "$(date -d "$birth_iso" +%s 2>/dev/null || true)" +"$DATEFMT" 2>/dev/null || date +"$DATEFMT")"; then
    :
  else
    shortdate="$(date +"$DATEFMT")"
  fi

  local candidate="${short}__${dirshort}__${shortdate}.${ext}"
  # avoid collisions by appending counter or hash
  local i=0
  local final="$candidate"
  while [ -e "$TMPDIR/$final" ]; do
    i=$((i+1))
    final="${short}__${dirshort}__${shortdate}__${i}.${ext}"
  done
  echo "$final"
}

# find files and process
echo "Starting find..." >>"$LOG"
# build find pattern
find_cmd=(find "$BASE" -type f \( )
first=1
for e in $EXTS; do
  if [ $first -eq 1 ]; then
    find_cmd+=(-iname "*.${e}")
    first=0
  else
    find_cmd+=(-o -iname "*.${e}")
  fi
done
find_cmd+=( \) )
# execute find and loop
while IFS= read -r -d $'\0' file; do
  # skip files under TMPDIR by accident (if BASE is /)
  if [[ "$file" == "$TMPDIR"* ]]; then
    continue
  fi

  # retrieve birth/mtime
  read -r when used_type <<<"$(get_birth_or_mtime "$file" | awk -F\; '{print $1" "$2}')"
  # create archive name
  archname="$(make_archive_name "$file" "$when" "$used_type")"

  # copy file preserving timestamps & perms
  # cp --parents would keep hierarchy, we instead copy into flat tmp
  if cp --preserve=mode,timestamps -- "$file" "$TMPDIR/$archname" 2>/dev/null; then
    :
  else
    # fallback portable cp then touch
    cp -- "$file" "$TMPDIR/$archname"
    # try to set mtime reference (touch -r)
    touch -r "$file" "$TMPDIR/$archname" || true
  fi

  # ensure mtime matches original (touch -r)
  touch -r "$file" "$TMPDIR/$archname" || true

  # compute sha256 (fast for small files)
  if command -v sha256sum >/dev/null 2>&1; then
    sha="$(sha256sum "$TMPDIR/$archname" | awk '{print $1}')"
  else
    sha="$(shasum -a 256 "$TMPDIR/$archname" | awk '{print $1}')"
  fi

  # write manifest line: date now,orig_path,archive_name,birth_or_mtime,used_type,sha256
  echo "$(date --iso-8601=seconds),\"$file\",\"$archname\",\"$when\",\"$used_type\",\"$sha\"" >>"$MANIFEST"
  echo "Added: $file -> $archname (date=$when type=$used_type sha=$sha)" >>"$LOG"

done < <("${find_cmd[@]}" -print0)

# include original manifest copy
cp "$MANIFEST" "$TMPDIR/"

# create tar.gz (store as regular files, owner numeric)
echo "Creating tar.gz $OUT..." >>"$LOG"
tar -C "$TMPDIR" -czf "$OUT" --numeric-owner .

echo "Archive created: $OUT"
echo "Tmp dir preserved at $TMPDIR for inspection (you can rm -rf it)."
echo "If you want cleanup, uncomment the rm line at the end of this script."

# optionally clean up (commented)
# rm -rf "$TMPDIR"
