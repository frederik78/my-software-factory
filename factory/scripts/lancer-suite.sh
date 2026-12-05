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

cible_valide() { # cible_valide <type> <cible> : liste blanche, jamais évaluée
  local re_issue='^[0-9]{3}-[0-9]{2}$' re_docs='^docs/[a-z0-9._-]+$'
  case "$1" in
    fin-issue|avant-fusion) [[ "$2" =~ $re_issue ]] ;;
    docs) [[ "$2" =~ $re_docs ]] && [ "${#2}" -le 100 ] && case "$2" in *..*) return 1 ;; esac ;;
    develop) [ "$2" = develop ] ;;
    *) return 1 ;;
  esac
}

dossier_de_cible() { # dossier_de_cible <type> <cible> : chemin sur la sortie standard
  local motif="^refs/heads/[a-z]+/$2(-[A-Za-z0-9._-]*)?$"
  git worktree list --porcelain | awk -v re="$motif" '
    /^worktree / { chemin = substr($0, 10); next }
    /^branch / { if (substr($0, 8) ~ re) print chemin }'
}
verrou="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)/factory-suite.lock"
neutraliser() { tr '\t\r\n' '   ' | tr -d '\000-\010\013\014\016-\037\177'; } # donnée recopiée : contrôles retirés, une seule ligne

# Le verrou est une donnée : une ligne « clé valeur » par champ, lue contre une liste blanche, jamais sourcée.
verrou_texte() { printf 'pid %s\ntype %s\ncible %s\nsha %s\ndate %s\njournal %s\n' "$1" "$2" "$3" "$4" "$5" "$6"; }
verrou_analyser() { # verrou_analyser <texte> : v_pid v_type v_cible v_sha v_date v_journal ; code 1 si une ligne manque ou sort de la liste blanche
  local cle valeur re_pid='^[0-9]{1,10}$' re_sha='^[0-9a-f]{4,40}$' re_date='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$'
  v_pid=""; v_type=""; v_cible=""; v_sha=""; v_date=""; v_journal=""
  while IFS=' ' read -r cle valeur; do
    case "$cle" in pid) v_pid="$valeur" ;; type) v_type="$valeur" ;; cible) v_cible="$valeur" ;; sha) v_sha="$valeur" ;; date) v_date="$valeur" ;; journal) v_journal="$valeur" ;; esac
  done <<< "$1"
  [[ "$v_pid" =~ $re_pid ]] && cible_valide "$v_type" "$v_cible" && [[ "$v_sha" =~ $re_sha ]] && [[ "$v_date" =~ $re_date ]] || return 1
  case "$v_journal" in /*.log) [ "$v_journal" = "$(printf '%s' "$v_journal" | neutraliser)" ] ;; *) return 1 ;; esac
}

commande_lancer() {
  local type="${1:-}" cible="${2:-}" dossier court journal
  case "$type" in
    develop) [ $# -eq 1 ] && cible=develop || usage ;;
    fin-issue|avant-fusion|docs) [ $# -eq 2 ] || usage ;;
    *) usage ;;
  esac
  cible_valide "$type" "$cible" || usage
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }
  dossier="$(dossier_de_cible "$type" "$cible")"
  court="$(git -C "$dossier" rev-parse --short HEAD)"
  mkdir -p "$dossier/.factory/suites"
  journal="$dossier/.factory/suites/$cible-$court-$type.log"
  : > "$journal"
  date_lancement="$(date '+%Y-%m-%dT%H:%M:%S')"
  verrou_texte "$$" "$type" "$cible" "$court" "$date_lancement" "$journal" > "$verrou.$$"
  ln "$verrou.$$" "$verrou"; rm -f "$verrou.$$"
  exec 3>>"$journal"
  # Détachée (RG-10, D-126) : session propre avec setsid, sinon groupe de processus propre (set -m) sous nohup, puis disown.
  if command -v setsid >/dev/null 2>&1; then
    LANCER_SUITE_EXECUTEUR=1 setsid bash "$chemin_script" executer "$type" "$cible" >&3 2>&3 3>&- </dev/null &
  else
    set -m
    LANCER_SUITE_EXECUTEUR=1 nohup bash "$chemin_script" executer "$type" "$cible" >&3 2>&3 3>&- </dev/null &
    disown "$!" 2>/dev/null
    set +m
  fi
  # Le verrou passe au processus de la suite (celui-ci le reprend à son démarrage, une fois détaché) : « lancer » ne rend la main qu'ensuite, sinon un signal au groupe du lanceur
  # pourrait encore atteindre la suite avant qu'elle ait quitté ce groupe.
  attente=0
  while [ "$attente" -lt 80 ]; do
    verrou_analyser "$(cat "$verrou" 2>/dev/null)" && [ "$v_pid" != "$$" ] && break
    sleep 0.05; attente=$((attente + 1))
  done
  printf 'SUITE LANCÉE : %s %s sur %s ; journal : %s\n' "$type" "$cible" "$court" "$journal"
}

verrou_adopter() { # le processus de la suite inscrit son identifiant dans le verrou (remplacement atomique)
  verrou_analyser "$(cat "$verrou" 2>/dev/null)" || exit 1
  verrou_texte "$$" "$v_type" "$v_cible" "$v_sha" "$v_date" "$v_journal" > "$verrou.$$" && mv -f "$verrou.$$" "$verrou"
}
verrou_liberer() { # le verrou est rendu s'il est encore à ce processus
  verrou_analyser "$(cat "$verrou" 2>/dev/null)" && [ "$v_pid" = "$$" ] && rm -f "$verrou"
  return 0
}

commande_executer() {
  local type="${1:-}" cible="${2:-}" dossier code=0
  [ "${LANCER_SUITE_EXECUTEUR:-}" = 1 ] && [ $# -eq 2 ] && cible_valide "$type" "$cible" || usage
  dossier="$(dossier_de_cible "$type" "$cible")"
  cd "$dossier" || exit 1
  trap 'verrou_liberer' EXIT
  verrou_adopter
  "$dossier/scripts/fin-issue.sh" "$cible" </dev/null; code=$?
  if [ "$code" -eq 0 ]; then echo "SUITE FIN : OK"; else echo "SUITE FIN : ECHEC (code $code)"; fi
}

[ $# -ge 1 ] || usage
commande="$1"; shift
case "$commande" in
  lancer) commande_lancer "$@" ;;
  executer) commande_executer "$@" ;;
  *) usage ;;
esac
