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
# Suite en conteneur (PRD 035, RG-17 à RG-19 ; configuration lue dans le dossier de la cible) : « lancer » refuse (64) une clé CONTAINER_SUITE* invalide avant toute suite.
#   Avec CONTAINER_SUITE=yes, « fin-issue » passe par fin-issue.sh (qui lance son build en conteneur), la suite avec l'historique par « suite-conteneur.sh historique » et
#   develop par « suite-conteneur.sh verifier ». Si le conteneur peut démarrer (projet de la factory, moteur qui répond, image présente) :
#   - créneau : CONTAINER_SUITE_MAX suites en conteneur au plus par dépôt (2 par défaut, relu à chaque lancer ; PRD 041), dans le dossier Git commun (factory-suite.creneaux/1 à 3, dossier 700, fichiers 600, mêmes champs que le verrou,
#     lus comme des données) ; la suivante : « SUITE REFUSÉE : <maximum> suites en conteneur déjà en cours ». Une même cible n'est lancée qu'une fois, créneau ou verrou. Un créneau
#     dont le processus n'existe plus, ou illisible, est repris (« Créneau périmé repris : … ») ; un lien à la place : « SUITE REFUSÉE : emplacement du créneau non sûr ».
#   - copie : avant de rendre la main, un dépôt neuf du commit annoncé (et .factory.local.conf, refusée si c'est un lien) dans un dossier temporaire 700
#     « factory-suite-<12 hex> » ; toute la suite y tourne : commit, changement de branche, nettoyage ou suppression du dossier de la cible ne l'atteignent plus (le journal,
#     lui, reste dans ce dossier et disparaît avec lui). La copie est supprimée à la fin de la suite.
#   - conteneur (D-168) : suite-conteneur.sh note le sien à côté du créneau (<n>.conteneur). Tant qu'il vit, le créneau reste pris, même lanceur tué par KILL. Moteur qui ne répond pas : pris jusqu'à l'échéance du conteneur (durée maximale et une minute), jamais au-delà.
#   - branche dont les scripts ne suivent pas ce protocole (SUITE_PROTOCOLE de son lib-suite.sh), ou à qui reviendrait un créneau au-delà du deuxième qu'ils ne
#     connaissent pas (SUITE_CRENEAUX_REGLABLES) : lancée comme avec « no », sous le verrou, avec l'avis dans le journal.
#   - un « run » refusé replie la suite sur la machine : elle prend alors le verrou des suites sur la machine, ou est refusée.
#   Sinon (« no », repli, ou dans le conteneur) : verrou unique et dossier de la cible, comme avant.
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
# shellcheck source=lib-suite.sh
. "$(dirname "$chemin_script")/lib-suite.sh"

usage() {
  echo "Usage : scripts/lancer-suite.sh lancer fin-issue|avant-fusion <issue> | lancer docs <branche docs/…> | lancer develop | etat [<type> <cible>]" >&2
  exit 64
}
refus() { printf 'SUITE REFUSÉE : %s\n' "$1"; exit 1; }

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
commun="$(cd "$(git rev-parse --git-common-dir)" && pwd -P)"
verrou="$commun/factory-suite.lock"
creneaux="$commun/factory-suite.creneaux"
# Un fichier par créneau possible, jusqu'à la limite haute de CONTAINER_SUITE_MAX : tous sont lus quel que soit le maximum réglé, qui peut avoir baissé depuis leur prise.
fichiers_creneaux=()
for ((n = 1; n <= CONTAINER_SUITE_MAX_LIMITE; n++)); do fichiers_creneaux+=("$creneaux/$n"); done

# Le verrou et les créneaux sont des données : lecture bornée, puis liste blanche (verrou_analyser).
suite_lire() { verrou_analyser "$(head -c 4096 "$1" 2>/dev/null | tr -d '\000')"; }
suite_vivante() { suite_lire "$1" && verrou_vivant "$v_pid"; } # suite_vivante <verrou ou créneau> : une suite en cours le tient

creneaux_surs() { # ni le dossier ni un créneau (ni le fichier de la prise) n'est un lien symbolique ou un objet d'un autre type
  local x
  [ ! -L "$creneaux" ] && { [ ! -e "$creneaux" ] || [ -d "$creneaux" ]; } || return 1
  for x in "$creneaux/prise" "${fichiers_creneaux[@]}" "${fichiers_creneaux[@]/%/.conteneur}"; do [ ! -L "$x" ] && { [ ! -e "$x" ] || [ -f "$x" ]; } || return 1; done
}

creneau_pris() { suite_vivante "$1" || creneau_conteneur_vit "$1"; } # creneau_pris <créneau> : par sa suite, ou par son conteneur encore là ; v_* viennent du créneau

creneau_de_la_cible() { # creneau_de_la_cible <type> <cible> : un créneau pris porte cette cible (v_* la décrivent)
  local n
  for n in "${fichiers_creneaux[@]}"; do creneau_pris "$n" && [ "$v_type" = "$1" ] && [ "$v_cible" = "$2" ] && return 0; done
  return 1
}

# creneau_prendre <type> <cible> <texte> <maximum> <dossier> <commit> : met dans $tenu le créneau pris, ou refuse ; code 1, sans rien prendre, si le créneau libre est
# au-delà du deuxième et que les scripts du commit ne le connaissent pas. « prise » sérialise les lanceurs le temps d'examiner et d'écrire les créneaux :
# sans elle, deux lancer de la même cible pourraient prendre chacun un créneau.
creneau_prendre() {
  local n essai=0 masque pris=0
  masque="$(umask)"; umask 077
  { [ -d "$creneaux" ] || mkdir "$creneaux" 2>/dev/null || [ -d "$creneaux" ]; } && creneaux_surs && chmod 700 "$creneaux" || refus "emplacement du créneau non sûr"
  until verrou_prendre "$creneaux/prise" "$3" >/dev/null; do
    essai=$((essai + 1)); [ "$essai" -lt 100 ] || refus "le créneau n'a pas pu être pris"
    sleep 0.05
  done
  tenu=""
  for ((n = 1; n <= CONTAINER_SUITE_MAX_LIMITE; n++)); do
    if { [ -e "$creneaux/$n" ] || [ -e "$creneaux/$n.conteneur" ]; } && ! creneau_pris "$creneaux/$n"; then
      if suite_lire "$creneaux/$n"; then echo "Créneau périmé repris : $v_type $v_cible sur $v_sha (processus terminé)"; else echo "Créneau périmé repris : créneau illisible"; fi
      rm -f "$creneaux/$n" "$creneaux/$n.conteneur"
    fi
    if [ -e "$creneaux/$n" ] || [ -e "$creneaux/$n.conteneur" ]; then pris=$((pris + 1)); elif [ -z "$tenu" ]; then tenu="$creneaux/$n"; fi
  done
  if creneau_de_la_cible "$1" "$2" || { suite_vivante "$verrou" && [ "$v_type" = "$1" ] && [ "$v_cible" = "$2" ]; }; then
    rm -f "$creneaux/prise"; refus "$(verrou_en_cours)"
  fi
  # Le maximum borne le nombre de créneaux pris, pas leur numéro : après une baisse, une suite peut tenir un numéro supérieur (PRD 041, RG-07).
  { [ "$pris" -lt "$4" ] && [ -n "$tenu" ]; } || { rm -f "$creneaux/prise"; refus "$4 suites en conteneur déjà en cours"; }
  if [ "${tenu##*/}" -gt 2 ] && ! suite_commit_porte "$5" "$6" SUITE_CRENEAUX_REGLABLES; then rm -f "$creneaux/prise"; umask "$masque"; return 1; fi
  printf '%s\n' "$3" > "$tenu"
  rm -f "$creneaux/prise"
  umask "$masque"
}

# copie_preparer <dossier de la cible> <commit> <commit court> <durée maximale en minutes> : met dans $copie un dossier temporaire à soi, dont « depot » est un dépôt neuf du
# commit, avec la configuration locale (ignorée par Git, elle n'entre pas dans le conteneur). Le nom et l'échéance (deux étapes au plus) sont ceux que le nettoyage
# des orphelins de suite-conteneur.sh reconnaît : la copie d'une suite tuée par KILL est supprimée plus tard.
# La base de l'issue, résolue dans le dossier de la cible, devient le « develop » de la copie : fin-issue.sh y contrôle le bit exécutable sur la même plage. Sans base
# résolue, aucune référence n'est créée et fin-issue.sh refuse.
copie_preparer() {
  local base nom
  base="$(suite_dossier_temporaire)" && nom="$(suite_nom_nouveau)" && mkdir -m 700 "$base/$nom" 2>/dev/null || return 1
  copie="$base/$nom"
  echo $(($(date +%s) + 2 * ($4 * 60 + 60))) > "$copie/fin" || return 1
  suite_copier_commit "$1" "$copie/depot" "$2" 2>/dev/null || return 1
  git -C "$copie/depot" config core.abbrev "${#3}" || return 1 # le même commit court que dans le dossier de la cible
  local base_issue
  if base_issue="$(cd "$1" && . "$(dirname "$chemin_script")/lib-issues.sh" && ref="$(base_par_defaut)" && git merge-base "$2" "$ref" 2>/dev/null)"; then
    git -C "$copie/depot" update-ref refs/heads/develop "$base_issue" || return 1
  fi
  [ -f "$1/.factory.local.conf" ] || return 0
  (umask 077; cp "$1/.factory.local.conf" "$copie/depot/.factory.local.conf") && mkdir -p "$copie/depot/.git/info" && echo /.factory.local.conf >> "$copie/depot/.git/info/exclude"
}

# lancement_abandonner : tant que la suite n'a pas repris le verrou ou le créneau de ce lanceur, il le rend et supprime sa copie.
lancement_abandonner() {
  suite_lire "$tenu" && [ "$v_pid" = "$$" ] || return 0
  [ -z "$copie" ] || rm -rf "$copie"
  rm -f "$tenu"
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
  local type="${1:-}" cible="${2:-}" dossier sha court journal attente conteneur maximum texte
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
  sha="$(git -C "$dossier" rev-parse HEAD)"; court="$(git -C "$dossier" rev-parse --short "$sha")"
  journal="$dossier/.factory/suites/$(journal_nom "$type" "$cible" "$court")"
  journal_sur "$dossier" "$journal" || refus "emplacement du journal non sûr" # avant l'état du dossier : un lien à la place de .factory y paraît comme un fichier non suivi
  [ -z "$(git -C "$dossier" status --porcelain --untracked-files=normal 2>/dev/null)" ] || refus "dossier de travail non propre ($cible)"
  unset LANCER_SUITE_COPIE LANCER_SUITE_CRENEAU LANCER_SUITE_PID LANCER_SUITE_ANCIENNE # posées ci-dessous seulement : une valeur héritée n'est jamais suivie
  creneaux_surs || refus "emplacement du créneau non sûr"
  # La durée maximale et le nombre de créneaux (CONTAINER_SUITE_MAX, relu à chaque lancer : PRD 041, RG-07) ne sont écrits que si le conteneur peut démarrer : la suite prend alors un créneau.
  # Branche sans les scripts de cette version (RG-18) : son build tournerait sur la machine tout en tenant un créneau ; elle est lancée comme avec « no », sous le verrou.
  conteneur=""
  if (cd "$dossier" && config_conteneur_lire && [ "$CONFIG_SUITE" = yes ] && config_depot_factory) && ! suite_commit_porte "$dossier" "$sha" SUITE_PROTOCOLE; then
    export LANCER_SUITE_ANCIENNE=1
  else
    conteneur="$(cd "$dossier" && config_conteneur_lire && [ "$CONFIG_SUITE" = yes ] && config_conteneur_utilisable && printf '%s %s' "$CONFIG_DUREE" "$CONFIG_MAX")"
  fi
  texte="$(verrou_texte "$$" "$type" "$cible" "$court" "$(date_iso)" "$journal")"
  copie=""
  if [ -n "$conteneur" ]; then
    [ ! -L "$dossier/.factory.local.conf" ] || refus "configuration locale non sûre (.factory.local.conf est un lien symbolique)"
    maximum="${conteneur#* }" conteneur="${conteneur% *}"
    # Créneau que la branche ne connaît pas : elle est lancée comme une branche sans les scripts de cette version, sous le verrou.
    creneau_prendre "$type" "$cible" "$texte" "$maximum" "$dossier" "$sha" || { conteneur=""; export LANCER_SUITE_ANCIENNE=1; }
  fi
  if [ -n "$conteneur" ]; then
    trap lancement_abandonner EXIT
    trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
    copie_preparer "$dossier" "$sha" "$court" "$conteneur" || { lancement_abandonner; refus "copie temporaire impossible"; }
  else
    ! creneau_de_la_cible "$type" "$cible" || refus "$(verrou_en_cours)"
    tenu="$verrou"
    verrou_prendre "$tenu" "$texte" || refus "$verrou_refus"
  fi
  journal_creer "$dossier" "$journal" || { lancement_abandonner; refus "emplacement du journal non sûr"; }
  [ -z "$copie" ] || export LANCER_SUITE_COPIE="$copie" LANCER_SUITE_CRENEAU="$tenu"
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
  # La suite reprend le verrou (ou le créneau) à son démarrage, une fois détachée : « lancer » ne rend la main qu'ensuite, sinon un signal envoyé au groupe du lanceur pourrait encore l'atteindre.
  # Un verrou absent prouve la même chose : seule la suite le rend, et elle a déjà fini (suite plus courte que le délai de détection).
  attente=0
  while [ "$attente" -lt 100 ]; do
    [ -e "$tenu" ] || break
    suite_lire "$tenu" && [ "$v_pid" != "$$" ] && break
    sleep 0.05; attente=$((attente + 1))
  done
  if [ "$attente" -ge 100 ]; then # la suite n'a rien repris : le verrou est rendu s'il est encore à ce lanceur
    lancement_abandonner
    refus "la suite n'a pas démarré"
  fi
  trap - EXIT HUP INT TERM # la copie et le créneau sont désormais à la suite
  printf 'SUITE LANCÉE : %s %s sur %s ; journal : %s\n' "$type" "$cible" "$court" "$journal"
}

verrou_adopter() { # le processus de la suite inscrit son identifiant dans ce qu'il tient, verrou ou créneau (remplacement atomique)
  suite_lire "$tenu" || exit 1
  (umask 077; verrou_texte "$$" "$v_type" "$v_cible" "$v_sha" "$v_date" "$v_journal" > "$tenu.$$") && mv -f "$tenu.$$" "$tenu"
}
verrou_liberer() { # verrou_liberer <verrou ou créneau> : rendu s'il est encore à ce processus
  suite_lire "$1" && [ "$v_pid" = "$$" ] && rm -f "$1"
  return 0
}

journal_nom() { printf '%s-%s-%s.log' "$(printf '%s' "$2" | tr '/' '-')" "$3" "$1"; } # journal_nom <type> <cible> <commit court>

commande_etat() {
  local type cible dossier court journal derniere re_echec='^SUITE FIN : ECHEC \(code [0-9]{1,3}\)$'
  local tenus=("$verrou") f ligne dites=""
  ! creneaux_surs || tenus+=("${fichiers_creneaux[@]}")
  if [ $# -eq 0 ]; then
    for f in "${tenus[@]}"; do
      suite_vivante "$f" || continue
      ligne="SUITE EN COURS : $v_type $v_cible sur $v_sha, lancée le $v_date ; journal : $v_journal"
      case "$dites" in *"|$ligne|"*) continue ;; esac # une suite repliée tient son créneau et le verrou
      dites="$dites|$ligne|"; printf '%s\n' "$ligne"
    done
    [ -z "$dites" ] || exit 3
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
  for f in "${tenus[@]}"; do
    if suite_vivante "$f" && [ "$v_type" = "$type" ] && [ "$v_cible" = "$cible" ] && [ "$v_sha" = "$court" ]; then
      printf 'SUITE EN COURS : %s %s sur %s, lancée le %s ; journal : %s\n' "$type" "$cible" "$court" "$v_date" "$journal"; exit 3
    fi
  done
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
# Le journal est relu par le descripteur 4, ouvert avant la suite : il reste lisible si le dossier de la cible est supprimé pendant une suite en conteneur.
code_fin=0
etape() { # etape <fin-issue|verify|aucune> <commande...> : lance la commande, attend sa fin, rend 0 si la suite est OK ; sinon $code_fin porte le code à écrire
  local mode="$1" derniere code
  shift
  cat <&4 >/dev/null # ce qui précède cette étape
  # La suite reçoit les signaux par défaut (un signal pris par un trap, non ignoré, repasse à son comportement par défaut à l'exec) et la langue du lanceur ; contrôle des tâches : un lancement asynchrone sans lui ignore INT et QUIT.
  set -m
  if [ "$langue_definie" = 1 ]; then LC_ALL="$langue_valeur" "$@" </dev/null 4<&- 5<&- & else env -u LC_ALL "$@" </dev/null 4<&- 5<&- & fi
  enfant=$!
  set +m
  wait "$enfant"; code=$?
  while [ "$code" -gt 128 ] && kill -0 "$enfant" 2>/dev/null; do wait "$enfant"; code=$?; done # un HUP reçu par l'instance interrompt wait : la suite tourne encore, on l'attend
  enfant=""
  code_fin="$code"
  [ "$code" -eq 0 ] || return 1
  derniere="$(awk 'NF { l = $0 } END { print l }' <&4)" # dernière ligne non vide écrite par cette étape
  case "$mode" in
    fin-issue)
      case "$derniere" in "FIN-ISSUE OK $cible_suite "*) return 0 ;; esac
      echo "SUITE : fin-issue.sh a rendu 0 sans « FIN-ISSUE OK $cible_suite » en dernière ligne"; return 1 ;;
    verify)
      case "$derniere" in "VERIFY OK"*) return 0 ;; esac
      echo "SUITE : verify-clean.sh a rendu 0 sans « VERIFY OK » en dernière ligne"; return 1 ;;
  esac
  return 0
}

etape_historique() {
  local commande
  if [ "$CONFIG_SUITE" = yes ]; then etape aucune scripts/suite-conteneur.sh historique; return; fi
  commande="$(config_commande_historique)" || { echo "Aucune commande de suite complète : créez .factory-verify (une ligne) ou définissez COMMANDE_VERIFY."; code_fin=64; return 1; }
  etape aucune bash -c "$commande"
}

# interrompre_suite : sur TERM ou INT. En conteneur, tout le groupe de la suite est arrêté et attendu (30 s au plus) : suite-conteneur.sh supprime alors son conteneur
# avant que le créneau soit rendu. Sur la machine, comme avant.
interrompre_suite() {
  local i=0
  if [ -n "$enfant" ]; then
    if [ -z "$copie" ]; then kill "$enfant" 2>/dev/null
    else
      kill -TERM -- "-$enfant" 2>/dev/null; wait "$enfant" 2>/dev/null
      while kill -0 -- "-$enfant" 2>/dev/null && [ "$i" -lt 600 ]; do sleep 0.05; i=$((i + 1)); done
    fi
  fi
  exit 143
}

terminer_suite() { # fin de la suite, quel que soit son résultat : copie supprimée, créneau et verrou rendus
  if [ -n "$copie" ]; then cd / && rm -rf "$copie"; verrou_liberer "$verrou"; fi
  [ -e "$tenu.conteneur" ] || verrou_liberer "$tenu" # conteneur peut-être encore là : le créneau reste, le lancer suivant le vérifie
}

commande_executer() {
  local type="${1:-}" cible="${2:-}" dossier ok=1
  [ "${LANCER_SUITE_EXECUTEUR:-}" = 1 ] && [ $# -eq 2 ] && cible_valide "$type" "$cible" || usage
  cible_suite="$cible" copie="${LANCER_SUITE_COPIE:-}"
  if [ "${LANCER_SUITE_ANCIENNE:-}" = 1 ]; then # écrit dans le journal ; « no » pour toute la suite
    local raison="branche sans les scripts de la suite en conteneur de cette version"
    printf 'AVIS CONTAINER_SUITE : %s ; la suite tourne sur la machine (une seule suite à la fois).\nSUITE SUR LA MACHINE : %s\n' "$raison" "$raison"
    export FACTORY_CONTAINER_SUITE=no
    unset LANCER_SUITE_ANCIENNE
  fi
  unset LANCER_SUITE_EXECUTEUR LANCER_SUITE_COPIE # réservées à cette instance : ni la suite ni ses fils ne les reçoivent
  if [ -n "$copie" ]; then # suite en conteneur : la copie faite par « lancer » et le créneau ; LANCER_SUITE_CRENEAU reste transmise à suite-conteneur.sh, pour son repli
    [[ "${copie##*/}" =~ $FORME_NOM ]] && [ ! -L "$copie" ] && [ -O "$copie" ] && [ -d "$copie/depot" ] || exit 1
    tenu="${LANCER_SUITE_CRENEAU:-}"
    case "$tenu" in "$creneaux"/[1-$CONTAINER_SUITE_MAX_LIMITE]) ;; *) exit 1 ;; esac
    dossier="$copie/depot"
    export LANCER_SUITE_PID=$$ # suite-conteneur.sh ne démarre un conteneur que si ce processus tient encore le créneau
  else
    unset LANCER_SUITE_CRENEAU
    tenu="$verrou"
    dossier="$(dossier_de_cible "$type" "$cible")" || exit 1
  fi
  cd "$dossier" || exit 1
  enfant=""
  trap interrompre_suite TERM INT
  trap : HUP # l'instance ne meurt pas sur HUP ; un trap (et non « trap '' ») : la suite démarre avec HUP par défaut, un signal ignoré le resterait à l'exec
  trap terminer_suite EXIT
  verrou_adopter
  exec 4< "$v_journal" 5< "$v_journal"
  config_conteneur_lire || exit 64
  local build=("$dossier/scripts/verify-clean.sh")
  [ "$CONFIG_SUITE" = no ] || build=("$dossier/scripts/suite-conteneur.sh" verifier)
  case "$type" in
    fin-issue) etape fin-issue "$dossier/scripts/fin-issue.sh" "$cible" && ok=0 ;;
    avant-fusion) etape fin-issue "$dossier/scripts/fin-issue.sh" "$cible" && etape_historique && ok=0 ;;
    docs) etape_historique && ok=0 ;;
    develop) etape verify "${build[@]}" && ok=0 ;;
  esac
  # Dernière ligne : écrite ici, après la fin du processus de la suite, sur une ligne à elle (la suite a pu finir sans saut de ligne).
  case "$(tail -c 1 <&5; printf x)" in x|$'\nx') ;; *) echo ;; esac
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
