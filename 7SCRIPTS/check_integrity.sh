# scripts/check_integrity.sh

#!/bin/bash

CHECKSUM_DB=".checksums.memory"

print_help() {
  echo "Usage: check_integrity.sh [--status | --against-memory] [file1 file2 ...]"
  echo "--status             : Affiche le SHA256 actuel pour les fichiers listés"
  echo "--against-memory     : Compare chaque fichier à la base .checksums.memory"
}

compute_checksum() {
  sha256sum "$1" | awk '{print $1}'
}

load_memory_checksum() {
  grep "  $1$" "$CHECKSUM_DB" | awk '{print $1}'
}

if [[ "$1" == "--status" ]]; then
  shift
  for f in "$@"; do
    [[ -f "$f" ]] && echo "$(compute_checksum "$f")  $f"
  done
  exit 0
elif [[ "$1" == "--against-memory" ]]; then
  shift
  for f in "$@"; do
    if [[ ! -f "$f" ]]; then
      echo "[❌] Missing: $f"
      continue
    fi
    current=$(compute_checksum "$f")
    memory=$(load_memory_checksum "$f")
    if [[ "$current" == "$memory" ]]; then
      echo "[✔] $f"
    else
      echo "[⚠️] $f mismatch!"
      echo "    Expected: $memory"
      echo "    Current : $current"
    fi
  done
  exit 0
else
  print_help
  exit 1
fi


# PATCH pour node_builder.sh (à insérer avant l'application de patch)
# Exemple dans node_builder.sh :

# Avant :
#   read -p "<press Enter> to apply patch"

# Ajouter :
echo "🔍 Vérification d’intégrité des fichiers cibles..."
./scripts/check_integrity.sh --against-memory ./ownscript ./cube.sh
