#!/usr/bin/env bash
# Suite complète détachée de la session (PRD 021, issue 021-01). En construction (cycle CA-01).
set -uo pipefail
export LC_ALL=C

chemin_script="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
racine="$(cd "$(dirname "$0")/.." && pwd)"
cd "$racine" || exit 1

usage() {
  echo "Usage : scripts/lancer-suite.sh lancer fin-issue|avant-fusion <issue> | lancer docs <branche docs/…> | lancer develop | etat [<type> <cible>]" >&2
  exit 64
}
refus() { printf 'SUITE REFUSÉE : %s\n' "$1"; exit 1; }

dossier_de_cible() { # dossier_de_cible <type> <cible> : chemin sur la sortie standard
  local motif="^refs/heads/[a-z]+/$2(-[A-Za-z0-9._-]*)?$"
  git worktree list --porcelain | awk -v re="$motif" '
    /^worktree / { chemin = substr($0, 10); next }
    /^branch / { if (substr($0, 8) ~ re) print chemin }'
}
verrou="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)/factory-suite.lock"

commande_lancer() {
  local type="$1" cible="$2" dossier court journal
  dossier="$(dossier_de_cible "$type" "$cible")"
  court="$(git -C "$dossier" rev-parse --short HEAD)"
  mkdir -p "$dossier/.factory/suites"
  journal="$dossier/.factory/suites/$cible-$court-$type.log"
  : > "$journal"
  printf 'pid %s\n' "$$" > "$verrou"
  exec 3>>"$journal"
  LANCER_SUITE_EXECUTEUR=1 nohup bash "$chemin_script" executer "$type" "$cible" >&3 2>&3 3>&- </dev/null &
  printf 'SUITE LANCÉE : %s %s sur %s ; journal : %s\n' "$type" "$cible" "$court" "$journal"
}

commande_executer() {
  local type="$1" cible="$2" dossier code=0
  dossier="$(dossier_de_cible "$type" "$cible")"
  cd "$dossier" || exit 1
  "$dossier/scripts/fin-issue.sh" "$cible" </dev/null; code=$?
  rm -f "$verrou"
  if [ "$code" -eq 0 ]; then echo "SUITE FIN : OK"; else echo "SUITE FIN : ECHEC (code $code)"; fi
}

[ $# -ge 1 ] || usage
commande="$1"; shift
case "$commande" in
  lancer) commande_lancer "$@" ;;
  executer) commande_executer "$@" ;;
  *) usage ;;
esac
