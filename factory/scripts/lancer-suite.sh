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

# Dossier de travail de la cible (git worktree list --porcelain, lu comme des données) : l'issue par sa branche <type>/<issue>[-…], docs par sa branche, develop.
dossier_de_cible() { # dossier_de_cible <type> <cible> : chemin physique sur la sortie standard ; code 1 s'il n'y a pas exactement un dossier
  local motif trouves
  case "$1" in
    fin-issue|avant-fusion) motif="^refs/heads/[a-z]+/$2(-[A-Za-z0-9._-]*)?\$" ;;
    *) motif="^refs/heads/$2\$" ;;
  esac
  trouves="$(git worktree list --porcelain | awk -v re="$motif" '
    /^worktree / { chemin = substr($0, 10); next }
    /^branch / { if (substr($0, 8) ~ re) print chemin }')"
  [ -n "$trouves" ] && [ "$(printf '%s\n' "$trouves" | wc -l | tr -d ' ')" -eq 1 ] && [ -d "$trouves" ] || return 1
  (cd "$trouves" && pwd -P)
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

verrou_vivant() { kill -0 "$1" 2>/dev/null; } # le processus existe-t-il ?

# Prise atomique du verrou (lien matériel d'un fichier déjà complet : jamais de verrou vide ou partiel) ; un verrou dont le processus n'existe plus ou illisible est repris.
# Retour : 0 pris ; sinon refus immédiat sur la sortie standard, code 1. Le verrou périmé est écarté par un déplacement dont le contenu est recontrôlé :
# si un autre lanceur l'a déjà remplacé par un verrou vivant, celui-ci est remis en place.
verrou_prendre() { # verrou_prendre <texte du verrou>
  local texte="$1" essai avant perime
  printf '%s\n' "$texte" > "$verrou.$$" || return 1
  for essai in 1 2 3; do
    if ln "$verrou.$$" "$verrou" 2>/dev/null; then rm -f "$verrou.$$"; return 0; fi
    avant="$(cat "$verrou" 2>/dev/null)" || continue
    if verrou_analyser "$avant"; then
      if verrou_vivant "$v_pid"; then
        rm -f "$verrou.$$"
        refus "une suite tourne déjà ($v_type $v_cible sur $v_sha, lancée le $v_date)"
      fi
      perime="Verrou périmé repris : $v_type $v_cible sur $v_sha (processus terminé)"
    else
      perime="Verrou périmé repris : verrou illisible"
    fi
    mv "$verrou" "$verrou.perime.$$" 2>/dev/null || continue
    if [ "$(cat "$verrou.perime.$$")" = "$avant" ]; then
      rm -f "$verrou.perime.$$"; echo "$perime"
    else
      ln "$verrou.perime.$$" "$verrou" 2>/dev/null; rm -f "$verrou.perime.$$" # un verrou vivant a été écarté par erreur : remis en place
    fi
  done
  rm -f "$verrou.$$"
  refus "le verrou n'a pas pu être pris"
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
  dossier="$(dossier_de_cible "$type" "$cible")" || refus "dossier de travail introuvable ($cible)"
  court="$(git -C "$dossier" rev-parse --short HEAD)"
  journal="$dossier/.factory/suites/$cible-$court-$type.log"
  date_lancement="$(date '+%Y-%m-%dT%H:%M:%S')"
  verrou_prendre "$(verrou_texte "$$" "$type" "$cible" "$court" "$date_lancement" "$journal")" || exit $?
  mkdir -p "$dossier/.factory/suites"
  : > "$journal"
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

journal_nom() { printf '%s-%s-%s.log' "$(printf '%s' "$2" | tr '/' '-')" "$3" "$1"; } # journal_nom <type> <cible> <commit court>

commande_etat() {
  local type cible dossier court journal derniere
  if [ $# -eq 0 ]; then
    if verrou_analyser "$(cat "$verrou" 2>/dev/null)" && verrou_vivant "$v_pid"; then
      printf 'SUITE EN COURS : %s %s sur %s, lancée le %s ; journal : %s\n' "$v_type" "$v_cible" "$v_sha" "$v_date" "$v_journal"; exit 3
    fi
    echo "SUITE : aucune en cours"; exit 0
  fi
  type="$1"; cible="${2:-}"
  case "$type" in
    develop) [ $# -eq 1 ] && cible=develop || usage ;;
    fin-issue|avant-fusion|docs) [ $# -eq 2 ] || usage ;;
    *) usage ;;
  esac
  cible_valide "$type" "$cible" || usage
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }
  dossier="$(dossier_de_cible "$type" "$cible")" || refus "dossier de travail introuvable ($cible)"
  court="$(git -C "$dossier" rev-parse --short HEAD)"
  journal="$dossier/.factory/suites/$(journal_nom "$type" "$cible" "$court")"
  if verrou_analyser "$(cat "$verrou" 2>/dev/null)" && verrou_vivant "$v_pid" && [ "$v_type" = "$type" ] && [ "$v_cible" = "$cible" ] && [ "$v_sha" = "$court" ]; then
    printf 'SUITE EN COURS : %s %s sur %s, lancée le %s ; journal : %s\n' "$type" "$cible" "$court" "$v_date" "$journal"; exit 3
  fi
  [ -e "$journal" ] || { printf 'SUITE : aucune pour %s %s sur %s\n' "$type" "$cible" "$court"; exit 4; }
  derniere="$(tail -n 1 "$journal" | head -c 200)"
  case "$derniere" in
    "SUITE FIN : OK") printf 'SUITE TERMINÉE : %s %s sur %s : OK ; journal : %s\n' "$type" "$cible" "$court" "$journal"; exit 0 ;;
    "SUITE FIN : ECHEC (code "*")")
      resultat="${derniere#SUITE FIN : }"
      printf 'SUITE TERMINÉE : %s %s sur %s : %s ; journal : %s\n' "$type" "$cible" "$court" "$resultat" "$journal"; exit 1 ;;
  esac
  printf 'SUITE TERMINÉE : %s %s sur %s : ECHEC (interrompue) ; journal : %s\n' "$type" "$cible" "$court" "$journal"; exit 1
}

commande_executer() {
  local type="${1:-}" cible="${2:-}" dossier code=0
  [ "${LANCER_SUITE_EXECUTEUR:-}" = 1 ] && [ $# -eq 2 ] && cible_valide "$type" "$cible" || usage
  dossier="$(dossier_de_cible "$type" "$cible")" || exit 1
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
  etat) commande_etat "$@" ;;
  executer) commande_executer "$@" ;;
  *) usage ;;
esac
