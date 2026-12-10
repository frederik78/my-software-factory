#!/usr/bin/env bash
# Suite complète détachée de la session (PRD 021, issue 021-01 ; D-124, D-125, D-126). Réservé à la session (un sous-agent ne le lance jamais).
#
# Usage : scripts/lancer-suite.sh lancer fin-issue <issue>      scripts/fin-issue.sh <issue> dans le dossier de l'issue
#         scripts/lancer-suite.sh lancer avant-fusion <issue>   fin-issue.sh puis la suite avec l'historique Git, en série, dans le dossier de l'issue (RG-18)
#         scripts/lancer-suite.sh lancer docs <branche>         la suite avec l'historique, dans le dossier où la branche docs/… est sortie
#         scripts/lancer-suite.sh lancer develop                scripts/verify-clean.sh dans le dossier de develop
#         scripts/lancer-suite.sh etat [<type> <cible>]         où en est une suite (develop n'a pas de cible : « etat develop »)
# Aucun autre argument : pas d'argument de build libre (FIN_ISSUE_ARGUMENTS reste la seule source). Les arguments sont validés en liste blanche (<issue> : 3 chiffres, tiret, 2 chiffres ;
#   <branche> : docs/ puis [a-z0-9._-], sans « .. », 100 caractères au plus) et jamais évalués ; le dossier de la cible est retrouvé par la branche (git worktree list), depuis n'importe quel dossier du dépôt.
# Détachée (RG-10, D-126) : « lancer » rend la main aussitôt que la suite a quitté le groupe de processus du lanceur ; elle continue si le processus qui l'a lancée, son groupe de processus ou son terminal
#   se terminent. Moyen : setsid s'il existe, sinon nohup avec un groupe de processus propre (set -m) et disown. Aucune dépendance. Le travail est fait par une seconde instance de ce script
#   (commande interne « executer », refusée sans la variable LANCER_SUITE_EXECUTEUR=1 posée par « lancer »), qui reprend le verrou à son démarrage : c'est le signal que le lanceur attend.
# Une à la fois (RG-11, D-125) : un verrou unique par dépôt, dans le dossier Git commun (factory-suite.lock), pris par un lien matériel d'un fichier complet (atomique : deux « lancer » simultanés,
#   un seul passe). Le verrou est une DONNÉE (processus, type, cible, commit, date, journal) lue ligne à ligne contre une liste blanche, jamais sourcée. Un verrou dont le processus n'existe plus,
#   ou illisible, est repris (« Verrou périmé repris : … »). Le verrou est rendu à la fin de la suite, quel que soit son résultat. Refus immédiat, sans file ni attente.
#   Limite : une suite lancée hors de ce script n'est pas verrouillée ; une suite tuée par KILL laisse ses processus fils.
# Journal (RG-12) : <dossier de la cible>/.factory/suites/<cible>-<commit court>-<type>.log (« / » de la cible remplacé par « - »), dossiers 700, fichier 600, remplacé s'il existe, ignoré par Git.
#   Un lien symbolique à la place de .factory, de .factory/suites ou du journal n'est pas suivi : « SUITE REFUSÉE : emplacement du journal non sûr ». Le journal reçoit la sortie standard et d'erreur
#   de la suite, puis, écrite par ce script après la fin du processus, la dernière ligne « SUITE FIN : OK » ou « SUITE FIN : ECHEC (code <n>) ». Suite OK : code 0 et, pour fin-issue (et la première partie
#   de avant-fusion), dernière ligne de la sortie de fin-issue.sh commençant par « FIN-ISSUE OK <issue> » ; pour develop, dernière ligne « VERIFY OK ». Un code 0 sans cette ligne est un échec : le journal
#   le dit, puis « SUITE FIN : ECHEC (code 0) ».
# Suite avec l'historique (docs, seconde partie de avant-fusion), sans résultat gardé, lancée directement dans le dossier de la cible (le dossier .git reste lisible) : dans le dépôt de la factory
#   (.factory-depot) factory/scripts/tests/run.sh ; ailleurs la commande de build de verify-clean.sh (COMMANDE_VERIFY, première ligne de .factory-verify, mvnw, gradlew).
# État (RG-13) : « etat » = la suite en cours ; « etat <type> <cible> » = l'état pour le HEAD du dossier de la cible, lu dans la dernière ligne du journal (exacte, jamais ailleurs, jamais recopiée) ;
#   un journal sans ligne « SUITE FIN » exacte et sans suite en cours vaut « ECHEC (interrompue) ». Lecture seule.
# Dossier propre exigé (RG-14, fichiers non suivis non ignorés compris) ; sinon refus, rien lancé ni écrit. Aucune opération distante.
# Configuration (PRD 035) : « lancer » refuse (64) une clé CONTAINER_SUITE* invalide du dossier de la cible, avant toute suite.
# Code de sortie : lancer 0 (lancée), 1 (refus) ; etat 0 (aucune en cours, terminée OK), 1 (terminée en échec, refus), 3 (en cours), 4 (aucune pour la cible) ; 64 usage ou configuration invalide.
set -uo pipefail
# Langue du lanceur (valeur ou absence), gardée pour la suite (PRD 033, RG-04) : le script lui-même travaille en C.
if [ "${LC_ALL+x}" = x ]; then langue_definie=1; langue_valeur="$LC_ALL"; else langue_definie=0; langue_valeur=""; fi
export LC_ALL=C

chemin_script="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
racine="$(cd "$(dirname "$0")/.." && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-config.sh
. "$(dirname "$chemin_script")/lib-config.sh"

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

# Emplacement du journal : ni .factory, ni .factory/suites, ni le journal ne sont des liens symboliques, et chacun est du bon type s'il existe.
journal_sur() { # journal_sur <dossier> <journal>
  local x
  for x in "$1/.factory" "$1/.factory/suites" "$2"; do [ ! -L "$x" ] || return 1; done
  [ ! -e "$1/.factory" ] || [ -d "$1/.factory" ] || return 1
  [ ! -e "$1/.factory/suites" ] || [ -d "$1/.factory/suites" ] || return 1
  [ ! -e "$2" ] || [ -f "$2" ] || return 1
}
journal_creer() { # journal_creer <dossier> <journal> : dossiers 700, journal neuf 600 (jamais ouvert en suivant un lien : création exclusive) ; descripteur 3 sur le journal
  journal_sur "$1" "$2" || return 1
  mkdir -p "$1/.factory/suites" && chmod 700 "$1/.factory" "$1/.factory/suites" || return 1
  rm -f "$2"
  ( umask 077; set -C; : > "$2" ) 2>/dev/null || return 1
  chmod 600 "$2" && exec 3>>"$2"
}
date_iso() { date '+%Y-%m-%dT%H:%M:%S'; }

instance_lancer() { # instance_lancer <commande...> : lance l'instance avec la variable interne (1) et la langue d'origine du lanceur (valeur, vide ou absente)
  if [ "$langue_definie" = 1 ]; then LANCER_SUITE_EXECUTEUR=1 LC_ALL="$langue_valeur" "$@"; else LANCER_SUITE_EXECUTEUR=1 env -u LC_ALL "$@"; fi
}

commande_lancer() {
  local type="${1:-}" cible="${2:-}" dossier court journal attente
  case "$type" in
    develop) [ $# -eq 1 ] && cible=develop || usage ;;
    fin-issue|avant-fusion|docs) [ $# -eq 2 ] || usage ;;
    *) usage ;;
  esac
  cible_valide "$type" "$cible" || usage
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Pas un dépôt Git." >&2; exit 64; }
  dossier="$(dossier_de_cible "$type" "$cible")" || refus "dossier de travail introuvable ($cible)"
  # Configuration de la suite en conteneur (PRD 035, RG-07), lue dans le dossier de la cible : une valeur invalide arrête tout avant journal, verrou et suite.
  (cd "$dossier" && config_conteneur_lire) || exit 64
  court="$(git -C "$dossier" rev-parse --short HEAD)"
  journal="$dossier/.factory/suites/$(journal_nom "$type" "$cible" "$court")"
  journal_sur "$dossier" "$journal" || refus "emplacement du journal non sûr" # avant l'état du dossier : un lien à la place de .factory y paraît comme un fichier non suivi
  [ -z "$(git -C "$dossier" status --porcelain --untracked-files=normal 2>/dev/null)" ] || refus "dossier de travail non propre ($cible)"
  verrou_prendre "$(verrou_texte "$$" "$type" "$cible" "$court" "$(date_iso)" "$journal")" || exit $?
  journal_creer "$dossier" "$journal" || { rm -f "$verrou"; refus "emplacement du journal non sûr"; }
  # Détachée (RG-10, D-126) : séparation du lanceur, jamais un signal ignoré (ni nohup, ni lancement asynchrone sans contrôle des tâches, qui ignorent HUP, INT et QUIT et que la suite hériterait) :
  # session propre avec setsid, lancé depuis un sous-shell (qui n'est pas chef de groupe, setsid peut donc créer la session), sinon groupe de processus propre (set -m) ; puis disown.
  # L'instance reçoit la langue du lanceur et la variable interne ; elle les retire avant de lancer la suite.
  # Les redirections portent sur le sous-shell, jamais sur l'appel de la fonction : bash y garderait une copie de la sortie du lanceur, et « lancer » à sortie capturée attendrait la fin de la suite.
  set -m
  if command -v setsid >/dev/null 2>&1; then
    ( instance_lancer setsid bash "$chemin_script" executer "$type" "$cible" ) >&3 2>&3 3>&- </dev/null &
  else
    ( instance_lancer bash "$chemin_script" executer "$type" "$cible" ) >&3 2>&3 3>&- </dev/null &
  fi
  disown "$!" 2>/dev/null
  set +m
  # La suite reprend le verrou à son démarrage, une fois détachée : « lancer » ne rend la main qu'ensuite, sinon un signal envoyé au groupe du lanceur pourrait encore l'atteindre.
  # Un verrou absent prouve la même chose : seule la suite le rend, et elle a déjà fini (suite plus courte que le délai de détection).
  attente=0
  while [ "$attente" -lt 100 ]; do
    [ -e "$verrou" ] || break
    verrou_analyser "$(cat "$verrou" 2>/dev/null)" && [ "$v_pid" != "$$" ] && break
    sleep 0.05; attente=$((attente + 1))
  done
  if [ "$attente" -ge 100 ]; then # la suite n'a rien repris : le verrou est rendu s'il est encore à ce lanceur
    if verrou_analyser "$(cat "$verrou" 2>/dev/null)" && [ "$v_pid" = "$$" ]; then rm -f "$verrou"; fi
    refus "la suite n'a pas démarré"
  fi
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
  local type cible dossier court journal derniere re_echec='^SUITE FIN : ECHEC \(code [0-9]{1,3}\)$'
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
  journal_sur "$dossier" "$journal" || refus "emplacement du journal non sûr"
  if verrou_analyser "$(cat "$verrou" 2>/dev/null)" && verrou_vivant "$v_pid" && [ "$v_type" = "$type" ] && [ "$v_cible" = "$cible" ] && [ "$v_sha" = "$court" ]; then
    printf 'SUITE EN COURS : %s %s sur %s, lancée le %s ; journal : %s\n' "$type" "$cible" "$court" "$v_date" "$journal"; exit 3
  fi
  [ -e "$journal" ] || { printf 'SUITE : aucune pour %s %s sur %s\n' "$type" "$cible" "$court"; exit 4; }
  derniere="$(tail -n 1 "$journal" | head -c 200)"
  if [ "$derniere" = "SUITE FIN : OK" ]; then
    printf 'SUITE TERMINÉE : %s %s sur %s : OK ; journal : %s\n' "$type" "$cible" "$court" "$journal"; exit 0
  elif [[ "$derniere" =~ $re_echec ]]; then # la ligne est conforme à la liste blanche : seul le nombre est recopié
    printf 'SUITE TERMINÉE : %s %s sur %s : ECHEC (code %s) ; journal : %s\n' "$type" "$cible" "$court" "${derniere//[!0-9]/}" "$journal"; exit 1
  fi
  printf 'SUITE TERMINÉE : %s %s sur %s : ECHEC (interrompue) ; journal : %s\n' "$type" "$cible" "$court" "$journal"; exit 1
}

# Étapes de la suite : chacune écrit dans le journal (sortie standard de ce processus), puis dit si elle est OK. $code_fin : code de la dernière étape.
code_fin=0
derniere_ligne_depuis() { tail -c +"$(($1 + 1))" "$v_journal" | awk 'NF { l = $0 } END { print l }'; } # dernière ligne non vide écrite dans le journal depuis l'octet <n>
etape() { # etape <fin-issue|verify|aucune> <commande...> : lance la commande, attend sa fin, rend 0 si la suite est OK ; sinon $code_fin porte le code à écrire
  local mode="$1" debut derniere code
  shift
  debut="$(wc -c < "$v_journal" | tr -d ' ')"
  # La suite reçoit les signaux par défaut (un signal pris par un trap, non ignoré, repasse à son comportement par défaut à l'exec) et la langue du lanceur ; contrôle des tâches : un lancement asynchrone sans lui ignore INT et QUIT.
  set -m
  if [ "$langue_definie" = 1 ]; then LC_ALL="$langue_valeur" "$@" </dev/null & else env -u LC_ALL "$@" </dev/null & fi
  enfant=$!
  set +m
  wait "$enfant"; code=$?
  while [ "$code" -gt 128 ] && kill -0 "$enfant" 2>/dev/null; do wait "$enfant"; code=$?; done # un HUP reçu par l'instance interrompt wait : la suite tourne encore, on l'attend
  enfant=""
  code_fin="$code"
  [ "$code" -eq 0 ] || return 1
  derniere="$(derniere_ligne_depuis "$debut")"
  case "$mode" in
    fin-issue)
      case "$derniere" in "FIN-ISSUE OK $v_cible "*) return 0 ;; esac
      echo "SUITE : fin-issue.sh a rendu 0 sans « FIN-ISSUE OK $v_cible » en dernière ligne"; return 1 ;;
    verify)
      case "$derniere" in "VERIFY OK"*) return 0 ;; esac
      echo "SUITE : verify-clean.sh a rendu 0 sans « VERIFY OK » en dernière ligne"; return 1 ;;
  esac
  return 0
}

# Commande de la suite complète avec l'historique : factory/scripts/tests/run.sh dans le dépôt de la factory, sinon la commande de build de verify-clean.sh (même ordre de recherche).
commande_historique() { # écrit la commande sur la sortie standard ; code 1 s'il n'y en a pas
  if [ -f .factory-depot ] && [ ! -L .factory-depot ] && [ -f factory/scripts/tests/run.sh ] && [ ! -L factory/scripts/tests/run.sh ]; then printf '%s' 'factory/scripts/tests/run.sh'; return 0; fi
  if [ -n "${COMMANDE_VERIFY:-}" ]; then printf '%s' "$COMMANDE_VERIFY"; return 0; fi
  if [ -f .factory-verify ] && [ ! -L .factory-verify ]; then head -n 1 .factory-verify; return 0; fi
  if [ -x mvnw ] && [ ! -L mvnw ]; then printf '%s' './mvnw -B clean verify'; return 0; fi
  if [ -x gradlew ] && [ ! -L gradlew ]; then printf '%s' './gradlew --no-daemon clean build'; return 0; fi
  return 1
}
etape_historique() {
  local commande
  commande="$(commande_historique)" || { echo "Aucune commande de suite complète : créez .factory-verify (une ligne) ou définissez COMMANDE_VERIFY."; code_fin=64; return 1; }
  etape aucune bash -c "$commande"
}

commande_executer() {
  local type="${1:-}" cible="${2:-}" dossier ok=1
  [ "${LANCER_SUITE_EXECUTEUR:-}" = 1 ] && [ $# -eq 2 ] && cible_valide "$type" "$cible" || usage
  dossier="$(dossier_de_cible "$type" "$cible")" || exit 1
  cd "$dossier" || exit 1
  unset LANCER_SUITE_EXECUTEUR # réservée à cette instance : ni la suite ni ses fils ne la reçoivent
  enfant=""
  trap '[ -z "$enfant" ] || kill "$enfant" 2>/dev/null; exit 143' TERM INT
  trap : HUP # l'instance ne meurt pas sur HUP ; un trap (et non « trap '' ») : la suite démarre avec HUP par défaut, un signal ignoré le resterait à l'exec
  trap 'verrou_liberer' EXIT
  verrou_adopter
  case "$type" in
    fin-issue) etape fin-issue "$dossier/scripts/fin-issue.sh" "$cible" && ok=0 ;;
    avant-fusion) etape fin-issue "$dossier/scripts/fin-issue.sh" "$cible" && etape_historique && ok=0 ;;
    docs) etape_historique && ok=0 ;;
    develop) etape verify "$dossier/scripts/verify-clean.sh" && ok=0 ;;
  esac
  # Dernière ligne : écrite ici, après la fin du processus de la suite, sur une ligne à elle (la suite a pu finir sans saut de ligne).
  [ ! -s "$v_journal" ] || [ "$(tail -c 1 "$v_journal"; printf x)" = "$(printf '\nx')" ] || echo
  if [ "$ok" -eq 0 ]; then echo "SUITE FIN : OK"; else echo "SUITE FIN : ECHEC (code $code_fin)"; fi
}

[ $# -ge 1 ] || usage
commande="$1"; shift
case "$commande" in
  lancer) commande_lancer "$@" ;;
  etat) commande_etat "$@" ;;
  executer) commande_executer "$@" ;;
  *) usage ;;
esac
