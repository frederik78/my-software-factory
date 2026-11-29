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

# shellcheck source=lib-constats.sh
. "$(dirname "$0")/lib-constats.sh" # constat_neutraliser : même neutralisation que statuts.sh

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

# cles_lire <fichier> : la clé (code et objet) de chaque ligne ERREUR, une par ligne, dans l'ordre.
cles_lire() {
  local ligne
  while IFS= read -r ligne || [ -n "$ligne" ]; do
    case "$ligne" in "ERREUR "*" : "*) ligne="${ligne#ERREUR }"; printf '%s\n' "${ligne%%" : "*}" ;; esac
  done < "$1"
}

extraire_etats || exit 1
statuts_lancer avant; statuts_lancer apres
cles_avant=$'\n'"$(cles_lire "$tmp/avant.out")"$'\n'
deja=0; vues=$'\n'
while IFS= read -r cle; do
  [ -n "$cle" ] || continue
  case "$vues" in *$'\n'"$cle"$'\n'*) continue ;; esac
  vues="$vues$cle"$'\n'
  case "$cles_avant" in *$'\n'"$cle"$'\n'*) deja=$((deja + 1)) ;; esac
done < <(cles_lire "$tmp/apres.out")
printf 'STATUTS FUSION OK : aucune nouvelle erreur de statut (%d déjà présente(s))\n' "$deja" >&2
exit 0
