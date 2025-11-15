# ========================================
# PATCH OMEGA-1.1.2 — Correctifs Import CSV
# - Suppression de l'option obsolète --result-format
# - Vérification interactive du mot de passe MySQL
# - Préparation au support pnpc.csv
# ========================================

#!/bin/bash
# VERSION: 1.1.9

# build_computer.sh : Import/Mise à jour en masse des produits Commerce depuis un CSV.

set -euo pipefail
# Check for MySQL credentials
if ! grep -q '[client]' ~/.my.cnf 2>/dev/null; then
  echo '⚠️ Aucun fichier ~/.my.cnf trouvé. MySQL demandera peut-être un mot de passe.'
fi
ensure_csv_ready() {
  local file="$1"
  if [[ ! -f "$file" ]]; then
    echo "⚠️ Fichier $file manquant. Tentative de téléchargement..."
    wget -q -O "$file" "https://3src.com/sites/3src/files/$file"
    if [[ $? -eq 0 ]]; then
      echo "✅ Fichier $file récupéré avec succès."
    else
      echo "❌ Échec du téléchargement du fichier $file."
    fi
  fi
}


# --- Paramètres et gestion des arguments ---
CSV_DEFAULT="Produits_enrichis_pour_Drupal.csv"
# Prise en charge de --supplier=nom ou supplier nom
SUPPLIER=""
# Affichage de l’aide
if [[ "${1:-}" == "--help" ]]; then
  echo "Usage: $0 [--supplier=nom] ou [supplier nom]"
  echo "       Fournir un fichier nommé <supplier>.csv ou le fichier par défaut : Produits_enrichis_pour_Drupal.csv"
  exit 0
fi

# Analyse des arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --supplier=*) SUPPLIER="${1#*=}" ;;
    --supplier) shift; SUPPLIER="$1" ;;
    *) echo "Argument inconnu: $1"; exit 1 ;;
  esac
  shift
done

# Définir le fichier CSV à utiliser
if [[ -n "$SUPPLIER" ]]; then
  CSV_FILE="${SUPPLIER}.csv"
else
  CSV_FILE="$CSV_DEFAULT"
fi
# Détermination du fournisseur à partir du nom du fichier CSV (sans extension)
SUPPLIER_NAME=$(basename "$CSV_FILE" .csv)
# Création d'un ID technique (minuscules, sans espaces) pour le fournisseur
SUPPLIER_ID=$(echo "$SUPPLIER_NAME" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '_')
DATE=$(date +%Y%m%d)
echo "Import depuis : $CSV_FILE"
# Vérification / récupération automatique si nécessaire
ensure_csv_ready "$CSV_FILE"

if [[ ! -f "$CSV_FILE" ]]; then
  echo "[Erreur] Fichier CSV introuvable: $CSV_FILE"
  echo "Usage: $0 [--supplier=nom] ou [supplier nom]"
  exit 1
fi
# === Sauvegarde avant import ===
BACKUP_FILE="logs/backup_before_import_${SUPPLIER_ID}_${DATE}.sql"
echo "📦 Sauvegarde de sécurité avant import : $BACKUP_FILE..."
# PATCHED: TABLES=$(drush sql-query "SHOW TABLES LIKE 'commerce_%'" --result-format=csv | tail -n +2 | tr '\n' ' ')
if [[ -n "$TABLES" ]]; then
# 📥 Saisie sécurisée du mot de passe root MySQL
read -s -p "Entrez le mot de passe MySQL root (non affiché) : " MYSQL_PASS; echo

# 🛡️ Vérification que le mot de passe n’est pas vide
if [[ -z "$MYSQL_PASS" ]]; then
  echo "❌ Mot de passe requis. Abandon."
  exit 1
fi

# 📦 Sauvegarde de la table 'commerce_product_variation' dans drupal
BACKUP_FILE="backup_commerce_product_variation_$(date +%Y%m%d_%H%M%S).sql"
TABLES="commerce_product_variation commerce_product commerce_store commerce_product__*"

echo "💾 Sauvegarde de la base dans : $BACKUP_FILE"
mysqldump -u root --password="$MYSQL_PASS" 3SRC $TABLES > "$BACKUP_FILE"
else
  echo "[⚠] Impossible de déterminer les tables commerce à sauvegarder."
fi
# Définition des IDs et labels utilisés
PRODUCT_TYPE_ID="computer_part_by_${SUPPLIER_ID}"
PRODUCT_TYPE_LABEL="Computer part by ${SUPPLIER_NAME}"
STORE_NAME="Computer by ${SUPPLIER_NAME}"
VARIATION_TYPE_ID="${PRODUCT_TYPE_ID}"
if ! command -v bc >/dev/null 2>&1; then
  echo "Erreur : 'bc' est requis pour calculer les prix. Installez-le avec apt install bc"
  exit 1
fi
LOG_DIR="logs"
DATE=$(date +%Y%m%d)
# Préparer le dossier de logs
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/modifications_${SUPPLIER_ID}_${DATE}.csv"
echo "SKU,Action,Details" > "$LOG_FILE"

# Vérifier l'existence du fichier CSV
if [[ ! -f "$CSV_FILE" ]]; then
    echo "Fichier CSV '$CSV_FILE' non trouvé. Fin du script."
    exit 1
fi

# Vérification des en-têtes du CSV (colonnes requises)
HEADER=$(head -n 1 "$CSV_FILE")
REQUIRED_COLUMNS=("SKU" "Category" "Manufacturer" "Description" "Price" "MinQty" "Pitch")
FALLBACK=false
for COL in "${REQUIRED_COLUMNS[@]}"; do
    if ! echo "$HEADER" | grep -q "$COL"; then
        echo "Colonne requise '$COL' non trouvée dans le CSV. Tentative de fallback sur le fichier XLSX..."
        FALLBACK=true
        break
    fi
done

# Fallback vers Excel si besoin
if $FALLBACK; then
    XLSX_FILE="Liste de Prix.xlsx"
    if [[ ! -f "$XLSX_FILE" ]]; then
        echo "Fichier XLSX '$XLSX_FILE' non trouvé. Fin du script."
        exit 1
    fi
    echo "Conversion du fichier XLSX '$XLSX_FILE' en CSV..."
    if command -v xlsx2csv >/dev/null 2>&1; then
        xlsx2csv "$XLSX_FILE" "$CSV_FILE"
    else
        echo "Erreur: l'outil 'xlsx2csv' n'est pas installé. Impossible de convertir le XLSX."
        exit 1
    fi
    # Re-vérifier les en-têtes
    HEADER=$(head -n 1 "$CSV_FILE")
    if ! echo "$HEADER" | grep -q "${REQUIRED_COLUMNS[0]}"; then
        echo "Le fichier XLSX converti ne contient pas les colonnes attendues. Fin du script."
        exit 1
    fi
fi

# --- 4. Création du type de produit si inexistant ---
echo "Création/Vérification du type de produit '${PRODUCT_TYPE_LABEL}'..."
drush php-eval "\$type = \Drupal\commerce_product\Entity\ProductType::load('${PRODUCT_TYPE_ID}'); if (!\$type) { \$type = \Drupal\commerce_product\Entity\ProductType::create(['id' => '${PRODUCT_TYPE_ID}', 'label' => '${PRODUCT_TYPE_LABEL}']); \$type->save(); }"

# --- 5. Attributs de produit pour chaque catégorie ---
echo "Création/Vérification des attributs de catégories..."
# Extraction des catégories uniques (2e colonne CSV) en ignorant l'en-tête
tail -n +2 "$CSV_FILE" | cut -d',' -f2 | sort | uniq | while IFS= read -r category; do
    # Génération d'un ID slugifié à partir de la catégorie
    attr_label="$category"
    raw_attr_id=$(echo "$category" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '_')
    max_field_id_length=32
    if [[ ${#raw_attr_id} -gt $max_field_id_length ]]; then
        hash_suffix=$(echo "$raw_attr_id" | sha1sum | cut -c1-8)
        attr_id="${raw_attr_id:0:$((max_field_id_length - 9))}_$hash_suffix"
        echo "⚠️ Attribut trop long détecté : '$raw_attr_id' → raccourci : '$attr_id'"
    else
        attr_id="$raw_attr_id"
    fi

    # Limiter l'ID à 32 caractères max (Drupal constraint)
    max_field_id_length=32
    if [[ ${#attr_id} -gt $max_field_id_length ]]; then
        hash_suffix=$(echo "$attr_id" | sha1sum | cut -c1-8)
        short_attr_id="${attr_id:0:$((max_field_id_length - 9))}_$hash_suffix"
        echo "⚠️ Attribut trop long détecté : '$attr_id'. Utilisation de l'ID raccourci : '$short_attr_id'"
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] '$attr_id' -> '$short_attr_id' (origine: '$attr_label')" >> "$LOG_DIR/attributs_tronqués.log"
        attr_id="$short_attr_id"
    fi

    # Créer l'attribut de produit s'il n'existe pas
    drush php-eval "\$attr = \Drupal\commerce_product\Entity\ProductAttribute::load('${attr_id}'); if (!\$attr) { \$attr = \Drupal\commerce_product\Entity\ProductAttribute::create(['id' => '${attr_id}', 'label' => '${attr_label}']); \$attr->save(); }"

    # Ajouter l'attribut au type de variation
    drush php-eval "\$attr = \Drupal\commerce_product\Entity\ProductAttribute::load('${attr_id}'); \$mgr = \Drupal::service('commerce_product.attribute_field_manager'); \$mgr->createField(\$attr, '${VARIATION_TYPE_ID}');"
done
# --- 6. Création de la boutique si inexistante ---
echo "Création/Vérification de la boutique '${STORE_NAME}'..."
drush php-eval "\$stores = \Drupal::entityTypeManager()->getStorage('commerce_store')->loadByProperties(['name' => '${STORE_NAME}']); if (empty(\$stores)) { \$store = \Drupal\\commerce_store\\Entity\\Store::create([ 'type' => 'default', 'uid' => 1, 'name' => '${STORE_NAME}', 'mail' => \Drupal::config('system.site')->get('mail'), 'address' => [ 'country_code' => 'FR', 'address_line1' => 'Adresse', 'locality' => 'Ville', 'administrative_area' => 'Region', 'postal_code' => '00000' ], 'default_currency' => 'EUR', 'billing_countries' => ['FR'] ]); \$store->save(); \$store->setDefault(TRUE); \$store->save(); }"

# --- 8. Vérification du nombre total de produits ---
echo "Comparaison du nombre de produits importés et existants..."
TOTAL_CSV=$(($(wc -l < "$CSV_FILE") - 1))
EXISTING_COUNT=$(drush php-eval "echo count(\Drupal::entityTypeManager()->getStorage('commerce_product')->loadByProperties(['type' => '${PRODUCT_TYPE_ID}']));")
echo "Produits dans le CSV : $TOTAL_CSV, produits existants en base : $EXISTING_COUNT"
if [[ "$TOTAL_CSV" -ne "$EXISTING_COUNT" ]]; then
    echo "Différence détectée. Continuer l'import ? (o/n)"
    read -r confirm
    if [[ "$confirm" != "o" && "$confirm" != "O" ]]; then
        echo "Abandon de l'import selon la demande de l'utilisateur."
        exit 0
    fi
fi

# --- 7. Traitement des produits ligne par ligne ---
echo "Import/Mise à jour des produits..."
tail -n +2 "$CSV_FILE" | while IFS=',' read -r index category manufacturer sku description price minqty pitch; do
    # Nettoyage des champs
    sku=$(echo "$sku" | tr -d '\r')
    # Retrait d'apostrophes dans la description pour éviter les problèmes de quotes
    description=$(echo "$description" | sed "s/'//g")
    # Calcul du prix de vente (prix * 1.3)
    sale_price=$(printf "%.2f" "$(echo "$price * 1.3" | bc -l)")
    # Extraction du texte 'valuable' (sans les parenthèses)
    valuable=$(echo "$pitch" | sed 's/(.*)//g' | sed 's/ *$//')
    # Vérifier l'existence du SKU (variation)
    exists=$(drush php-eval "\$vars = \Drupal::entityTypeManager()->getStorage('commerce_product_variation')->loadByProperties(['sku' => '${sku}']); echo empty(\$vars) ? 'no' : 'yes';")
    if [[ "$exists" == "yes" ]]; then
        echo "Mise à jour du SKU : $sku"
        # Mise à jour de la variation existante
        drush php-eval "\
\$vars = \Drupal::entityTypeManager()->getStorage('commerce_product_variation')->loadByProperties(['sku' => '${sku}']); \
\$variation = reset(\$vars); \
\$variation->setPrice(new \Drupal\\commerce_price\\Price('${sale_price}', \Drupal::config('commerce_price.settings')->get('default_currency'))); \
\$variation->set('field_valuable', '${valuable}'); \
\$variation->set('field_qty_by_computer', ${minqty}); \
\$variation->save();"
        echo "${sku},update,Produit mis à jour" >> "$LOG_FILE"
    else
        echo "Création du SKU : $sku"
        # Création de la variation et du produit associé
        drush php-eval "\
\$store = reset(\Drupal::entityTypeManager()->getStorage('commerce_store')->loadByProperties(['name' => '${STORE_NAME}'])); \
\$variation = \Drupal\\commerce_product\\Entity\\ProductVariation::create([ 'type' => '${VARIATION_TYPE_ID}', 'sku' => '${sku}', 'price' => new \Drupal\\commerce_price\\Price('${sale_price}', \Drupal::config('commerce_price.settings')->get('default_currency')) ]); \
\$variation->set('field_valuable', '${valuable}'); \
\$variation->set('field_qty_by_computer', ${minqty}); \
\$variation->save(); \
\$product = \Drupal\\commerce_product\\Entity\\Product::create([ 'type' => '${PRODUCT_TYPE_ID}', 'title' => '${description}', 'stores' => [\$store] ]); \
\$product->addVariation(\$variation); \
\$product->save();"
        echo "${sku},create,Nouveau produit créé" >> "$LOG_FILE"
    fi
done

echo "Import terminé. Journal de modifications : $LOG_FILE"
