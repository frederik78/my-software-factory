#!/usr/bin/env bash
# Contrôle d'une fusion dans develop (PRD 018, F-38) : refuse la fusion si son résultat contient une erreur de statut nouvelle.
#
# Usage : scripts/controle-fusion.sh   (sans argument ; appelé par le hook pre-merge-commit, dans le dossier de travail où la fusion a lieu)
# État avant = contenu suivi du commit courant (HEAD) ; état après = l'index fusionné (RG-04 : l'arbre de travail ne compte pas).
# Les deux états sont extraits dans un dossier temporaire et contrôlés par le même scripts/statuts.sh, celui de l'état après (RG-05),
# avec les mêmes références Git (RG-03 : develop n'a pas encore bougé). statuts.sh est lancé exactement deux fois, sans cache (RG-02, D-111).
# Comparaison (RG-06) : seules les lignes « ERREUR » comptent ; la clé est le code et l'objet (texte jusqu'au premier « : »), comparée par égalité littérale.
# Sorties (sortie d'erreur) : texte exact au PRD 018, section 4. La sortie de statuts.sh est une donnée : jamais évaluée, neutralisée et bornée à 300 caractères.
# Codes : 0 fusion acceptée, 1 fusion refusée.
set -uo pipefail

NOUVELLES_MAX=50 # erreurs nouvelles listées au plus dans un refus (RG-07), les autres sont comptées
LIGNE_MAX=300    # caractères au plus d'une ligne recopiée de statuts.sh, suffixe « … » compris (section 4)

# shellcheck source=lib-constats.sh
. "$(dirname "$0")/lib-constats.sh" || exit 1 # constat_neutraliser : même neutralisation que statuts.sh

tmp="$(mktemp -d "${TMPDIR:-/tmp}/controle-fusion.XXXXXX")" || exit 1
trap 'rm -rf "$tmp"' EXIT
gitdir="$(git rev-parse --absolute-git-dir)" || exit 1

# extraire_etats : $tmp/avant (HEAD) et $tmp/apres (index fusionné) ; l'avant reçoit factory/scripts et scripts de l'après (RG-05).
extraire_etats() {
  GIT_INDEX_FILE="$tmp/index.avant" git read-tree HEAD && GIT_INDEX_FILE="$tmp/index.avant" git checkout-index -a --prefix="$tmp/avant/" || return 1
  git checkout-index -a --prefix="$tmp/apres/" || return 1
  rm -rf "$tmp/avant/factory/scripts" "$tmp/avant/scripts"; mkdir -p "$tmp/avant/factory"
  cp -RP "$tmp/apres/factory/scripts" "$tmp/avant/factory/" && cp -RP "$tmp/apres/scripts" "$tmp/avant/"
}

# statuts_lancer <avant|apres> : sortie de statuts.sh dans $tmp/<état>.out, lancé dans l'état extrait avec les références du dépôt.
statuts_lancer() {
  (cd "$tmp/$1" && env -u GIT_INDEX_FILE -u GIT_WORK_TREE GIT_DIR="$gitdir" ./scripts/statuts.sh > "$tmp/$1.out" 2>/dev/null)
}

# cle_de <ligne> : $cle = le code et l'objet d'une ligne « ERREUR <code> <objet> : <texte> » (vide pour toute autre ligne).
cle_de() {
  cle=""
  case "$1" in "ERREUR "*" : "*) cle="${1#ERREUR }"; cle="${cle%%" : "*}" ;; esac
}

extraire_etats || exit 1
statuts_lancer avant; statuts_lancer apres
cles_avant=$'\n'
while IFS= read -r ligne || [ -n "$ligne" ]; do
  cle_de "$ligne"; [ -z "$cle" ] || cles_avant="$cles_avant$cle"$'\n'
done < "$tmp/avant.out"
# Une ligne par clé de l'état après (la première) : déjà présente, ou nouvelle (gardée dans l'ordre de statuts.sh).
deja=0; vues=$'\n'; nouvelles=()
while IFS= read -r ligne || [ -n "$ligne" ]; do
  cle_de "$ligne"; [ -n "$cle" ] || continue
  case "$vues" in *$'\n'"$cle"$'\n'*) continue ;; esac
  vues="$vues$cle"$'\n'
  case "$cles_avant" in *$'\n'"$cle"$'\n'*) deja=$((deja + 1)) ;; *) nouvelles+=("$ligne") ;; esac
done < "$tmp/apres.out"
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
  printf '%s\n' 'La fusion est en suspens : corrigez puis concluez par git commit, ou annulez par git merge --abort.' \
    "Passer outre (décision de l'utilisateur seulement) : git commit --no-verify, ou git merge --abort puis la même fusion avec --no-verify."
} >&2
exit 1
