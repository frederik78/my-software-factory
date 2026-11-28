#!/usr/bin/env bash
# Reprise du champ « branche » des issues existantes (PRD 007, RG-11, D-43) : outil de maintenance de la factory, lancé une fois à la livraison de 007-03
# et éprouvé par la suite (cas cs04_reprise de run.sh). Ce n'est pas une commande livrée aux projets (aucun lien dans scripts/).
#
# Usage : factory/scripts/tests/reprise-branches.sh [--ecrire]      (depuis la racine du projet)
# Pour chaque issue de docs/issues/ (hors modèle et README) dont le champ « branche » de l'en-tête est vide, cherche le nom dans l'historique :
#   - une branche locale existante <type>/<id>-… ;
#   - à défaut (branche supprimée après fusion), le nom lu dans un message de fusion de develop (« Merge branch '<nom>' … », premier parent seulement) ;
#   - pour une issue non démarrée (statut avant « En cours » dans la table des statuts) sans branche : la branche prévue feat/<nom du fichier sans .md>.
# Un candidat est un nom dont la partie après le premier « / » (le nom entier s'il n'en a pas) commence par « <id>- » (comparaison littérale).
# Un nom est retenu s'il est le SEUL candidat et qu'il se vérifie : <type>/<id>-<suite non vide>, <type> du modèle de branches d'AGENTS.md
# (feat, fix, docs, refactor, test, build), caractères [A-Za-z0-9._/-] seulement, sans « .. », 200 caractères au plus.
# Sortie : « RETENU <fichier> <nom> : <preuve> » ou « NON VERIFIE <fichier> : <raison> » par issue au champ vide, puis « REPRISE : <r> retenu(s), <n> non vérifié(s) ».
# Avec --ecrire, la ligne « branche: » vide de l'en-tête des issues retenues reçoit le nom ; aucune autre ligne n'est touchée (un CR en fin de cette ligne est conservé).
# L'en-tête est délimité comme dans lib-issues.sh : lignes « --- » exactes ; un fichier entièrement en CRLF a donc un en-tête non fermé (NON VERIFIE, intact).
# Sécurité (CS-04) : noms de branche, messages de fusion, champs et noms de fichier sont des données non fiables : jamais évalués, jamais passés à un shell
# ni utilisés comme motif ou option ; un nom non vérifié n'est jamais recopié dans la sortie ; un fichier refusé (lien symbolique, plus de 1 Mio) n'est pas lu.
# Code de sortie : 0 ; 1 si la table des statuts est illisible (table_exiger, message sur la sortie d'erreur) ; 64 pour un mauvais usage.
set -uo pipefail

ecrire=0
case "${1:-}" in
  "") ;;
  --ecrire) ecrire=1 ;;
  *) echo "Usage : $0 [--ecrire]" >&2; exit 64 ;;
esac
[ $# -le 1 ] || { echo "Usage : $0 [--ecrire]" >&2; exit 64; }

# shellcheck source=../lib-issues.sh
. "$(dirname "$0")/../lib-issues.sh"
table_exiger # la table des statuts dit quelles issues ne sont pas démarrées

TYPES_BRANCHE="feat fix docs refactor test build"

# fichier_affichable <chemin> : le chemin sans les caractères hors [A-Za-z0-9._/-] (un nom de fichier est une donnée non fiable)
fichier_affichable() { printf '%s' "$1" | LC_ALL=C tr -c 'A-Za-z0-9._/-' '?'; }

# nom_verifie <nom> <id> : vrai si le nom a la forme <type>/<id>-<suite> décrite en tête
nom_verifie() {
  local nom="$1" id="$2" type t ok=0
  [ "${#nom}" -le "$BRANCHE_LONGUEUR_MAX" ] || return 1
  case "$nom" in *[!A-Za-z0-9._/-]*|*..*) return 1 ;; esac
  type="${nom%%/*}"
  for t in $TYPES_BRANCHE; do [ "$type" = "$t" ] && ok=1; done
  [ "$ok" -eq 1 ] || return 1
  case "${nom#"$type"/}" in "$id"-?*) return 0 ;; esac
  return 1
}

# Sources de l'historique, lues une fois : branches locales, puis noms des fusions dans develop (avec l'identifiant court du commit de fusion).
branches=(); fusions=(); fusions_commit=()
while IFS= read -r b; do branches+=("${b#refs/heads/}"); done < <(git for-each-ref --format='%(refname)' refs/heads 2>/dev/null)
if git rev-parse -q --verify refs/heads/develop >/dev/null 2>&1; then
  while IFS=$'\x1f' read -r h s; do
    case "$s" in "Merge branch '"*"'"*) ;; *) continue ;; esac
    s="${s#Merge branch \'}"; s="${s%\'*}"
    fusions+=("$s"); fusions_commit+=("$h")
  done < <(git log --first-parent --merges --format='%h%x1f%s' refs/heads/develop 2>/dev/null)
fi

# candidat_de <nom> <id> : vrai si le nom désigne l'issue (partie après le premier « / », ou nom entier, commençant par « <id>- »)
candidat_de() { case "${1#*/}" in "$2"-*) return 0 ;; esac; return 1; }

# ecrire_champ <fichier> <nom> : remplit la première ligne « branche: » vide de l'en-tête (le nom, déjà vérifié, passe par l'environnement, jamais par le programme awk)
ecrire_champ() {
  local tmp; tmp="$(mktemp "${TMPDIR:-/tmp}/reprise.XXXXXX")" || return 1
  NOM_BRANCHE="$2" awk '
    NR == 1 { entete = ($0 == "---"); print; next }
    entete && $0 == "---" { entete = 0 }
    entete && !fait && index($0, "branche:") == 1 { cr = sub(/\r$/, ""); print "branche: " ENVIRON["NOM_BRANCHE"] (cr ? "\r" : ""); fait = 1; next }
    { print }
  ' "$1" > "$tmp" && cat "$tmp" > "$1"
  rm -f "$tmp"
}

issues_en_tetes_charger
retenus=0; non_verifies=0
for i in "${!ent_fichiers[@]}"; do
  f="${ent_fichiers[$i]}"; aff="$(fichier_affichable "$f")"
  if [ -n "${ent_refus[$i]}" ]; then echo "NON VERIFIE $aff : fichier non lu (${ent_refus[$i]})"; non_verifies=$((non_verifies + 1)); continue; fi
  [ "${ent_ok[$i]}" -eq 1 ] || { echo "NON VERIFIE $aff : en-tête non fermé"; non_verifies=$((non_verifies + 1)); continue; }
  [ -z "${ent_branches[$i]}" ] || continue
  id="${ent_ids[$i]}"
  issue_id_deductible "$id" || { echo "NON VERIFIE $aff : identifiant inutilisable"; non_verifies=$((non_verifies + 1)); continue; }
  if [ -z "$(awk 'NR == 1 { next } $0 == "---" { exit } index($0, "branche:") == 1 { print "o"; exit }' "$f")" ]; then
    echo "NON VERIFIE $aff : champ absent de l'en-tête"; non_verifies=$((non_verifies + 1)); continue
  fi
  noms=(); preuves=()
  for b in ${branches[@]+"${branches[@]}"}; do candidat_de "$b" "$id" && { noms+=("$b"); preuves+=("branche locale existante"); }; done
  for j in ${fusions[@]+"${!fusions[@]}"}; do
    candidat_de "${fusions[$j]}" "$id" || continue
    deja=0; for k in ${noms[@]+"${!noms[@]}"}; do [ "${noms[$k]}" = "${fusions[$j]}" ] && deja=1; done
    [ "$deja" -eq 1 ] || { noms+=("${fusions[$j]}"); preuves+=("fusion dans develop ${fusions_commit[$j]}"); }
  done
  if [ "${#noms[@]}" -eq 0 ] && statut_avant_travail issue "${ent_statuts[$i]}"; then
    noms+=("feat/$(basename "$f" .md)"); preuves+=("branche prévue d'une issue non démarrée")
  fi
  case "${#noms[@]}" in
    0) echo "NON VERIFIE $aff : aucune branche locale ni fusion dans develop"; non_verifies=$((non_verifies + 1)); continue ;;
    1) ;;
    *) echo "NON VERIFIE $aff : plusieurs candidats"; non_verifies=$((non_verifies + 1)); continue ;;
  esac
  nom_verifie "${noms[0]}" "$id" || { echo "NON VERIFIE $aff : nom non vérifié"; non_verifies=$((non_verifies + 1)); continue; }
  [ "$ecrire" -eq 0 ] || ecrire_champ "$f" "${noms[0]}" || { echo "NON VERIFIE $aff : écriture impossible"; non_verifies=$((non_verifies + 1)); continue; }
  echo "RETENU $aff ${noms[0]} : ${preuves[0]}"; retenus=$((retenus + 1))
done
echo "REPRISE : $retenus retenu(s), $non_verifies non vérifié(s)"
