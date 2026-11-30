#!/usr/bin/env bash
# Contrôle d'une fusion dans develop (PRD 018, F-38) : refuse la fusion si son résultat contient une erreur de statut nouvelle.
#
# Usage : scripts/controle-fusion.sh   (sans argument ; appelé par les hooks pre-merge-commit et pre-commit, dans le dossier de travail où la fusion a lieu)
# Portée (RG-01, RG-12, RG-13) : une fusion en cours sur la branche develop ; partout ailleurs (autre branche, HEAD détaché, commit ordinaire), rien n'est
# lancé ni affiché et le code est 0. Fusion en cours : pendant git merge (hook pre-merge-commit), Git exporte une variable GITHEAD_<objet> par tête fusionnée
# et MERGE_HEAD n'existe pas encore ; pendant sa conclusion par git commit (hook pre-commit), MERGE_HEAD existe.
# GITHEAD_<objet> est un détail interne de Git, non documenté : son garde-fou est la suite (les fusions contrôlées de ca01 à ca08, ca10 et ca13 ne le seraient plus).
# État avant = contenu suivi du commit courant (HEAD) ; état après = l'index fusionné (RG-04 : l'arbre de travail ne compte pas).
# Les deux états sont extraits dans un dossier temporaire et contrôlés par le même scripts/statuts.sh, celui de l'état après (RG-05),
# avec les mêmes références Git (RG-03 : develop n'a pas encore bougé). statuts.sh est lancé exactement deux fois, sans cache (RG-02, D-111).
# Comparaison (RG-06) : seules les lignes « ERREUR » comptent ; la clé est le code et l'objet (texte jusqu'au premier « : »), comparée par égalité littérale.
# Contrôle impossible (RG-08) : un contrôle qui ne peut pas conclure refuse, avec son motif ; une ligne qui commence par « ERREUR » doit avoir la forme
# « ERREUR E<chiffres> <objet non vide> : <texte> » ; la sortie doit finir par le récapitulatif de statuts.sh, et le code 1 venir avec au moins une ligne ERREUR.
# Sorties (sortie d'erreur) : texte exact au PRD 018, section 4. La sortie de statuts.sh est une donnée : jamais évaluée, neutralisée et bornée à 300 caractères.
# Le dossier temporaire est supprimé à la sortie, y compris sur signal (bash exécute le piège EXIT avant de mourir d'un signal) ; aucune commande réseau.
# Codes : 0 fusion acceptée ou non contrôlée, 1 fusion refusée, 64 usage.
set -uo pipefail

NOUVELLES_MAX=50 # erreurs nouvelles listées au plus dans un refus (RG-07), les autres sont comptées
LIGNE_MAX=300    # caractères au plus d'une ligne recopiée de statuts.sh, suffixe « … » compris (section 4)

[ "$#" -eq 0 ] || { echo 'Usage : scripts/controle-fusion.sh' >&2; exit 64; }

fusion_en_cours() { [ -n "$(compgen -v GITHEAD_)" ] || git rev-parse -q --verify MERGE_HEAD >/dev/null; }
[ "$(git symbolic-ref -q HEAD)" = refs/heads/develop ] && fusion_en_cours || exit 0

# Les deux lignes écrites après chaque refus (RG-09).
refus_suite() {
  printf '%s\n' 'La fusion est en suspens : corrigez puis concluez par git commit, ou annulez par git merge --abort.' \
    "Passer outre (décision de l'utilisateur seulement) : git commit --no-verify, ou git merge --abort puis la même fusion avec --no-verify."
}
# impossible <motif> : refus pour contrôle impossible (RG-08), code 1.
impossible() { { printf 'STATUTS FUSION REFUSÉE : contrôle impossible (%s)\n' "$1"; refus_suite; } >&2; exit 1; }
ETAT_ILLISIBLE='état avant ou après illisible'
LIGNE_ILLISIBLE="ligne d'erreur illisible"
RECAPITULATIF='^STATUTS : [0-9]+ erreur\(s\), [0-9]+ avis$' # dernière ligne exigée de statuts.sh (expression de bash, appliquée par =~)

# shellcheck source=lib-constats.sh
. "$(dirname "$0")/lib-constats.sh" 2>/dev/null || impossible 'scripts/lib-constats.sh absent ou illisible' # constat_neutraliser : même neutralisation que statuts.sh

tmp=""
trap '[ -z "$tmp" ] || rm -rf "$tmp"' EXIT
tmp="$(mktemp -d "${TMPDIR:-/tmp}/controle-fusion.XXXXXX" 2>/dev/null)" || impossible "$ETAT_ILLISIBLE"
gitdir="$(git rev-parse --absolute-git-dir 2>/dev/null)" || impossible "$ETAT_ILLISIBLE"

# extraire_etats : $tmp/apres (index fusionné) et $tmp/avant (HEAD) ; l'avant reçoit factory/scripts et scripts de l'après (RG-05).
extraire_etats() {
  git checkout-index -a --prefix="$tmp/apres/" 2>/dev/null || impossible "$ETAT_ILLISIBLE"
  [ -f "$tmp/apres/scripts/statuts.sh" ] && [ -x "$tmp/apres/scripts/statuts.sh" ] || impossible 'scripts/statuts.sh absent ou non exécutable'
  { GIT_INDEX_FILE="$tmp/index.avant" git read-tree HEAD && GIT_INDEX_FILE="$tmp/index.avant" git checkout-index -a --prefix="$tmp/avant/"; } 2>/dev/null \
    || impossible "$ETAT_ILLISIBLE"
  rm -rf "$tmp/avant/factory/scripts" "$tmp/avant/scripts" && mkdir -p "$tmp/avant/factory" \
    && cp -RP "$tmp/apres/factory/scripts" "$tmp/avant/factory/" && cp -RP "$tmp/apres/scripts" "$tmp/avant/" || impossible "$ETAT_ILLISIBLE"
}

# cle_de <ligne> : $cle = le code et l'objet d'une ligne « ERREUR E<chiffres> <objet> : <texte> », vide pour une ligne qui ne commence pas par « ERREUR » ;
# toute autre ligne « ERREUR… » est illisible (RG-08).
cle_de() {
  local code objet
  cle=""
  case "$1" in ERREUR*) ;; *) return 0 ;; esac
  case "$1" in "ERREUR E"*" : "*) cle="${1#ERREUR }"; cle="${cle%%" : "*}" ;; esac
  case "$cle" in *" "*) ;; *) cle="" ;; esac # un code et un objet, séparés par une espace
  code="${cle%% *}"; objet="${cle#* }"
  case "${code#E}" in "" | *[!0-9]*) cle="" ;; esac
  [ -n "$objet" ] || cle=""
  [ -n "$cle" ] || impossible "$LIGNE_ILLISIBLE"
}

# statuts_lancer <avant|apres> : lance statuts.sh dans l'état extrait, avec les références du dépôt, et lit sa sortie : $cles et $erreurs = la clé
# et la ligne de chaque ligne ERREUR, dans l'ordre. Exigé (RG-08, D-132) : code 0 ou 1, sortie terminée par le récapitulatif
# « STATUTS : <e> erreur(s), <a> avis », et au moins une ligne ERREUR avec le code 1 ; sinon le contrôle est impossible (une panne n'est pas « aucune erreur »).
statuts_lancer() {
  local code ligne derniere=""
  (cd "$tmp/$1" && env -u GIT_INDEX_FILE -u GIT_WORK_TREE GIT_DIR="$gitdir" ./scripts/statuts.sh > "$tmp/$1.out" 2>/dev/null); code=$?
  [ -f "$tmp/$1.out" ] || impossible "$ETAT_ILLISIBLE"
  [ "$code" -le 1 ] || impossible "scripts/statuts.sh a rendu le code $code"
  cles=(); erreurs=()
  while IFS= read -r ligne || [ -n "$ligne" ]; do
    derniere="$ligne"; cle_de "$ligne"; [ -n "$cle" ] || continue
    cles+=("$cle"); erreurs+=("$ligne")
  done < "$tmp/$1.out"
  [[ "$derniere" =~ $RECAPITULATIF ]] && { [ "$code" -eq 0 ] || [ "${#cles[@]}" -gt 0 ]; } || impossible "scripts/statuts.sh a rendu le code $code"
}

extraire_etats
statuts_lancer avant
cles_avant=$'\n'
for cle in ${cles[@]+"${cles[@]}"}; do cles_avant="$cles_avant$cle"$'\n'; done
statuts_lancer apres
# Une ligne par clé de l'état après (la première) : déjà présente, ou nouvelle (gardée dans l'ordre de statuts.sh).
deja=0; vues=$'\n'; nouvelles=(); i=0
while [ "$i" -lt "${#cles[@]}" ]; do
  cle="${cles[$i]}"; ligne="${erreurs[$i]}"; i=$((i + 1))
  case "$vues" in *$'\n'"$cle"$'\n'*) continue ;; esac
  vues="$vues$cle"$'\n'
  case "$cles_avant" in *$'\n'"$cle"$'\n'*) deja=$((deja + 1)) ;; *) nouvelles+=("$ligne") ;; esac
done
if [ "${#nouvelles[@]}" -eq 0 ]; then
  printf 'STATUTS FUSION OK : aucune nouvelle erreur de statut (%d déjà présente(s))\n' "$deja" >&2
  exit 0
fi
# Refus : chaque ligne recopiée est neutralisée (constat_neutraliser) : sans caractère de contrôle, coupée à LIGNE_MAX - 1 caractères suivis de « … ».
{
  printf 'STATUTS FUSION REFUSÉE : %d nouvelle(s) erreur(s) de statut\n' "${#nouvelles[@]}"
  for ligne in "${nouvelles[@]:0:$NOUVELLES_MAX}"; do
    CONSTAT_VALEUR_MAX=$((LIGNE_MAX - 1)) constat_neutraliser "$ligne"; printf '%s\n' "$neutre"
  done
  [ "${#nouvelles[@]}" -le "$NOUVELLES_MAX" ] || printf '… et %d autre(s)\n' $((${#nouvelles[@]} - NOUVELLES_MAX))
  refus_suite
} >&2
exit 1
