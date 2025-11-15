#!/bin/bash

# Dingbats pour effet miroir
UP="⬆️"
DOWN="⬇️"
SELECTED="🔷"
NORMAL="  "

# Menu items
OPTIONS=("🌕 Lumière" "🌑 Ombre" "🌊 Fluidité" "🪨 Rigidité")
CURRENT=0

draw_menu() {
    clear
    echo "🔮 Dualité: Choisis ta présence symbolique"
    echo ""
    for i in "${!OPTIONS[@]}"; do
        if [[ $i -eq $CURRENT ]]; then
            echo "$SELECTED ${OPTIONS[$i]}"
        else
            echo "$NORMAL ${OPTIONS[$i]}"
        fi
    done
    echo ""
    echo "$UP / $DOWN pour naviguer, [ENTRÉE] pour sélectionner"
}

while true; do
    draw_menu

    # Lire une touche sans [Entrée]
    IFS= read -rsn1 key
    case "$key" in
        $'\x1b')
            read -rsn2 rest
            case "$rest" in
                "[A") ((CURRENT--)) ;;  # Up arrow
                "[B") ((CURRENT++)) ;;  # Down arrow
            esac
            ;;
        "")
            echo ""
            echo "✨ Tu as choisi: ${OPTIONS[$CURRENT]}"
            break
            ;;
    esac

    # Reste dans les limites
    ((CURRENT < 0)) && CURRENT=0
    ((CURRENT >= ${#OPTIONS[@]})) && CURRENT=$((${#OPTIONS[@]} - 1))
done
