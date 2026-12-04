#!/usr/bin/env bash
# Rappel de release (PRD 019) : la version de develop a-t-elle un tag local ? Sinon, écrit le rappel de la fusion dans main et du tag.
#
# Usage : scripts/release-en-attente.sh      (sans argument ; lecture seule, sans réseau : aucune commande Git ne contacte un distant ni n'écrit)
#   Version de develop : contenu du fichier désigné par la clé VERSION_FILE (vide = aucun rappel) dans le DERNIER COMMIT de la branche locale develop,
#   pas dans le dossier de travail. Tags de version : tags locaux de nom v<a>.<b>.<c> (chiffres seulement) ; les autres noms sont ignorés.
# Sortie : le rappel (cinq lignes), « AUCUNE RELEASE EN ATTENTE : v<v> est taguée », « RELEASE : aucun fichier de version configuré »
#   ou « RELEASE : calcul impossible (<motif>) ».
# Code de sortie : 0 ; 1 si le calcul est impossible ; 64 si un argument est fourni.
# Les valeurs lues (clé, fichier de version, noms de tags) sont des données non fiables : validées par un motif strict, jamais évaluées ni sourcées.
set -uo pipefail
export LC_ALL=C # classes de caractères en octets (chiffres, contrôles) ; les longueurs de chemin sont des octets

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"

[ $# -eq 0 ] || { echo "Usage : scripts/release-en-attente.sh" >&2; exit 64; }

impossible() { echo "RELEASE : calcul impossible ($1)"; exit 1; }

config_valeur_exacte VERSION_FILE "$VERSION_FILE_DEFAUT"
fichier="$CONFIG_VALEUR"
if [ -z "$fichier" ]; then echo "RELEASE : aucun fichier de version configuré"; exit 0; fi

# Chemin du fichier de version (RG-14) : relatif, sans « .. », 255 octets au plus, sans caractère de contrôle ; refusé avant tout appel à Git.
case "$fichier" in /*|*..*) impossible "fichier de version hors du dépôt" ;; esac
[ "${#fichier}" -le 255 ] || impossible "fichier de version hors du dépôt"
case "$fichier" in *[[:cntrl:]]*) impossible "fichier de version hors du dépôt" ;; esac

# Une seule lecture des références : la branche develop et les tags locaux (noms séparés par NUL : un nom hostile ne peut pas se couper en deux lignes).
# for-each-ref ajoute un saut de ligne après chaque enregistrement : retiré en tête (une fois) de chacun.
refs=()
while IFS= read -r -d '' ref; do refs+=("${ref#$'\n'}"); done < <(git for-each-ref --format='%(refname)%00' refs/heads/develop refs/tags 2>/dev/null)
develop=0; tags=()
for ref in ${refs[@]+"${refs[@]}"}; do
  case "$ref" in
    refs/heads/develop) develop=1 ;;
    refs/tags/*) tags+=("${ref#refs/tags/}") ;;
  esac
done
[ "$develop" -eq 1 ] || impossible "branche develop absente"

# Le fichier de version dans le dernier commit de develop : un fichier ordinaire ; un lien symbolique n'est pas suivi.
# Le chemin renvoyé doit être exactement celui demandé : « d/ », « ./d/VERSION » ou « d//VERSION » font lister ou lire autre chose qu'un fichier désigné.
entree=""; IFS= read -r -d '' entree < <(git --literal-pathspecs ls-tree -z refs/heads/develop -- "$fichier" 2>/dev/null)
mode="${entree%% *}"; objet="${entree#* blob }"; objet="${objet%%$'\t'*}"
[ "${entree#*$'\t'}" = "$fichier" ] || mode=""
case "$mode" in
  120000) impossible "fichier de version hors du dépôt" ;;
  100644|100755) ;;
  *) impossible "fichier de version absent de develop" ;;
esac

# Version (RG-01) : 64 octets lus au plus ; <a>.<b>.<c>, chaque nombre de 1 à 9 chiffres, suivie au plus d'une fin de ligne.
nombre='[0-9]{1,9}'
brut="$(git cat-file blob "$objet" 2>/dev/null | head -c 65 | tr '\000' '?'; printf x)"; brut="${brut%x}"
version="${brut%$'\n'}"
if ! [[ $version =~ ^($nombre)\.($nombre)\.($nombre)$ ]]; then impossible "version illisible dans develop"; fi

# Dernier tag de version (RG-03) : la plus grande version au sens numérique, atteignable ou non depuis develop.
motif_tag="^v($nombre)\.($nombre)\.($nombre)\$"
dernier=""; da=-1; db=-1; dc=-1
for tag in ${tags[@]+"${tags[@]}"}; do
  [[ $tag =~ $motif_tag ]] || continue
  [ "$tag" != "v$version" ] || { echo "AUCUNE RELEASE EN ATTENTE : v$version est taguée"; exit 0; }
  a=$((10#${BASH_REMATCH[1]})); b=$((10#${BASH_REMATCH[2]})); c=$((10#${BASH_REMATCH[3]}))
  if [ "$a" -gt "$da" ] || { [ "$a" -eq "$da" ] && { [ "$b" -gt "$db" ] || { [ "$b" -eq "$db" ] && [ "$c" -gt "$dc" ]; }; }; }; then
    dernier="$tag"; da="$a"; db="$b"; dc="$c"
  fi
done

# Commits de develop depuis ce tag (RG-04) : atteignables depuis develop et non depuis le tag ; sans tag, tous.
if [ -n "$dernier" ]; then
  n="$(git rev-list --count refs/heads/develop "^refs/tags/$dernier" 2>/dev/null)" || impossible "branche develop absente"
  ligne="Dernier tag local : $dernier ($n commit(s) sur develop depuis)"
else
  n="$(git rev-list --count refs/heads/develop 2>/dev/null)" || impossible "branche develop absente"
  ligne="Aucun tag local vX.Y.Z ($n commit(s) sur develop)"
fi

# Rappel (section 2.3 du PRD) : les commandes ne contiennent que la version validée.
printf '%s\n' "RELEASE EN ATTENTE : develop est en version $version, sans tag local v$version" "$ligne" \
  "À lancer par l'utilisateur, dans un dossier de travail sur main (la session ne fusionne pas dans main et ne tague pas) :" \
  "  git merge --no-ff develop" "  git tag v$version"
