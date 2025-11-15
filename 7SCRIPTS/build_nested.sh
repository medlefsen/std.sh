#!/bin/bash

# Nombre de niveaux à générer (par défaut 6)
LEVELS="${1:-6}"
SCRIPT="nested.sh"

# Commencer par l'en-tête du script
SCRIPT_CONTENT="#!/bin/bash\n\n"

# Fonction récursive pour générer le code
generate_nested() {
    local depth="$1"
    local indent="$(printf '    %.0s' $(seq 1 "$depth"))"

    # Toujours écrire la déclaration de fonction sans indentation
    SCRIPT_CONTENT+="nested() {\n"

    if (( depth < LEVELS )); then
        local next_depth=$((depth + 1))
        generate_nested "$next_depth"
    fi

    # Ajouter le corps avec indentation
    SCRIPT_CONTENT+="${indent}echo \"$((LEVELS - depth + 1))\"\n"
    SCRIPT_CONTENT+="${indent}sleep 1\n"

    if (( depth < LEVELS )); then
        SCRIPT_CONTENT+="${indent}nested\n"
    fi

    SCRIPT_CONTENT+="}\n\n"
}

# Générer les fonctions imbriquées
generate_nested 0

# Ajouter les appels finaux
SCRIPT_CONTENT+="nested\n"
SCRIPT_CONTENT+="echo GO\n"
SCRIPT_CONTENT+="3src go go\n"

# Écrire dans le fichier
echo -e "$SCRIPT_CONTENT" > "$SCRIPT"
chmod +x "$SCRIPT"

echo "✔️ Script $SCRIPT généré avec $LEVELS niveaux correctement alignés." >&2
