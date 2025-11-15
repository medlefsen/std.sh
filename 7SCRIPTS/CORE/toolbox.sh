#!/bin/bash
# toolbox.sh - Outils partagés (wrapawk, grepawk) pour PNP/ECA/WSD
# Ces fonctions peuvent être "sourcées" par d'autres scripts Bash.

# Variables globales paramétrables (peuvent être modifiées par le contexte appelant avant utilisation)
GRP=""                # (Réservé) Exemple de groupe ou motif de regroupement, à définir selon besoin
GREP="grep"           # Commande grep à utiliser (peut être redirigée vers une implémentation spécifique si besoin)
SED="sed"             # Commande sed à utiliser
AWK="awk"             # Commande awk à utiliser
MAIN=""               # Motif principal à rechercher (peut être défini par --pattern ou contexte)
FILE=""               # Fichier d'entrée (peut être défini par --file ou contexte)
STAT='^@@'            # Motif pour les lignes de début de segment (ex: hunk diff commençant par @@)
HEADER='^\+\+\+'      # Motif pour les lignes de début de patch (ex: ligne commençant par "+++")
MEMO=()               # Tableau pour stocker des lignes ou résultats (facilite la réutilisation par d'autres scripts)

# Fonction de log unifié (utilise logger vers syslog pour intégration eca_dbug)
log_message() {
    local level="$1"   # niveau ou étiquette (INFO, WARN, ERR, etc.)
    local message="$2" # contenu du message
    # Préfixer avec nom de fonction appelante si disponible
    local prefix=""
    [[ "${FUNCNAME[1]}" != "" ]] && prefix="[${FUNCNAME[1]}] "
    # Envoyer vers syslog via logger (tag "toolbox" et niveau utilisateur par défaut)
    logger -t "toolbox" -- "$prefix$level: $message"
    # Éventuellement, on pourrait ajouter ici un second canal (ex: écriture dans un fichier ou appel HTTP) pour BPMN/Drupal.
}

# Fonction wrapawk: traite un flux ou fichier texte en utilisant AWK (typiquement pour extraire des blocs de texte autour d'un motif)
wrapawk() {
    # Parsing des arguments de wrapawk (similaire à grepawk)
    local mode="fallback"   # mode par défaut
    local pattern=""        # motif à rechercher (au sein des blocs)
    local file=""           # fichier d'entrée (optionnel, sinon utilise stdin)
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --mode)       mode="$2"; shift 2 ;;
            --pattern)    pattern="$2"; shift 2 ;;
            --file)       file="$2"; shift 2 ;;
            --*|-*)       # options non reconnues
                echo "wrapawk: option inconnue $1" >&2
                return 1 ;;
            *)  # Argument nu (sans indicateur) : peut être interprété comme motif ou fichier selon contexte
                if [[ -z "$pattern" ]]; then
                    pattern="$1"; shift
                elif [[ -z "$file" ]]; then
                    file="$1"; shift
                else
                    shift
                fi
                ;;
        esac
    done

    # Appliquer les valeurs par défaut globales si nécessaires
    [[ -z "$pattern" && -n "$MAIN" ]] && pattern="$MAIN"
    [[ -z "$file" && -n "$FILE" ]] && file="$FILE"

    # Log de début de traitement
    log_message "INFO" "wrapawk appelé (mode=$mode, motif=\"$pattern\", fichier=\"$file\")"

    if [[ "$mode" == "environment" ]]; then
        # *** Mode environment : délégué à l'environnement externe (ex: ECA/PNP) ***
        # Ce mode pourrait, par exemple, appeler un service ou une fonction de l'environnement
        # pour extraire les blocs; c'est un bloc extensible pour intégration future.
        if [[ -n "$pattern" ]]; then
            # Placeholder: Appel à un outil externe fictif 'ext_awk_tool'
            ext_awk_tool --extract-blocks "$pattern" "$file"
        fi
        # Journalisation du routage
        log_message "INFO" "wrapawk routé vers environnement externe (target=ext_awk_tool)"
    else
        # *** Mode fallback : utilisation de awk/sed localement ***
        # Objectif: extraire tous les blocs (ex: hunks d'un diff) délimités par STAT et contenant le motif recherché.
        # On utilise AWK pour parcourir le fichier et collecter les blocs entre les délimiteurs STAT (e.g. @@):contentReference[oaicite:2]{index=2}.
        $AWK -v pat="$pattern" -v stat_pat="$STAT" -v header_pat="$HEADER" '
            BEGIN {
                in_block = 0
                found = 0
                block_content = ""
            }
            $0 ~ header_pat {
                # Nouvelle section de patch (ex: nouvelle différence de fichier)
                # Si le bloc précédent contenait le motif, on l’affiche avant de réinitialiser.
                if (in_block && found) {
                    print block_content
                    print "-- Fin bloc correspondant --"
                }
                # Réinitialiser pour le nouveau fichier/section
                in_block = 0
                found = 0
                block_content = ""
                # On peut décider d’afficher le header de fichier ici si pertinent :
                # print $0
            }
            $0 ~ stat_pat {
                # Début d’un nouveau bloc (par ex, ligne @@ d’un diff)
                # Vider le contenu précédent si non vidé
                block_content = $0 "\n"
                in_block = 1
                found = 0
                next
            }
            {
                if (in_block) {
                    block_content = block_content $0 "\n"
                    if ($0 ~ pat) {
                        found = 1
                    }
                }
            }
            END {
                # A la fin, si le dernier bloc contient le motif, l’afficher.
                if (in_block && found) {
                    print block_content
                    print "-- Fin bloc correspondant --"
                }
            }
        ' "${file:--}"   # "${file:--}" utilise le fichier si fourni, sinon STDIN.
        # Remarque: Cette implémentation affiche chaque hunk (bloc entre @@) contenant le motif.
        # Les lignes de header '+++'/--- ne sont pas incluses dans les blocs affichés, mais on les gère en tant que séparateurs.
        # Cette approche utilise awk pour parcourir et filtrer le texte entre motifs, ce qui exploite la puissance d'AWK pour la manipulation de texte:contentReference[oaicite:3]{index=3}.
    fi
}

# Fonction grepawk: recherche un motif dans un fichier ou flux, avec possibilités d'enrobage via wrapawk.
grepawk() {
    # Parsing des arguments de grepawk
    local target=""    # cible d'environnement (ex: ownscript, divert, etc.)
    local mode="fallback"
    local pattern="" 
    local file=""
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --target)    target="$2"; shift 2 ;;
            --mode)      mode="$2"; shift 2 ;;
            --pattern)   pattern="$2"; shift 2 ;;
            --file)      file="$2"; shift 2 ;;
            --*|-*)      
                echo "grepawk: option inconnue $1" >&2
                return 1 ;;
            *)  # argument positionnel (motif ou fichier)
                if [[ -z "$pattern" ]]; then
                    pattern="$1"; shift
                elif [[ -z "$file" ]]; then
                    file="$1"; shift
                else
                    shift
                fi
                ;;
        esac
    done

    # Valeurs par défaut si pas spécifiés (prend depuis variables globales éventuellement définies)
    [[ -z "$pattern" && -n "$MAIN" ]] && pattern="$MAIN"
    [[ -z "$file" && -n "$FILE" ]] && file="$FILE"

    log_message "INFO" "grepawk appelé (target=$target, mode=$mode, motif=\"$pattern\", file=\"$file\")"

    if [[ "$mode" == "environment" ]]; then
        # *** Mode environment : utiliser l'environnement ciblé pour la recherche ***
        # Selon la cible, on redirige vers une commande ou fonction appropriée.
        case "$target" in
            ownscript)
                # Par exemple, appeler un script ou une fonction propre à 'ownscript' qui réalise la recherche.
                # Placeholder: on suppose une commande ownscript qui accepte --search.
                ownscript --search "$pattern" "$file"
                log_message "INFO" "Recherche déléguée à ownscript (motif=\"$pattern\")"
                ;;
            divert)
                # Par exemple, utiliser un outil 'divert' pour effectuer la recherche (peut-être un wrapper de grep dans ECA).
                divert --grep "$pattern" "$file"
                log_message "INFO" "Recherche déléguée à divert (motif=\"$pattern\")"
                ;;
            *)
                # Cible inconnue ou non spécifiée en mode environment
                log_message "WARN" "Cible d'environnement non spécifiée ou non reconnue, utilisation du fallback"
                # on repasse en fallback si pas de cible valide
                mode="fallback"
                ;;
        esac
        # (Note: Les appels ci-dessus à ownscript/divert sont indicatifs ; 
        # en pratique on pourrait vérifier leur existence avec `type` ou gérer leurs retours.)
    fi

    if [[ "$mode" == "fallback" ]]; then
        # *** Mode fallback : utiliser grep/awk/sed locaux ***
        # On utilise grep pour trouver le motif, puis awk/sed pour post-traiter si nécessaire.
        # Utilisation de grep avec options de contexte si besoin (on pourrait paramétrer via GRP).
        local grep_out
        if [[ -n "$file" ]]; then
            # -n pour obtenir numéros de ligne (peut aider à contexte), -H pour afficher nom de fichier si besoin
            grep_out=$($GREP -H -n -E "$pattern" "$file" 2>&1)
        else
            # lecture depuis l'entrée standard
            grep_out=$($GREP -H -n -E "$pattern" 2>&1)
        fi

        # Stocker le résultat dans MEMO (une ligne par élément du tableau)
        IFS=$'\n' read -r -d '' -a MEMO <<< "${grep_out}" || true

        # Parcourir les résultats pour traitement
        local line
        for line in "${MEMO[@]}"; do
            # Détection d'un message grep indiquant un fichier binaire
            if [[ "$line" =~ ^Binary\ file\  ]]; then
                # Si grep signale "Binary file ... matches", on journalise un avertissement au lieu de l'afficher tel quel.
                log_message "WARN" "Fichier binaire détecté lors de la recherche : $(echo "$line" | $SED -E 's/^Binary file //; s/ matches$//')"
                # (On pourrait implémenter un traitement spécifique, ex: ignorer ou extraire différemment le contenu binaire.)
                continue  # on saute l'affichage de cette ligne
            fi
            # Gestion des lignes de patch (+++ @@) dans les résultats : 
            if [[ "$line" =~ $HEADER || "$line" =~ $STAT ]]; then
                # Éviter que les motifs de patch soient interprétés comme regex plus tard, ou simplement les marquer
                # Ici on peut décider de ne pas traiter spécialement à l'unité, car wrapawk s'en chargera globalement.
                : 
            fi
            # Affichage par défaut de la ligne résultante (peut être redirigé ou post-traité)
            echo "$line"
        done

        # Si des lignes correspondent à des sections de patch, on peut appeler wrapawk pour extraire tout le bloc de contexte
        if [[ "$pattern" != "" && "$file" != "" ]]; then
            # Vérifier si l'une des lignes trouvées est un contexte de diff 
            if printf "%s\n" "${MEMO[@]}" | $GREP -q -E "$HEADER|$STAT"; then
                # Appel à wrapawk en fallback pour extraire les blocs complets contenant le motif
                echo "-- Blocs complets contenant '${pattern}' : --"
                wrapawk --pattern "$pattern" --file "$file" --mode fallback
            fi
        fi
    fi
}

