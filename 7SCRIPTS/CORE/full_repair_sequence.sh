#!/bin/bash
# full_repair_sequence.sh - Séquence complète de réparation

set -euo pipefail

echo "🔧 Séquence de Réparation Complète ROMiii-ALIOD"
echo ""

# Couleurs
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Compteurs
STEP=0
TOTAL_STEPS=11
FAILED_STEPS=0

# Fonction d'exécution d'étape
run_step() {
    local step_name="$1"
    local step_command="$2"
    
    STEP=$((STEP + 1))
    
    echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}Étape $STEP/$TOTAL_STEPS: $step_name${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
    echo ""
    
    if eval "$step_command"; then
        echo ""
        echo -e "${GREEN}✅ Étape $STEP/$TOTAL_STEPS réussie${NC}"
        echo ""
        return 0
    else
        local exit_code=$?
        echo ""
        echo -e "${RED}❌ Étape $STEP/$TOTAL_STEPS échouée (code: $exit_code)${NC}"
        echo ""
        FAILED_STEPS=$((FAILED_STEPS + 1))
        
        # Demander si on continue
        echo -ne "${YELLOW}Continuer malgré l'échec? [y/N] ${NC}"
        read -r response
        
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo ""
            echo -e "${RED}Séquence interrompue${NC}"
            exit 1
        fi
        
        echo ""
        return 1
    fi
}

main() {

    echo "🔧 Séquence de Réparation Complète ROMiii-ALIOD"
    echo "   $TOTAL_STEPS étapes de validation et réparation"
    echo ""

# Démarrage
START_TIME=$(date +%s)


# 1. Préparation système
if [[ -f "prepare_system.sh" ]]; then
    run_step "Préparation de la structure" "bash prepare_system.sh"
fi

# 2. Génération des scripts de réparation
run_step "Génération des scripts de réparation" "bash create_repair_scripts.sh"

# 3. Correction des scripts générés
run_step "Correction des scripts générés" "bash fix_all_generated_scripts.sh"

# 4. Relocalisation des fichiers existants (NOUVEAU)
run_step "Relocalisation des fichiers existants" "bash relocate_files.sh || true"

# 5. Récupération des fichiers manquants (NOUVEAU)
if [[ -f "missing_files.list" ]]; then
    run_step "Récupération des fichiers manquants" "bash fetch_missing_files.sh"
fi

# 6. Création de 0CORE
run_step "Création de la couche conceptuelle" "bash create_0core.sh"

# 7. Création des dépendances critiques
run_step "Création des dépendances critiques" "bash create_critical_dependencies.sh"

# 8. Correction des chemins (maintenant les fichiers sont en place)
run_step "Correction des chemins de dépendances" "bash fix_dependency_paths.sh"

# 9. Création des liens symboliques
run_step "Création des liens symboliques" "bash create_symbolic_links.sh --non-interactive"

# 10. Validation finale
if [[ -f "system_validator.3src" ]]; then
    run_step "Validation du système" "bash system_validator.3src --hud || true"
fi
# 11. Invalidation finale
if [[ -f "system_invalidator.3src" ]]; then
    run_step "Validation du système dans son État" "bash system_invalidator.3src --full"
fi
# Fin
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

    echo ""
    echo "═══════════════════════════════════════════════════════"
    echo "         SÉQUENCE DE RÉPARATION TERMINÉE"
    echo "═══════════════════════════════════════════════════════"
    echo ""
    echo "Statistiques:"
    echo "  - Étapes totales: $TOTAL_STEPS"
    echo "  - Étapes réussies: $((TOTAL_STEPS - FAILED_STEPS))"
    echo "  - Étapes échouées: $FAILED_STEPS"
    echo "  - Durée: ${DURATION}s"
    echo ""
    
    if [[ $FAILED_STEPS -eq 0 ]]; then
        echo -e "${GREEN}✅ Séquence terminée avec succès${NC}"
        echo ""
        echo "Pour démarrer le système:"
        echo "  cd $(dirname "$RDPATH")"
        echo "  ./boot.3src"
        echo ""
        exit 0
    else
        echo -e "${YELLOW}⚠️  Séquence terminée avec $FAILED_STEPS erreur(s)${NC}"
        echo ""
        exit 1
    fi
}
main "$@"
