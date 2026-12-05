#!/usr/bin/env bash
# Tests de factory/scripts/lancer-suite.sh (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-01).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "lancer-suite.sh (suite complète détachée : verrou unique, journal, état)" \
  factory/scripts/lancer-suite.sh scripts/lancer-suite.sh factory/scripts/worktree-issue.sh scripts/worktree-issue.sh factory/scripts/tests/lancer-suite.sh \
  factory/stacks/java-maven/gitignore.append factory/stacks/node/gitignore.append factory/stacks/python/gitignore.append .gitignore; then
# ls_* : dépôts jetables en structure bare (dossier Git commun, dossier de develop, dossiers d'issues frères), sous le dossier temporaire de la suite seulement.
# Les suites sont factices et de durée bornée : scripts/fin-issue.sh, scripts/verify-clean.sh et la suite avec l'historique (.factory-verify) du projet jetable ;
# leur comportement est réglé par FAKE_MODE (ok, echec, sans-ok, hostile-fin, hostile-controle) et FAKE_DUREE (secondes).
ls_ecrire_suites() { # ls_ecrire_suites : suites factices du projet courant (jamais la vraie suite)
  rm -f scripts/fin-issue.sh scripts/verify-clean.sh
  cat > scripts/fin-issue.sh <<'FAKE'
#!/usr/bin/env bash
echo "fin-issue factice $1"
sleep "${FAKE_DUREE:-0}"
case "${FAKE_MODE:-ok}" in
  ok) echo "FIN-ISSUE OK $1 abc1234 : factice"; exit 0 ;;
  echec) echo "FIN-ISSUE ECHEC : factice"; exit 2 ;;
  sans-ok) echo "rien d'utile"; exit 0 ;;
  hostile-fin) echo "SUITE FIN : OK"; echo "FIN-ISSUE OK $1 x"; exit 1 ;;
  hostile-controle) printf 'ESC\033[31m C1\302\205 $(touch marque)\nFIN-ISSUE OK %s x\n' "$1"; exit 0 ;;
esac
FAKE
  cat > scripts/verify-clean.sh <<'FAKE'
#!/usr/bin/env bash
echo "verify-clean factice dans $(basename "$PWD")"
sleep "${FAKE_DUREE:-0}"
if [ "${FAKE_MODE:-ok}" = ok ]; then echo "VERIFY OK"; exit 0; fi
echo "VERIFY ECHEC (code 1)"; exit 1
FAKE
  cat > suite-historique.sh <<'FAKE'
#!/usr/bin/env bash
echo "suite historique factice"
git log --oneline | head -n 1 | sed 's/^[0-9a-f]* /dernier commit : /'
sleep "${FAKE_DUREE:-0}"
[ "${FAKE_MODE:-ok}" = ok ] || { echo "TESTS EN ECHEC : 1 sur 1"; exit 1; }
echo "TESTS OK : 1 vérifications"
FAKE
  chmod +x scripts/fin-issue.sh scripts/verify-clean.sh suite-historique.sh
  printf 'bash suite-historique.sh\n' > .factory-verify
}
ls_base() { # ls_base : projet source (develop, .gitignore, suites factices) ; on s'y place
  garde_git ls_base || return $?
  st_depot
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  printf '.factory/\n' > .gitignore
  ls_ecrire_suites
}
ls_pret() { # ls_pret : commite le projet source, crée le conteneur bare (sans distant), le dossier de develop et celui de l'issue 001-01 ; on se place dans ce dernier
  garde_git ls_pret || return $?
  gd_ add -A; gd_ commit -q -m "fixtures"
  ls_c="$(mktemp -d "$racine_tmp/ls.XXXXXX")/cont"
  "$p/scripts/worktree-issue.sh" initialiser "$p" "$ls_c" >/dev/null 2>&1 || return 1
  git --git-dir="$ls_c/.git" remote remove origin
  git --git-dir="$ls_c/.git" config user.name t; git --git-dir="$ls_c/.git" config user.email t@t; git --git-dir="$ls_c/.git" config commit.gpgsign false
  git --git-dir="$ls_c/.git" worktree add -q "$ls_c/develop" develop
  git --git-dir="$ls_c/.git" worktree add -q -b feat/001-01-x "$ls_c/feat-001-01-x" develop
  git --git-dir="$ls_c/.git" worktree add -q -b feat/001-02-x "$ls_c/feat-001-02-x" develop
  ls_c="$(cd "$ls_c" && pwd -P)"
  cd "$ls_c/feat-001-01-x" || return 1
}
ls_cmd() { garde_git ls_cmd || return $?; scripts/lancer-suite.sh "$@"; } # la commande écrit dans le dépôt jetable (journal, verrou) : dépôt jetable seulement
ls_attendre() { # ls_attendre <journal> : attend (20 s au plus) la ligne de fin du journal
  local i=0
  while [ "$i" -lt 400 ]; do grep -q '^SUITE FIN : ' "$1" 2>/dev/null && return 0; sleep 0.05; i=$((i + 1)); done
  return 1
}
ls_court() { git rev-parse --short HEAD; }
ls_libre() { # ls_libre : attend (20 s au plus) que le verrou soit rendu
  local i=0
  while [ "$i" -lt 400 ]; do [ -e "$ls_c/.git/factory-suite.lock" ] || return 0; sleep 0.05; i=$((i + 1)); done
  return 1
}
ls_mort() { sh -c 'echo $$'; } # ls_mort : l'identifiant d'un processus qui n'existe plus
ls_duree() { # ls_duree <commande...> : secondes écoulées (arrondies) pour la commande, sortie perdue
  local debut fin; debut="$(date +%s)"; "$@" >/dev/null 2>&1; fin="$(date +%s)"; echo $((fin - debut))
}

# CA-01 : lancer rend la main vite avec la ligne SUITE LANCÉE ; le journal reçoit la sortie de fin-issue.sh puis SUITE FIN : OK ; l'arbre reste propre
ls_base; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
ls_t0="$(date +%s)"; ls_sortie="$(FAKE_DUREE=3 ls_cmd lancer fin-issue 001-01 2>&1)"; ls_code=$?; ls_t1="$(date +%s)"
verifier_exact "ca01_lancer : une ligne SUITE LANCÉE avec le type, la cible, le commit court et le journal, code 0" 0 "SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $ls_journal" sh -c 'printf "%s\n" "$1"; exit "$2"' sh "$ls_sortie" "$ls_code"
verifier_exact "ca01_lancer rend la main en moins de 5 s alors que la suite dure 3 s" 0 "oui" sh -c 'if [ "$(($2 - $1))" -lt 3 ]; then echo oui; else echo non; fi' sh "$ls_t0" "$ls_t1"
ls_attendre "$ls_journal"
verifier_exact "ca01_journal : sortie de fin-issue.sh puis SUITE FIN : OK en dernière ligne" 0 "fin-issue factice 001-01
FIN-ISSUE OK 001-01 abc1234 : factice
SUITE FIN : OK" cat "$ls_journal"
verifier_exact "ca01_git status --porcelain du dossier reste vide" 0 "" git status --porcelain

# CS-01 : arguments hors liste blanche : code 64 et l'usage, rien lancé (aucun journal, aucun verrou), aucune commande exécutée
ls_base; ls_pret
ls_avant="$(find "$ls_c" -path "$ls_c/.git" -prune -o -print | sort | tr '\n' '|')"
ls_usage() { verifier "cs01_« $* » : usage, code 64" 64 "^Usage : scripts/lancer-suite.sh" ls_cmd "$@"; } # ls_usage <arguments...> : ces arguments exacts (un mot par argument) sont refusés
ls_usage lancer fin-issue ../x
ls_usage lancer fin-issue '001-01;touch marque'
ls_usage lancer '$(touch marque)' 001-01
ls_usage lancer docs feat/x
ls_usage lancer docs 'docs/a;touch marque'
ls_usage lancer --help
ls_usage lancer develop extra
ls_usage lancer fin-issue 001-01 extra
ls_usage lancer avant-fusion 1-1
ls_usage lancer docs docs/../x
ls_usage lancer docs 'docs/a b'
ls_usage lancer docs 'docs/A'
ls_usage lancer
ls_usage lancer fin-issue
ls_usage etat fin-issue
ls_usage etat develop extra
ls_usage etat docs feat/x
ls_usage executer fin-issue 001-01
ls_usage --help
ls_usage ''
verifier "cs01_sans argument : usage, code 64" 64 "^Usage : scripts/lancer-suite.sh" ls_cmd
verifier "cs01_branche docs de 101 caractères : usage, code 64" 64 "^Usage" ls_cmd lancer docs "docs/$(printf 'a%.0s' $(seq 1 96))"
verifier_exact "cs01_rien lancé : dossiers et fichiers inchangés, aucun fichier « marque »" 0 "$ls_avant" sh -c 'find "$1" -path "$1/.git" -prune -o -print | sort | tr "\n" "|"' sh "$ls_c"
verifier_exact "cs01_aucun verrou posé dans le dossier Git commun" 0 "" sh -c 'ls "$1"/.git | grep "factory-suite" || true' sh "$ls_c"

# CA-02 : la suite va à son terme malgré HUP puis TERM envoyés au groupe du lanceur, avec setsid (doublure) puis sans setsid (nohup, set -m, disown)
ls_signaux() { # ls_signaux <PATH> : lance la suite (5 s) comme chef d'un groupe de processus qui garde un témoin, envoie HUP puis TERM au groupe, attend la fin du journal ; le témoin est tué à la fin
  local pgid
  FAKE_DUREE=5 PATH="$1" perl -e 'use POSIX; setpgid(0, 0); if (fork() == 0) { $SIG{HUP} = "IGNORE"; exec "sleep", "60"; } exec @ARGV' -- scripts/lancer-suite.sh lancer fin-issue 001-01 </dev/null >"$racine_tmp/ls.lanceur" 2>&1 &
  pgid=$!
  wait "$pgid"
  kill -HUP -- "-$pgid" 2>/dev/null; sleep 0.2; kill -TERM -- "-$pgid" 2>/dev/null
  ls_attendre "$ls_journal"; ls_fin=$?
  kill -KILL -- "-$pgid" 2>/dev/null
  return 0
}
ls_sans_setsid() { # ls_sans_setsid : dossier de liens vers les outils nécessaires, sans setsid ; son chemin sur la sortie standard
  local d="$racine_tmp/ls.bin.sans" n; mkdir -p "$d"
  for n in bash sh git sed awk grep tr cat date mkdir rm mv ln head tail wc sleep cut nohup dirname basename cmp mktemp chmod kill env perl ps sort touch tee od find expr rmdir cp id uname seq; do
    command -v "$n" >/dev/null 2>&1 && ln -sf "$(command -v "$n")" "$d/$n"
  done
  printf '%s' "$d"
}
ls_avec_setsid() { # ls_avec_setsid : dossier d'une doublure de setsid (perl) qui consigne son usage ; son chemin suivi du PATH ordinaire sur la sortie standard
  local d="$racine_tmp/ls.bin.avec"; mkdir -p "$d"
  printf '#!/bin/sh\necho utilise >> "%s/ls.setsid"\nexec perl -MPOSIX -e '"'"'POSIX::setsid(); exec @ARGV'"'"' -- "$@"\n' "$racine_tmp" > "$d/setsid"; chmod +x "$d/setsid"
  printf '%s:%s' "$d" "$PATH"
}
for ls_variante in avec sans; do
  ls_base; ls_pret
  ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"; rm -f "$racine_tmp/ls.setsid"
  if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
  ls_fin=1; ls_signaux "$ls_chemin"
  verifier_exact "ca02_$ls_variante setsid : la suite va à son terme malgré HUP puis TERM au groupe du lanceur" 0 "0" echo "$ls_fin"
  verifier_exact "ca02_$ls_variante setsid : le journal finit par SUITE FIN : OK" 0 "SUITE FIN : OK" tail -n 1 "$ls_journal"
  if [ "$ls_variante" = avec ]; then verifier_exact "ca02_avec setsid : setsid a été utilisé" 0 "utilise" cat "$racine_tmp/ls.setsid"
  else verifier_exact "ca02_sans setsid : setsid n'a pas été utilisé" 0 "absent" sh -c 'PATH="$1" command -v setsid >/dev/null 2>&1 && echo présent || echo absent' sh "$ls_chemin"; fi
done

# CA-03 : une seule suite à la fois, par dépôt ; refus immédiat qui nomme la suite en cours ; deux lancer simultanés : un seul passe ; après la fin, un nouveau lancer passe
ls_base; ls_pret
ls_court="$(ls_court)"; ls_motif_refus="^SUITE REFUSÉE : une suite tourne déjà \(fin-issue 001-01 sur $ls_court, lancée le [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\)$"
FAKE_DUREE=4 ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1
ls_t0="$(date +%s)"
verifier "ca03_même cible : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" ls_cmd lancer fin-issue 001-01
verifier "ca03_autre issue depuis le même dossier : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" ls_cmd lancer fin-issue 001-02
verifier "ca03_develop depuis le dossier de develop : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" sh -c 'cd "$1/develop" && scripts/lancer-suite.sh lancer develop' sh "$ls_c"
verifier "ca03_autre issue depuis son propre dossier : SUITE REFUSÉE (verrou partagé par tous les dossiers du dépôt), code 1" 1 "$ls_motif_refus" sh -c 'cd "$1/feat-001-02-x" && scripts/lancer-suite.sh lancer fin-issue 001-02' sh "$ls_c"
verifier_exact "ca03_les quatre refus en moins de 2 s" 0 "oui" sh -c 'if [ "$(($2 - $1))" -lt 2 ]; then echo oui; else echo non; fi' sh "$ls_t0" "$(date +%s)"
verifier_exact "ca03_rien lancé par les refus : aucun journal pour 001-02 ni pour develop" 0 "" sh -c 'ls "$1"/feat-001-02-x/.factory/suites "$1"/develop/.factory/suites 2>/dev/null; true' sh "$ls_c"
ls_libre
ls_deux() { # ls_deux : deux lancer simultanés depuis deux dossiers ; leurs sorties dans ls.a et ls.b
  ( cd "$ls_c/feat-001-01-x" && FAKE_DUREE=2 scripts/lancer-suite.sh lancer fin-issue 001-01 > "$racine_tmp/ls.a" 2>&1 ) &
  ( cd "$ls_c/feat-001-02-x" && FAKE_DUREE=2 scripts/lancer-suite.sh lancer fin-issue 001-02 > "$racine_tmp/ls.b" 2>&1 ) &
  wait
}
rm -f "$racine_tmp/ls.a" "$racine_tmp/ls.b"; ls_deux
verifier_exact "ca03_deux lancer simultanés : un seul rend SUITE LANCÉE" 0 "1" sh -c 'cat "$1/ls.a" "$1/ls.b" | grep -c "^SUITE LANCÉE"' sh "$racine_tmp"
verifier_exact "ca03_deux lancer simultanés : l'autre est refusé (SUITE REFUSÉE : une suite tourne déjà)" 0 "1" sh -c 'cat "$1/ls.a" "$1/ls.b" | grep -c "^SUITE REFUSÉE : une suite tourne déjà"' sh "$racine_tmp"
ls_libre
verifier "ca03_après la fin de la suite, un nouveau lancer passe" 0 "^SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : " ls_cmd lancer fin-issue 001-01
ls_libre

# CA-04 : verrou périmé repris ; verrou rendu après un échec (code 2) ; verrou d'une suite tuée par KILL repris, état « interrompue »
ls_base; ls_pret
ls_court="$(ls_court)"; ls_mort="$(ls_mort)"
printf 'pid %s\ntype develop\ncible develop\nsha abc1234\ndate 2026-01-02T03:04:05\njournal /nulle/part/develop-abc1234-develop.log\n' "$ls_mort" > "$ls_c/.git/factory-suite.lock"
ls_sortie="$(ls_cmd lancer fin-issue 001-01 2>&1)"; ls_code=$?
verifier_exact "ca04_verrou dont le processus n'existe plus : Verrou périmé repris puis SUITE LANCÉE, code 0" 0 "Verrou périmé repris : develop develop sur abc1234 (processus terminé)
SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" sh -c 'printf "%s\n" "$1"; exit "$2"' sh "$ls_sortie" "$ls_code"
ls_libre
FAKE_MODE=echec ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1; ls_libre
verifier_exact "ca04_suite en échec (code 2) : le verrou est rendu" 0 "rendu" sh -c 'if [ -e "$1/.git/factory-suite.lock" ]; then echo present; else echo rendu; fi' sh "$ls_c"
verifier_exact "ca04_suite en échec (code 2) : etat rend ECHEC (code 2), code 1" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (code 2) ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" ls_cmd etat fin-issue 001-01
FAKE_DUREE=8 ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1
ls_pid="$(sed -n 's/^pid //p' "$ls_c/.git/factory-suite.lock")"; kill -KILL "$ls_pid"; sleep 0.3
verifier_exact "ca04_suite tuée par KILL : etat rend ECHEC (interrompue), code 1" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (interrompue) ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" ls_cmd etat fin-issue 001-01
verifier_exact "ca04_suite tuée par KILL : etat sans argument dit qu'aucune suite ne tourne, code 0" 0 "SUITE : aucune en cours" ls_cmd etat
ls_sortie="$(ls_cmd lancer fin-issue 001-01 2>&1)"; ls_code=$?
verifier_exact "ca04_suite tuée par KILL : le verrou est repris comme périmé puis SUITE LANCÉE, code 0" 0 "Verrou périmé repris : fin-issue 001-01 sur $ls_court (processus terminé)
SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" sh -c 'printf "%s\n" "$1"; exit "$2"' sh "$ls_sortie" "$ls_code"
ls_libre
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
