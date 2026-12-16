#!/usr/bin/env bash
# Tests de factory/scripts/lancer-suite.sh (un fichier de tests par script testé, PRD 022 ; PRD 021, issue 021-01).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

# Attentes de ce fichier (PRD 040, RG-01 à RG-06) : un cas conclut sur l'ordre des événements. Un double « en cours » le reste jusqu'au feu vert du test ; sans feu
# vert il abandonne après LS_LIMITE secondes et laisse la trace <feu>.abandon. Toute attente a la même limite de sécurité : à son terme, échec nommé et arrêt.
LS_LIMITE=121 # secondes : au moins 120 (SECONDS est entier)
export LS_ATTENDRE_FEU="$racine_tmp/ls.attendre-feu" # « bash "$LS_ATTENDRE_FEU" <feu> », appelé par les suites factices
cat > "$LS_ATTENDRE_FEU" <<FEU
echo "\$PPID" > "\$1.pid"; : > "\$1.pret"
fin=\$((SECONDS + $LS_LIMITE))
until [ -e "\$1" ]; do
  [ -d "\${1%/*}" ] || exit 99
  [ "\$SECONDS" -lt "\$fin" ] || { : > "\$1.abandon"; echo "DOUBLE ABANDONNÉ : feu vert non reçu"; exit 99; }
  sleep 0.05
done
FEU
ls_arret() { # ls_arret <nom> <raison> : échec à cet endroit, la suite s'arrête ; dans une commande vérifiée (sous-shell), la vérification échoue avec ce message
  if [ "$BASH_SUBSHELL" -gt 0 ]; then printf '%s : %s\n' "$1" "$2"; exit 1; fi
  ko "$1" "$2"; sel_mode=""; . "$ici/lib/fin.sh"; exit 1
}
ls_jusqu_a() { # ls_jusqu_a <ce qui est attendu> <commande...> : attend que la commande réussisse
  local quoi="$1" fin=$((SECONDS + LS_LIMITE)); shift
  until "$@" >/dev/null 2>&1; do
    [ "$SECONDS" -lt "$fin" ] || ls_arret "attente expirée : $quoi" "limite de sécurité de $LS_LIMITE s"
    sleep 0.05
  done
}
# Signaux (CS-01) : un numéro n'est une cible que s'il désigne un processus lancé par ce test (sa commande nomme le dossier temporaire de la suite), hors du
# groupe de la suite de tests. Sinon : aucun signal, et un échec.
ls_numero() { [[ "$1" =~ ^[1-9][0-9]{0,9}$ ]] && [ "$1" != 1 ]; } # « kill -- -1 » viserait tous les processus
ls_groupe() { ps -o pgid= -p "$1" 2>/dev/null | tr -d ' '; }
ls_disparu() { ls_numero "$1" && ! kill -0 "$1" 2>/dev/null; } # un numéro vide n'est jamais « disparu »
ls_cible_sure() { # ls_cible_sure <numéro de processus>
  local g
  ls_numero "$1" || return 1
  g="$(ls_groupe "$1")"
  ls_numero "$g" && [ "$g" != "$(ls_groupe "$$")" ] && [[ "$(ps -ww -o command= -p "$1" 2>/dev/null)" == *"${racine_tmp##*/}"* ]]
}
ls_refus_signal() { ko "préparation : aucun signal $1 envoyé" "cible « $2 » refusée"; return 1; }
ls_signaler() { # ls_signaler <signal> <numéro de processus> [groupe] : au processus, ou à tout son groupe
  ls_cible_sure "$2" || { ls_refus_signal "$1" "$2"; return 1; }
  if [ "${3:-}" = groupe ]; then kill "-$1" -- "-$(ls_groupe "$2")"; else kill "-$1" "$2"; fi
}
ls_signaler_groupe() { # ls_signaler_groupe <signal> <groupe que ce test a créé ($! d'un lancement dans son propre groupe)>
  ls_numero "$2" && [ "$2" != "$(ls_groupe "$$")" ] && kill -0 -- "-$2" 2>/dev/null || { ls_refus_signal "$1" "groupe $2"; return 1; }
  kill "-$1" -- "-$2"
}

if section "lancer-suite.sh (suite complète détachée : verrou unique, journal, état)" \
  factory/scripts/lancer-suite.sh scripts/lancer-suite.sh factory/scripts/worktree-issue.sh scripts/worktree-issue.sh factory/scripts/tests/lancer-suite.sh \
  scripts/fin-issue.sh scripts/verify-clean.sh factory/scripts/tests/run.sh docs/a docs/A docs/x \
  factory/stacks/java-maven/gitignore.append factory/stacks/node/gitignore.append factory/stacks/python/gitignore.append .gitignore factory/scripts/lib-config.sh factory/scripts/lib-suite.sh \
  docs/prd/021-procedures-deliver-en-scripts.md docs/prd/033-suites-detachees-sans-faux-echec.md; then
# ls_* : dépôts jetables en structure bare (dossier Git commun, dossier de develop, dossiers d'issues frères), sous le dossier temporaire de la suite seulement.
# Les suites sont factices et sans durée choisie : scripts/fin-issue.sh, scripts/verify-clean.sh et la suite avec l'historique (.factory-verify) du projet jetable ;
# leur comportement est réglé par FAKE_MODE (ok, echec, sans-ok, hostile-fin, hostile-controle ; fin-issue.sh et verify-clean.sh), FAKE_HIST (ok, echec ; suite avec l'historique) et FAKE_FEU (la suite attend ce feu vert).
ls_ecrire_suites() { # ls_ecrire_suites : suites factices du projet courant (jamais la vraie suite)
  rm -f scripts/fin-issue.sh scripts/verify-clean.sh
  cat > scripts/fin-issue.sh <<'FAKE'
#!/usr/bin/env bash
echo "fin-issue factice $1"
[ -z "${FAKE_FEU:-}" ] || bash "$LS_ATTENDRE_FEU" "$FAKE_FEU" || exit 99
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
[ -z "${FAKE_FEU:-}" ] || bash "$LS_ATTENDRE_FEU" "$FAKE_FEU" || exit 99
case "${FAKE_MODE:-ok}" in ok) echo "VERIFY OK"; exit 0 ;; sans-ok) echo "rien"; exit 0 ;; esac
echo "VERIFY ECHEC (code 1)"; exit 1
FAKE
  cat > suite-historique.sh <<'FAKE'
#!/usr/bin/env bash
echo "suite historique factice"
git log --oneline | head -n 1 | sed 's/^[0-9a-f]* /dernier commit : /'
[ -z "${FAKE_FEU:-}" ] || bash "$LS_ATTENDRE_FEU" "$FAKE_FEU" || exit 99
[ "${FAKE_HIST:-ok}" = ok ] || { echo "TESTS EN ECHEC : 1 sur 1"; exit 1; }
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
  pr_issue 001-01 "En cours" "" "[]" "" "" "feat/001-01-x"; pr_issue 001-02 "En cours" "" "[]" "" "" "feat/001-02-x"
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
ls_attendre() { ls_jusqu_a "la ligne de fin du journal $1" grep -q '^SUITE FIN : ' "$1"; } # ls_attendre <journal>
ls_court() { git rev-parse --short HEAD; }
ls_libre() { ls_jusqu_a "le verrou rendu" test ! -e "$ls_c/.git/factory-suite.lock"; }
ls_mort() { sh -c 'echo $$'; } # ls_mort : l'identifiant d'un processus qui n'existe plus
ls_feu_neuf() { ls_feux=$((${ls_feux:-0} + 1)); ls_feu="$racine_tmp/ls.feu.$ls_feux"; }
ls_en_cours() { # ls_en_cours <journal> <feu> : la suite n'est pas finie (journal sans ligne de fin) et son double n'a pas abandonné
  if [ ! -f "$1" ]; then echo "journal absent"; elif grep -q '^SUITE FIN : ' "$1"; then echo "journal fini"; elif [ -e "$2.abandon" ]; then echo "double abandonné"; else echo "en cours"; fi
}
ls_preparer() { # ls_preparer <type> <cible> : lance une suite qui attend un feu vert neuf ($ls_feu) et attend qu'elle l'attende (RG-05)
  local s
  ls_feu_neuf
  s="$(FAKE_FEU="$ls_feu" ls_cmd lancer "$@" 2>&1)" || ls_arret "préparation : lancer $*" "$s"
  ls_jusqu_a "préparation : la suite factice de $* attend son feu vert (sortie : $s)" test -e "$ls_feu.pret"
}

# CA-01 : lancer rend la main sans attendre la fin de la suite, avec la ligne SUITE LANCÉE ; le journal reçoit la sortie de fin-issue.sh puis SUITE FIN : OK ; l'arbre reste propre
ls_base; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
ls_feu_neuf
ls_sortie="$(FAKE_FEU="$ls_feu" ls_cmd lancer fin-issue 001-01 2>&1)"; ls_code=$?; ls_au_retour="$(ls_en_cours "$ls_journal" "$ls_feu")"
: > "$ls_feu"
verifier_exact "ca01_lancer : une ligne SUITE LANCÉE avec le type, la cible, le commit court et le journal, code 0" 0 "SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $ls_journal" sh -c 'printf "%s\n" "$1"; exit "$2"' sh "$ls_sortie" "$ls_code"
verifier_exact "ca01_lancer rend la main sans attendre la fin de la suite (au retour : journal sans ligne de fin, double non abandonné)" 0 "en cours" echo "$ls_au_retour"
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
ls_signaux() { # ls_signaux <PATH> : lance la suite comme chef d'un groupe de processus qui garde un témoin, envoie HUP puis TERM au groupe pendant qu'elle attend son feu vert, puis le donne
  local pgid
  ls_feu_neuf
  FAKE_FEU="$ls_feu" PATH="$1" perl -e 'use POSIX; setpgid(0, 0); my $d = shift; if (fork() == 0) { $SIG{HUP} = "IGNORE"; exec "sleep", $d; } exec @ARGV' -- "$LS_LIMITE" scripts/lancer-suite.sh lancer fin-issue 001-01 </dev/null >"$racine_tmp/ls.lanceur" 2>&1 &
  pgid=$!
  wait "$pgid" || ls_arret "préparation : lancer avant les signaux" "$(cat "$racine_tmp/ls.lanceur")"
  ls_jusqu_a "préparation : la suite factice attend son feu vert avant les signaux" test -e "$ls_feu.pret"
  ls_signaler_groupe HUP "$pgid"; sleep 0.2; ls_signaler_groupe TERM "$pgid" # la pause sépare les deux signaux ; aucun état n'en est supposé
  : > "$ls_feu"; ls_libre
  grep -q '^SUITE FIN : ' "$ls_journal"; ls_fin=$?
  ! kill -0 -- "-$pgid" 2>/dev/null || ls_signaler_groupe KILL "$pgid"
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
  # Enveloppe en bash et non en sh : comme le vrai setsid (binaire), elle transmet tout l'environnement ; dash (le sh de Debian) retire les variables au nom invalide (« A B », CS-02).
  local d="$racine_tmp/ls.bin.avec"; mkdir -p "$d"
  printf '#!/usr/bin/env bash\necho utilise >> "%s/ls.setsid"\nexec perl -MPOSIX -e '"'"'POSIX::setsid(); exec @ARGV'"'"' -- "$@"\n' "$racine_tmp" > "$d/setsid"; chmod +x "$d/setsid"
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

# CA-02 (suite plus courte que le délai de détection) : la suite finit, et rend le verrou, avant que le lanceur ait vu qu'elle a démarré ; « lancer » rend quand même SUITE LANCÉE
# Doublure de sleep : l'attente du lanceur entre deux vérifications (0.05 s) dure jusqu'à ce que la suite ait rendu le verrou : elle a donc fini avant sa deuxième vérification.
ls_base; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
ls_lent="$racine_tmp/ls.bin.lent"; mkdir -p "$ls_lent"
printf '#!/bin/sh\ni=0; while [ "$1" = 0.05 ] && [ -e "%s" ] && [ "$i" -lt %s ]; do "%s" 0.05; i=$((i + 1)); done\nexec "%s" "$@"\n' "$ls_c/.git/factory-suite.lock" "$((LS_LIMITE * 20))" "$(command -v sleep)" "$(command -v sleep)" > "$ls_lent/sleep"; chmod +x "$ls_lent/sleep"
verifier_exact "ca02_suite terminée avant la vérification du lanceur : SUITE LANCÉE, code 0, journal complet" 0 "SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $ls_journal" sh -c 'PATH="$1:$PATH" scripts/lancer-suite.sh lancer fin-issue 001-01' sh "$ls_lent"
ls_attendre "$ls_journal"; ls_libre

# CA-03 : une seule suite à la fois, par dépôt ; refus immédiat qui nomme la suite en cours ; deux lancer simultanés : un seul passe ; après la fin, un nouveau lancer passe
ls_base; ls_pret
ls_court="$(ls_court)"; ls_motif_refus="^SUITE REFUSÉE : une suite tourne déjà \(fin-issue 001-01 sur $ls_court, lancée le [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\)$"
ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
ls_preparer fin-issue 001-01
verifier "ca03_même cible : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" ls_cmd lancer fin-issue 001-01
verifier "ca03_autre issue depuis le même dossier : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" ls_cmd lancer fin-issue 001-02
verifier "ca03_develop depuis le dossier de develop : SUITE REFUSÉE qui nomme la suite en cours, code 1" 1 "$ls_motif_refus" sh -c 'cd "$1/develop" && scripts/lancer-suite.sh lancer develop' sh "$ls_c"
verifier "ca03_autre issue depuis son propre dossier : SUITE REFUSÉE (verrou partagé par tous les dossiers du dépôt), code 1" 1 "$ls_motif_refus" sh -c 'cd "$1/feat-001-02-x" && scripts/lancer-suite.sh lancer fin-issue 001-02' sh "$ls_c"
verifier_exact "ca02_ca03_les quatre refus sont rendus avant tout feu vert (journal de la suite en cours sans ligne de fin, double non abandonné)" 0 "en cours" ls_en_cours "$ls_journal" "$ls_feu"
verifier_exact "ca03_rien lancé par les refus : aucun journal pour 001-02 ni pour develop" 0 "" sh -c 'ls "$1"/feat-001-02-x/.factory/suites "$1"/develop/.factory/suites 2>/dev/null; true' sh "$ls_c"
: > "$ls_feu"; ls_libre
ls_deux() { # ls_deux : deux lancer simultanés depuis deux dossiers, la suite lancée attend $ls_feu ; leurs sorties dans ls.a et ls.b
  ( cd "$ls_c/feat-001-01-x" && FAKE_FEU="$ls_feu" scripts/lancer-suite.sh lancer fin-issue 001-01 > "$racine_tmp/ls.a" 2>&1 ) &
  ( cd "$ls_c/feat-001-02-x" && FAKE_FEU="$ls_feu" scripts/lancer-suite.sh lancer fin-issue 001-02 > "$racine_tmp/ls.b" 2>&1 ) &
  wait
}
rm -f "$racine_tmp/ls.a" "$racine_tmp/ls.b"; ls_feu_neuf; ls_deux
verifier_exact "ca03_deux lancer simultanés : un seul rend SUITE LANCÉE" 0 "1" sh -c 'cat "$1/ls.a" "$1/ls.b" | grep -c "^SUITE LANCÉE"' sh "$racine_tmp"
verifier_exact "ca03_deux lancer simultanés : l'autre est refusé (SUITE REFUSÉE : une suite tourne déjà)" 0 "1" sh -c 'cat "$1/ls.a" "$1/ls.b" | grep -c "^SUITE REFUSÉE : une suite tourne déjà"' sh "$racine_tmp"
verifier_exact "ca02_ca03_deux lancer simultanés : le succès unique et le refus sont rendus avant tout feu vert" 0 "sans abandon" sh -c 'if [ -e "$1.abandon" ]; then echo abandon; else echo "sans abandon"; fi' sh "$ls_feu"
: > "$ls_feu"; ls_libre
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
ls_preparer fin-issue 001-01
ls_pid="$(sed -n 's/^pid //p' "$ls_c/.git/factory-suite.lock")"
ls_signaler KILL "$ls_pid" && ls_jusqu_a "la mort de la suite tuée" ls_disparu "$ls_pid"
verifier_exact "ca04_suite tuée par KILL : etat rend ECHEC (interrompue), code 1" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (interrompue) ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" ls_cmd etat fin-issue 001-01
verifier_exact "ca04_suite tuée par KILL : etat sans argument dit qu'aucune suite ne tourne, code 0" 0 "SUITE : aucune en cours" ls_cmd etat
: > "$ls_feu"; ls_jusqu_a "la fin de la suite factice orpheline" ls_disparu "$(cat "$ls_feu.pid")"
ls_sortie="$(ls_cmd lancer fin-issue 001-01 2>&1)"; ls_code=$?
verifier_exact "ca04_suite tuée par KILL : le verrou est repris comme périmé puis SUITE LANCÉE, code 0" 0 "Verrou périmé repris : fin-issue 001-01 sur $ls_court (processus terminé)
SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $PWD/.factory/suites/001-01-$ls_court-fin-issue.log" sh -c 'printf "%s\n" "$1"; exit "$2"' sh "$ls_sortie" "$ls_code"
ls_libre

# CA-05 : etat sans argument, puis etat <type> <cible> : aucune suite, en cours, terminée OK, terminée en échec (dernière ligne de fin-issue.sh sans FIN-ISSUE OK <issue>), autre commit
ls_base; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
ls_horodatage='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}'
verifier_exact "ca05_aucune suite : etat rend « SUITE : aucune en cours », code 0" 0 "SUITE : aucune en cours" ls_cmd etat
verifier_exact "ca05_aucune suite : etat fin-issue 001-01 rend « aucune pour … », code 4" 4 "SUITE : aucune pour fin-issue 001-01 sur $ls_court" ls_cmd etat fin-issue 001-01
ls_preparer fin-issue 001-01
verifier "ca05_suite en cours : etat rend SUITE EN COURS avec le type, la cible, le commit, la date et le journal, code 3" 3 "^SUITE EN COURS : fin-issue 001-01 sur $ls_court, lancée le $ls_horodatage ; journal : $ls_journal\$" ls_cmd etat
verifier "ca05_suite en cours : etat fin-issue 001-01 rend SUITE EN COURS, code 3" 3 "^SUITE EN COURS : fin-issue 001-01 sur $ls_court, lancée le $ls_horodatage ; journal : $ls_journal\$" ls_cmd etat fin-issue 001-01
: > "$ls_feu"; ls_libre
verifier_exact "ca05_suite terminée OK : etat fin-issue 001-01 rend « : OK ; journal : … », code 0" 0 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : OK ; journal : $ls_journal" ls_cmd etat fin-issue 001-01
verifier_exact "ca05_suite terminée OK : etat sans argument rend « aucune en cours », code 0" 0 "SUITE : aucune en cours" ls_cmd etat
FAKE_MODE=sans-ok ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1; ls_libre
verifier_exact "ca05_fin-issue.sh de code 0 sans ligne « FIN-ISSUE OK 001-01 » en dernière ligne : ECHEC (code 0), code 1" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (code 0) ; journal : $ls_journal" ls_cmd etat fin-issue 001-01
verifier_exact "ca05_ce même échec : le journal dit pourquoi avant la ligne de fin" 0 "fin-issue factice 001-01
rien d'utile
SUITE : fin-issue.sh a rendu 0 sans « FIN-ISSUE OK 001-01 » en dernière ligne
SUITE FIN : ECHEC (code 0)" cat "$ls_journal"
gd_ commit -q --allow-empty -m "autre commit"
verifier_exact "ca05_autre commit du dossier : « aucune pour fin-issue 001-01 sur <nouveau commit> », code 4" 4 "SUITE : aucune pour fin-issue 001-01 sur $(ls_court)" ls_cmd etat fin-issue 001-01

# CA-06 : avant-fusion (fin-issue.sh puis suite avec l'historique, en série, un seul journal, arrêt au premier échec), docs (suite avec l'historique dans le dossier de la branche), develop (verify-clean.sh dans le dossier de develop)
ls_base; ls_pret
git --git-dir="$ls_c/.git" worktree add -q -b docs/x "$ls_c/docs-x" develop
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-avant-fusion.log"
verifier_exact "ca06_avant-fusion : SUITE LANCÉE avec le type avant-fusion, code 0" 0 "SUITE LANCÉE : avant-fusion 001-01 sur $ls_court ; journal : $ls_journal" ls_cmd lancer avant-fusion 001-01
ls_attendre "$ls_journal"; ls_libre
verifier_exact "ca06_avant-fusion : un seul journal, fin-issue.sh puis la suite avec l'historique (qui lit git log), puis SUITE FIN : OK" 0 "fin-issue factice 001-01
FIN-ISSUE OK 001-01 abc1234 : factice
suite historique factice
dernier commit : fixtures
TESTS OK : 1 vérifications
SUITE FIN : OK" cat "$ls_journal"
verifier_exact "ca06_avant-fusion : aucun résultat gardé lu ni écrit pour la seconde partie" 0 "absent" sh -c 'if [ -e "$1/.git/factory-verify-results" ]; then echo présent; else echo absent; fi' sh "$ls_c"
FAKE_MODE=echec ls_cmd lancer avant-fusion 001-01 >/dev/null 2>&1; ls_attendre "$ls_journal"; ls_libre
verifier_exact "ca06_avant-fusion, fin-issue.sh en échec (code 2) : la suite avec l'historique ne tourne pas, SUITE FIN : ECHEC (code 2)" 0 "fin-issue factice 001-01
FIN-ISSUE ECHEC : factice
SUITE FIN : ECHEC (code 2)" cat "$ls_journal"
FAKE_HIST=echec ls_cmd lancer avant-fusion 001-01 >/dev/null 2>&1; ls_attendre "$ls_journal"; ls_libre
verifier_exact "ca06_avant-fusion, suite avec l'historique en échec (code 1) : SUITE FIN : ECHEC (code 1)" 0 "fin-issue factice 001-01
FIN-ISSUE OK 001-01 abc1234 : factice
suite historique factice
dernier commit : fixtures
TESTS EN ECHEC : 1 sur 1
SUITE FIN : ECHEC (code 1)" cat "$ls_journal"
ls_journal_docs="$ls_c/docs-x/.factory/suites/docs-x-$ls_court-docs.log"
verifier_exact "ca06_docs : SUITE LANCÉE avec le journal docs-x-<court>-docs.log dans le dossier de la branche, code 0" 0 "SUITE LANCÉE : docs docs/x sur $ls_court ; journal : $ls_journal_docs" ls_cmd lancer docs docs/x
ls_attendre "$ls_journal_docs"; ls_libre
verifier_exact "ca06_docs : la suite avec l'historique tourne dans le dossier de la branche, sans fin-issue.sh" 0 "suite historique factice
dernier commit : fixtures
TESTS OK : 1 vérifications
SUITE FIN : OK" cat "$ls_journal_docs"
ls_journal_dev="$ls_c/develop/.factory/suites/develop-$ls_court-develop.log"
verifier_exact "ca06_develop : SUITE LANCÉE depuis un autre dossier, journal dans le dossier de develop, code 0" 0 "SUITE LANCÉE : develop develop sur $ls_court ; journal : $ls_journal_dev" ls_cmd lancer develop
ls_attendre "$ls_journal_dev"; ls_libre
verifier_exact "ca06_develop : verify-clean.sh dans le dossier de develop, puis SUITE FIN : OK" 0 "verify-clean factice dans develop
VERIFY OK
SUITE FIN : OK" cat "$ls_journal_dev"
FAKE_MODE=echec ls_cmd lancer develop >/dev/null 2>&1; ls_attendre "$ls_journal_dev"; ls_libre
verifier_exact "ca06_develop en échec : SUITE FIN : ECHEC (code 1)" 0 "verify-clean factice dans develop
VERIFY ECHEC (code 1)
SUITE FIN : ECHEC (code 1)" cat "$ls_journal_dev"
FAKE_MODE=sans-ok ls_cmd lancer develop >/dev/null 2>&1; ls_attendre "$ls_journal_dev"; ls_libre
verifier_exact "ca06_develop : verify-clean.sh de code 0 sans « VERIFY OK » en dernière ligne : SUITE FIN : ECHEC (code 0)" 0 "SUITE FIN : ECHEC (code 0)" tail -n 1 "$ls_journal_dev"
# Dans le dépôt de la factory (.factory-depot), la suite avec l'historique est factory/scripts/tests/run.sh
ls_base; : > .factory-depot; mkdir -p factory/scripts/tests/; printf '#!/usr/bin/env bash\necho "run.sh factice"\n' > factory/scripts/tests/run.sh; chmod +x factory/scripts/tests/run.sh; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-avant-fusion.log"
ls_cmd lancer avant-fusion 001-01 >/dev/null 2>&1; ls_attendre "$ls_journal"; ls_libre
verifier_exact "ca06_dépôt de la factory : la suite avec l'historique est factory/scripts/tests/run.sh" 0 "fin-issue factice 001-01
FIN-ISSUE OK 001-01 abc1234 : factice
run.sh factice
SUITE FIN : OK" cat "$ls_journal"

# CA-07 : refus motivés (dossier non propre, dossier absent, emplacement du journal par lien symbolique), rien lancé ; journal en 700/600, ignoré par Git, sans gêner worktree-issue.sh nettoyer
ls_base; ls_pret
ls_court="$(ls_court)"; ls_avant="$(find "$ls_c" -path "$ls_c/.git" -prune -o -print | sort | tr '\n' '|')"
printf 'x\n' > non-suivi.txt
verifier_exact "ca07_dossier non propre (fichier non suivi non ignoré) : SUITE REFUSÉE : dossier de travail non propre (001-01), code 1" 1 "SUITE REFUSÉE : dossier de travail non propre (001-01)" ls_cmd lancer fin-issue 001-01
rm -f non-suivi.txt
verifier_exact "ca07_dossier absent : SUITE REFUSÉE : dossier de travail introuvable (001-09), code 1" 1 "SUITE REFUSÉE : dossier de travail introuvable (001-09)" ls_cmd lancer fin-issue 001-09
verifier_exact "ca07_branche docs absente : SUITE REFUSÉE : dossier de travail introuvable (docs/x), code 1" 1 "SUITE REFUSÉE : dossier de travail introuvable (docs/x)" ls_cmd lancer docs docs/x
verifier_exact "ca07_refus : rien lancé ni écrit (aucun nouveau fichier, aucun verrou)" 0 "$ls_avant" sh -c 'find "$1" -path "$1/.git" -prune -o -print | sort | tr "\n" "|"; ls "$1"/.git | grep factory-suite || true' sh "$ls_c"
mkdir "$racine_tmp/ls.cible"; ln -s "$racine_tmp/ls.cible" .factory
verifier_exact "ca07_.factory remplacé par un lien symbolique : SUITE REFUSÉE : emplacement du journal non sûr, code 1" 1 "SUITE REFUSÉE : emplacement du journal non sûr" ls_cmd lancer fin-issue 001-01
rm -f .factory; mkdir .factory; ln -s "$racine_tmp/ls.cible" .factory/suites
verifier_exact "ca07_.factory/suites remplacé par un lien symbolique : SUITE REFUSÉE : emplacement du journal non sûr, code 1" 1 "SUITE REFUSÉE : emplacement du journal non sûr" ls_cmd lancer fin-issue 001-01
verifier_exact "ca07_liens symboliques : rien écrit dans leur cible" 0 "" ls -A "$racine_tmp/ls.cible"
verifier_exact "ca07_liens symboliques : aucun verrou resté" 0 "" sh -c 'ls "$1"/.git | grep factory-suite || true' sh "$ls_c"
rm -rf .factory
ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"; ls_attendre "$ls_journal"; ls_libre
verifier_exact "ca07_dossiers .factory et .factory/suites en 700, journal en 600" 0 "drwx------ drwx------ -rw-------" sh -c 'printf "%s %s %s\n" "$(ls -ld .factory | cut -c1-10)" "$(ls -ld .factory/suites | cut -c1-10)" "$(ls -l "$1" | cut -c1-10)"' sh "$ls_journal"
verifier_exact "ca07_.factory/ est ignoré par Git (le journal n'apparaît pas)" 0 "" git status --porcelain --ignored=no
ls_sortie="$(ls_cmd lancer fin-issue 001-01 2>&1)" || ls_arret "préparation : second lancer sur le même journal" "$ls_sortie"; ls_libre
verifier_exact "ca07_un journal existant pour le même nom est remplacé (une seule ligne SUITE FIN)" 0 "1" grep -c "^SUITE FIN" "$ls_journal"
cd "$ls_c/develop" || exit 1
verifier_exact "ca07_worktree-issue.sh nettoyer ne refuse pas le dossier à cause de .factory/ (dossier supprimé, code 0)" 0 "supprimé : $ls_c/feat-001-01-x" scripts/worktree-issue.sh nettoyer 001-01
ls_ignore_depot() { lire_depot "$depot" "$1" | grep_entier -xF ".factory/"; } # ls_ignore_depot <fichier> : vrai si ce fichier du dépôt (HEAD, ou disque hors dépôt Git) ignore .factory/
verifier "ca07_.factory/ figure dans le .gitignore de ce dépôt" 0 "" ls_ignore_depot .gitignore
for ls_pile in java-maven node python; do
  verifier "ca07_.factory/ figure dans le modèle d'initialisation de la stack $ls_pile (gitignore.append)" 0 "" ls_ignore_depot "factory/stacks/$ls_pile/gitignore.append"
done

# CS-02 : le résultat vient de la dernière ligne écrite par lancer-suite.sh ; aucun caractère de contrôle dans etat ; un lien à la place du journal n'est pas suivi
ls_base; ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
FAKE_MODE=hostile-fin ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1; ls_attendre "$ls_journal"; ls_libre
verifier_exact "cs02_la suite écrit SUITE FIN : OK puis FIN-ISSUE OK 001-01 puis échoue (code 1) : etat rend ECHEC (code 1)" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (code 1) ; journal : $ls_journal" ls_cmd etat fin-issue 001-01
FAKE_MODE=hostile-controle ls_cmd lancer fin-issue 001-01 >/dev/null 2>&1; ls_attendre "$ls_journal"; ls_libre
ls_etat="$(ls_cmd etat fin-issue 001-01 2>&1)"
verifier_exact "cs02_sortie hostile (ESC, C1, \$(touch marque)) dans le journal : etat rend OK sur une seule ligne sans caractère de contrôle" 0 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : OK ; journal : $ls_journal" sh -c 'printf "%s\n" "$1"' sh "$ls_etat"
verifier_exact "cs02_etat : aucun octet de contrôle (C0, ESC) ni C1 dans la sortie" 0 "0
0" sh -c 'printf "%s\n" "$1" | tr -d "\n" | LC_ALL=C grep -c "[[:cntrl:]]"; printf "%s" "$1" | LC_ALL=C grep -c "$(printf "\302\205")"; true' sh "$ls_etat"
verifier_exact "cs02_aucune commande de la sortie de la suite exécutée : pas de fichier « marque »" 0 "absent" sh -c 'if [ -e marque ] || [ -e "$1/marque" ]; then echo présent; else echo absent; fi' sh "$ls_c"
printf 'intact\n' > "$racine_tmp/ls.cible.txt"; rm -f "$ls_journal"; ln -s "$racine_tmp/ls.cible.txt" "$ls_journal"
verifier_exact "cs02_lien symbolique à la place du journal : SUITE REFUSÉE : emplacement du journal non sûr, code 1" 1 "SUITE REFUSÉE : emplacement du journal non sûr" ls_cmd lancer fin-issue 001-01
verifier_exact "cs02_lien symbolique à la place du journal : etat refuse de même, code 1" 1 "SUITE REFUSÉE : emplacement du journal non sûr" ls_cmd etat fin-issue 001-01
verifier_exact "cs02_le lien et sa cible sont inchangés" 0 "$racine_tmp/ls.cible.txt intact" sh -c 'printf "%s %s\n" "$(readlink "$1")" "$(cat "$2")"' sh "$ls_journal" "$racine_tmp/ls.cible.txt"
rm -f "$ls_journal"; printf 'sortie\nSUITE FIN : ECHEC (code \033[31m)\n' > "$ls_journal"
ls_etat="$(ls_cmd etat fin-issue 001-01 2>&1)"
verifier_exact "cs02_dernière ligne qui ressemble à une ligne de fin sans l'être (contrôle) : ECHEC (interrompue), sans caractère de contrôle" 0 "SUITE TERMINÉE : fin-issue 001-01 sur $ls_court : ECHEC (interrompue) ; journal : $ls_journal" sh -c 'printf "%s\n" "$1" | tr -d "\033"' sh "$ls_etat"
verifier_exact "cs02_etat sur cette dernière ligne : aucun caractère de contrôle écrit" 0 "0" sh -c 'printf "%s" "$1" | LC_ALL=C grep -c "[[:cntrl:]]"; true' sh "$ls_etat"
# PRD 033 (issue 033-01) : sondes. Les suites factices ci-dessous (ls_ecrire_sondes) consignent dans le journal les dispositions de HUP, INT, QUIT et TERM (pour la suite et pour un fils),
# la variable interne, la langue, et déposent leur environnement complet (perl, valeurs binaires sûres) dans un fichier du dossier temporaire de la suite de tests.
ls_disp='for my $s (qw(HUP INT QUIT TERM)) { my $v = $SIG{$s}; printf "%s=%s ", $s, defined $v && length $v ? $v : "DEFAULT" } print "\n"'
ls_dump='print map { "$_=$ENV{$_}\0" } grep { !/^(_|SHLVL|PWD|OLDPWD)$/ } sort keys %ENV' # l'environnement, sans les quatre variables que bash réécrit lui-même à chaque exécution
ls_perl="$(command -v perl)"
ls_ecrire_sondes() { # ls_ecrire_sondes : remplace les trois suites factices du projet courant par des sondes (une même suite, trois noms)
  local corps
  corps="$(cat <<'FAKE'
#!/usr/bin/env bash
disp='for my $s (qw(HUP INT QUIT TERM)) { my $v = $SIG{$s}; printf "%s=%s ", $s, defined $v && length $v ? $v : "DEFAULT" } print "\n"'
echo "SONDE signaux suite : $(perl -e "$disp")"
echo "SONDE signaux fils : $(sh -c 'perl -e "$1"' sh "$disp")"
echo "SONDE variable interne : [${LANCER_SUITE_EXECUTEUR+présente}]"
echo "SONDE variable interne fils : [$(sh -c 'echo "${LANCER_SUITE_EXECUTEUR+présente}"')]"
echo "SONDE langue : [${LC_ALL+définie}] [${LC_ALL-}]"
[ -z "${FAKE_SORTIE:-}" ] || perl -e 'print map { "$_=$ENV{$_}\0" } grep { !/^(_|SHLVL|PWD|OLDPWD)$/ } sort keys %ENV' > "$FAKE_SORTIE-$(basename "$0")"
if [ -n "${FAKE_EXECUTER:-}" ]; then scripts/lancer-suite.sh executer fin-issue 001-01 >/dev/null 2>&1; echo "SONDE executer : code $?"; fi
FAKE
)"
  rm -f scripts/fin-issue.sh scripts/verify-clean.sh suite-historique.sh
  { printf '%s\n' "$corps"; echo 'echo "FIN-ISSUE OK $1 abc1234 : sonde"'; } > scripts/fin-issue.sh
  { printf '%s\n' "$corps"; echo 'echo "VERIFY OK"'; } > scripts/verify-clean.sh
  printf '%s\n' "$corps" > suite-historique.sh
  chmod +x scripts/fin-issue.sh scripts/verify-clean.sh suite-historique.sh
}
ls_sonde_journal() { # ls_sonde_journal <type> : chemin du journal de la suite de ce type
  case "$1" in
    fin-issue|avant-fusion) printf '%s/feat-001-01-x/.factory/suites/001-01-%s-%s.log' "$ls_c" "$ls_court" "$1" ;;
    docs) printf '%s/docs-x/.factory/suites/docs-x-%s-docs.log' "$ls_c" "$ls_court" ;;
    develop) printf '%s/develop/.factory/suites/develop-%s-develop.log' "$ls_c" "$ls_court" ;;
  esac
}
ls_sonde() { # ls_sonde <type> <PATH> [argument de env...] : référence de l'environnement du lanceur, puis lance la suite sonde, attend sa fin et le rendu du verrou ; $ls_journal, $ls_cible, $racine_tmp/ls.sortie (sortie de lancer)
  local type="$1" chemin="$2" commun args; shift 2
  commun=("$@" PATH="$chemin" FAKE_SORTIE="$racine_tmp/ls.env")
  case "$type" in fin-issue|avant-fusion) ls_cible=001-01 ;; docs) ls_cible=docs/x ;; develop) ls_cible=develop ;; esac
  args=(lancer "$type"); [ "$type" = develop ] || args+=("$ls_cible")
  ls_journal="$(ls_sonde_journal "$type")"
  rm -f "$racine_tmp"/ls.env-* "$racine_tmp/ls.sortie"
  env "${commun[@]}" "$ls_perl" -e "$ls_dump" > "$racine_tmp/ls.env-ref"
  env "${commun[@]}" scripts/lancer-suite.sh "${args[@]}" > "$racine_tmp/ls.sortie" 2>&1
  ls_attendre "$ls_journal"; ls_libre
}
ls_attendu_signaux() { # ls_attendu_signaux <nombre de sondes> : les lignes de signaux attendues dans le journal (une paire par sonde)
  local i=0
  while [ "$i" -lt "$1" ]; do
    printf 'SONDE signaux suite : HUP=DEFAULT INT=DEFAULT QUIT=DEFAULT TERM=DEFAULT \nSONDE signaux fils : HUP=DEFAULT INT=DEFAULT QUIT=DEFAULT TERM=DEFAULT \n'; i=$((i + 1))
  done
}
ls_lignes() { grep "^SONDE $1" "$ls_journal"; } # ls_lignes <début de ligne> : les lignes de sonde du journal courant
ls_hostiles=('FAKE_H1=$(touch marque)' 'FAKE_H2=`touch marque`' 'FAKE_H3=*' 'FAKE_H4=--help' "FAKE_H5=ligne un
ligne deux" 'FAKE_H6=a  b ' 'FAKE_VIDE=' 'A B=x' "FAKE_H7=$(head -c 100000 /dev/zero | tr '\0' 'x')" 'HOME=/nulle/part/ls' 'COMMANDE_VERIFY=echo hostile' 'FAKE_ZZ=1')
ls_envs_identiques() { # ls_envs_identiques <script> [retirer] : l'environnement de la suite est celui du lanceur, sauf la variable <retirer> (silencieux si identique)
  perl -0ne 'BEGIN { $r = shift @ARGV } print unless defined $r && $r ne "" && /^\Q$r\E=/' "${2:-}" "$racine_tmp/ls.env-ref" | cmp - "$racine_tmp/ls.env-$1"
}

# CA-01 et CA-02 (RG-06) : « lancer » rend la main même quand sa sortie est capturée : aucun processus détaché ne garde le tube du lanceur. Sans horloge : la suite attend un feu vert,
# donné après le retour de « lancer » ; si « lancer » attend la suite, le journal porte déjà sa ligne de fin.
ls_base
printf '#!/usr/bin/env bash\nbash "$LS_ATTENDRE_FEU" "$FAKE_FEU" || exit 99\necho "FIN-ISSUE OK $1 abc1234 : feu"\n' > scripts/fin-issue.sh
ls_pret
ls_court="$(ls_court)"; ls_journal="$PWD/.factory/suites/001-01-$ls_court-fin-issue.log"
for ls_variante in avec sans; do
  if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
  ls_feu_neuf; rm -f "$ls_journal"
  ls_sortie="$(FAKE_FEU="$ls_feu" PATH="$ls_chemin" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)"
  ls_au_retour="$(ls_en_cours "$ls_journal" "$ls_feu")"
  : > "$ls_feu"; ls_attendre "$ls_journal"; ls_libre
  verifier_exact "ca01_$ls_variante setsid, sortie de lancer capturée : lancer rend la main avant la fin de la suite" 0 "en cours" echo "$ls_au_retour"
done

# CA-01 et CA-02 : HUP, INT, QUIT et TERM par défaut pour la suite et pour un fils, pour chaque type, avec (CA-01) et sans (CA-02) setsid ; la ligne SUITE FIN : OK
ls_base; ls_ecrire_sondes; ls_pret
git --git-dir="$ls_c/.git" worktree add -q -b docs/x "$ls_c/docs-x" develop
ls_court="$(ls_court)"
for ls_type in fin-issue avant-fusion docs develop; do
  case "$ls_type" in avant-fusion) ls_n=2 ;; *) ls_n=1 ;; esac
  for ls_variante in avec sans; do
    if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
    ls_sonde "$ls_type" "$ls_chemin"
    if [ "$ls_variante" = avec ]; then
    verifier_exact "ca01_$ls_type avec setsid : HUP, INT, QUIT, TERM par défaut pour la suite et pour un fils ($ls_n sonde)" 0 "$(ls_attendu_signaux "$ls_n")" ls_lignes "signaux"
    verifier_exact "ca01_$ls_type avec setsid : le journal finit par SUITE FIN : OK" 0 "SUITE FIN : OK" tail -n 1 "$ls_journal"
    else
    verifier_exact "ca02_$ls_type sans setsid : HUP, INT, QUIT, TERM par défaut pour la suite et pour un fils ($ls_n sonde)" 0 "$(ls_attendu_signaux "$ls_n")" ls_lignes "signaux"
    verifier_exact "ca02_$ls_type sans setsid : le journal finit par SUITE FIN : OK" 0 "SUITE FIN : OK" tail -n 1 "$ls_journal"
    fi
  done
done

# CA-03, CS-02 et CS-03 : la variable interne n'est ni dans la suite ni dans ses fils (absente, vide, 0 ou 1 chez le lanceur) ; tout le reste de l'environnement (dont des valeurs hostiles) arrive octet pour octet
for ls_variante in avec sans; do
  if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
  for ls_etat in absente vide 0 1; do
    case "$ls_etat" in absente) ls_arg=(-u LANCER_SUITE_EXECUTEUR) ;; vide) ls_arg=(LANCER_SUITE_EXECUTEUR=) ;; *) ls_arg=("LANCER_SUITE_EXECUTEUR=$ls_etat") ;; esac
    rm -f "$ls_c/feat-001-01-x/marque" marque
    ls_sonde fin-issue "$ls_chemin" "${ls_arg[@]}" "${ls_hostiles[@]}"
    verifier_exact "ca03_$ls_variante setsid, variable interne $ls_etat chez le lanceur : absente de la suite et de son fils" 0 "SONDE variable interne : []
SONDE variable interne fils : []" ls_lignes "variable interne"
    verifier_exact "cs02_$ls_variante setsid, variable interne $ls_etat : l'environnement de la suite est celui du lanceur, sans LANCER_SUITE_EXECUTEUR, sans variable perdue, ajoutée ni modifiée" 0 "" ls_envs_identiques fin-issue.sh LANCER_SUITE_EXECUTEUR
    verifier_exact "cs03_$ls_variante setsid, variable interne $ls_etat : valeurs hostiles reçues octet pour octet, rien évalué (aucun fichier « marque »)" 0 "absent" sh -c 'if [ -e "$1/feat-001-01-x/marque" ] || [ -e marque ]; then echo présent; else echo absent; fi' sh "$ls_c"
  done
done

# CA-04 : la suite reçoit la langue du lanceur (fr_FR.UTF-8, absente, vide) ; les messages du script sont ceux d'avant. La locale n'est pas supposée installée : sans elle, bash avertit à son propre
# démarrage, avant la première ligne du script ; cet avertissement, relevé sur un « bash -c : » dans le même environnement (vide si la locale est là), est la seule ligne admise avant « SUITE LANCÉE ».
for ls_variante in avec sans; do
  if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
  for ls_langue in fr_FR.UTF-8 absente vide; do
    case "$ls_langue" in absente) ls_arg=(-u LC_ALL) ; ls_attendue="[] []" ;; vide) ls_arg=(LC_ALL=) ; ls_attendue="[définie] []" ;; *) ls_arg=("LC_ALL=$ls_langue") ; ls_attendue="[définie] [$ls_langue]" ;; esac
    ls_bash="$(env "${ls_arg[@]}" PATH="$ls_chemin" bash -c : 2>&1)"
    ls_sonde fin-issue "$ls_chemin" "${ls_arg[@]}"
    verifier_exact "ca04_$ls_variante setsid, LC_ALL $ls_langue chez le lanceur : la suite reçoit la même langue" 0 "SONDE langue : $ls_attendue" ls_lignes "langue"
    verifier_exact "ca04_$ls_variante setsid, LC_ALL $ls_langue : SUITE LANCÉE et SUITE FIN inchangés" 0 "${ls_bash:+$ls_bash
}SUITE LANCÉE : fin-issue 001-01 sur $ls_court ; journal : $ls_journal
SUITE FIN : OK" sh -c 'cat "$1"; tail -n 1 "$2"' sh "$racine_tmp/ls.sortie" "$ls_journal"
  done
done

# CA-05 : mêmes résultats sur 20 répétitions, avec et sans setsid (aucune attente fixe : ls_attendre rend la main dès la ligne de fin)
for ls_variante in avec sans; do
  if [ "$ls_variante" = avec ]; then ls_chemin="$(ls_avec_setsid)"; else ls_chemin="$(ls_sans_setsid)"; fi
  ls_resume=""; ls_i=0
  while [ "$ls_i" -lt 20 ]; do
    ls_sonde fin-issue "$ls_chemin"
    ls_resume="$ls_resume$(ls_lignes "signaux" | tr '\n' '|')$(ls_lignes "variable interne" | tr '\n' '|')$(tail -n 1 "$ls_journal")
"
    ls_i=$((ls_i + 1))
  done
  ls_une="SONDE signaux suite : HUP=DEFAULT INT=DEFAULT QUIT=DEFAULT TERM=DEFAULT |SONDE signaux fils : HUP=DEFAULT INT=DEFAULT QUIT=DEFAULT TERM=DEFAULT |SONDE variable interne : []|SONDE variable interne fils : []|SUITE FIN : OK"
  ls_vingt=""; ls_i=0; while [ "$ls_i" -lt 20 ]; do ls_vingt="$ls_vingt$ls_une
"; ls_i=$((ls_i + 1)); done
  verifier_exact "ca05_$ls_variante setsid : 20 répétitions, même résultat à chaque fois" 0 "${ls_vingt%?}" printf '%s' "${ls_resume%?}"
done

# CS-01 : executer n'est jamais lancé à la main (variable absente, vide, 0, 1x, " 1" ; 1 sans argument, avec un argument de plus, cible invalide) ; une suite qui l'appelle reçoit l'usage
ls_base; ls_pret
ls_avant="$(find "$ls_c" -path "$ls_c/.git" -prune -o -print | sort | tr '\n' '|')"
ls_manuel() { # ls_manuel <argument de env...> -- <arguments de executer...>
  local envs=()
  while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
  verifier "cs01_executer ${envs[*]:-sans variable} $* : usage, code 64" 64 "^Usage : scripts/lancer-suite.sh" env "${envs[@]}" scripts/lancer-suite.sh executer "$@"
}
ls_manuel -u LANCER_SUITE_EXECUTEUR -- fin-issue 001-01
ls_manuel LANCER_SUITE_EXECUTEUR= -- fin-issue 001-01
ls_manuel LANCER_SUITE_EXECUTEUR=0 -- fin-issue 001-01
ls_manuel LANCER_SUITE_EXECUTEUR=1x -- fin-issue 001-01
ls_manuel 'LANCER_SUITE_EXECUTEUR= 1' -- fin-issue 001-01
ls_manuel LANCER_SUITE_EXECUTEUR=1 --
ls_manuel LANCER_SUITE_EXECUTEUR=1 -- fin-issue 001-01 extra
ls_manuel LANCER_SUITE_EXECUTEUR=1 -- fin-issue ../x
ls_manuel LANCER_SUITE_EXECUTEUR=1 -- fin-issue '001-01;touch marque'
verifier_exact "cs01_executer à la main : ni verrou, ni journal, ni fichier « marque »" 0 "$ls_avant" sh -c 'find "$1" -path "$1/.git" -prune -o -print | sort | tr "\n" "|"' sh "$ls_c"
verifier_exact "cs01_aucun verrou posé par executer à la main" 0 "" sh -c 'ls "$1"/.git | grep "factory-suite" || true' sh "$ls_c"
ls_base; ls_ecrire_sondes; ls_pret
ls_court="$(ls_court)"
ls_sonde fin-issue "$PATH" FAKE_EXECUTER=1
verifier_exact "cs01_une suite qui appelle « lancer-suite.sh executer fin-issue 001-01 » reçoit l'usage (code 64) : la variable ne lui a pas été transmise" 0 "SONDE executer : code 64" ls_lignes "executer"

# CS-03 (PRD 035, 035-03) : une clé de suite en conteneur invalide : « lancer » refuse (64) avant tout : ni journal, ni verrou, ni suite, ni appel au moteur
ls_base; ls_pret
ls_bin="$(mktemp -d "$racine_tmp/moteurs.XXXXXX")"; faux_moteur "$ls_bin/docker"; faux_moteur "$ls_bin/podman"
ls_cs03() { # ls_cs03 <message attendu> <type> [cible] ; l'environnement vient de ls_env
  local message="$1" code; shift
  : > "$ls_bin/appels"
  env ${ls_env[@]+"${ls_env[@]}"} "PATH=$ls_bin:$PATH" "FAUX_JOURNAL=$ls_bin/appels" scripts/lancer-suite.sh lancer "$@" > "$ls_bin/out" 2> "$ls_bin/err"; code=$?
  [ "$code" -eq 64 ] && [ ! -s "$ls_bin/out" ] && [ "$(cat "$ls_bin/err")" = "$message" ] && [ ! -s "$ls_bin/appels" ] &&
    [ ! -e "$ls_c/feat-001-01-x/.factory" ] && [ ! -e "$ls_c/develop/.factory" ] && [ ! -e "$ls_c/.git/factory-suite.lock" ] && [ ! -e "$ls_c/.git/factory-suite.creneaux" ] && [ ! -e marque ] && return 0
  echo "code $code ; $(head -c 300 "$ls_bin/out") ; $(head -c 300 "$ls_bin/err")"; return 1
}
ls_long="$(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "a" }')"
while IFS='|' read -r ls_cle ls_message; do
  for v in 'yes;touch marque' '$(touch marque)' '`touch marque`' '*' '--help' 'YES' ' yes' $'yes\nno' '' "$ls_long"; do
    ls_env=("FACTORY_$ls_cle=$v")
    verifier "cs03_lancer fin-issue, FACTORY_$ls_cle=« $(printf '%s' "${v:0:20}" | tr '\n' '~') » : 64, rien lancé ni écrit" 0 "" ls_cs03 "$ls_message" fin-issue 001-01
  done
done <<'MESSAGES'
CONTAINER_SUITE|CONTAINER_SUITE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE).
CONTAINER_SUITE_CPUS|CONTAINER_SUITE_CPUS invalide : entier entre 1 et 64 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_CPUS).
CONTAINER_SUITE_MEMORY|CONTAINER_SUITE_MEMORY invalide : 1 à 4 chiffres sans zéro initial suivis de m ou g, de 512m à 256g, attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MEMORY).
CONTAINER_SUITE_TIMEOUT|CONTAINER_SUITE_TIMEOUT invalide : entier entre 1 et 720 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_TIMEOUT).
CONTAINER_SUITE_ENGINE|CONTAINER_SUITE_ENGINE invalide : auto, docker ou podman attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_ENGINE).
MESSAGES
# PRD 041, CA-04 et CS-01 : CONTAINER_SUITE_MAX invalide, avec CONTAINER_SUITE=yes puis no, les quatre types : même refus (64), rien lancé ni écrit
git --git-dir="$ls_c/.git" worktree add -q -b docs/x "$ls_c/docs-x" develop
ls_message_max="CONTAINER_SUITE_MAX invalide : entier de 1 à 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX)."
for ls_suite in yes no; do
  for v in 0 4 02 2.5 -1 +2 '2 ' ' 2' deux '' $'2\n2' "$ls_long" '2;touch marque' '$(touch marque)' '`touch marque`' '*' --help '3 3'; do
    ls_env=("FACTORY_CONTAINER_SUITE=$ls_suite" "FACTORY_CONTAINER_SUITE_MAX=$v")
    ls_nom="$(printf '%s' "${v:0:20}" | tr '\n' '~')"
    verifier "ca04_cs01_lancer fin-issue, CONTAINER_SUITE=$ls_suite, FACTORY_CONTAINER_SUITE_MAX=« $ls_nom » : 64, rien lancé ni écrit" 0 "" ls_cs03 "$ls_message_max" fin-issue 001-01
    verifier "ca04_cs01_lancer avant-fusion, CONTAINER_SUITE=$ls_suite, FACTORY_CONTAINER_SUITE_MAX=« $ls_nom » : 64, rien lancé ni écrit" 0 "" ls_cs03 "$ls_message_max" avant-fusion 001-01
    verifier "ca04_cs01_lancer docs, CONTAINER_SUITE=$ls_suite, FACTORY_CONTAINER_SUITE_MAX=« $ls_nom » : 64, rien lancé ni écrit" 0 "" ls_cs03 "$ls_message_max" docs docs/x
    verifier "ca04_cs01_lancer develop, CONTAINER_SUITE=$ls_suite, FACTORY_CONTAINER_SUITE_MAX=« $ls_nom » : 64, rien lancé ni écrit" 0 "" ls_cs03 "$ls_message_max" develop
  done
done
# PRD 043, CA-02 : une clé du découpage invalide, ou plus de parties que le maximum avec le découpage allumé : 64, message exact, ni moteur, ni journal, ni verrou, ni créneau
ls43_split="CONTAINER_SUITE_SPLIT invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_SPLIT)."
ls43_parts="CONTAINER_SUITE_PARTS invalide : 2 ou 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_PARTS)."
for v in YES oui 1 ''; do
  ls_env=(FACTORY_CONTAINER_SUITE=yes "FACTORY_CONTAINER_SUITE_SPLIT=$v")
  verifier "ca02_lancer fin-issue, FACTORY_CONTAINER_SUITE_SPLIT=« $v » : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_split" fin-issue 001-01
done
for v in 1 4 02 2.5 -1 ' 2' ''; do
  ls_env=(FACTORY_CONTAINER_SUITE=yes "FACTORY_CONTAINER_SUITE_PARTS=$v")
  verifier "ca02_lancer fin-issue, FACTORY_CONTAINER_SUITE_PARTS=« $v » : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_parts" fin-issue 001-01
done
ls_env=(FACTORY_CONTAINER_SUITE=yes FACTORY_CONTAINER_SUITE_SPLIT=yes FACTORY_CONTAINER_SUITE_PARTS=3 FACTORY_CONTAINER_SUITE_MAX=2)
ls43_trop="CONTAINER_SUITE_PARTS invalide : au plus CONTAINER_SUITE_MAX (voir .factory.conf, .factory.local.conf)."
verifier "ca02_lancer fin-issue, découpage allumé, 3 parties, maximum 2 : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_trop" fin-issue 001-01
verifier "ca02_lancer avant-fusion, découpage allumé, 3 parties, maximum 2 : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_trop" avant-fusion 001-01
verifier "ca02_lancer docs, découpage allumé, 3 parties, maximum 2 : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_trop" docs docs/x
verifier "ca02_lancer develop, découpage allumé, 3 parties, maximum 2 : 64, message exact, rien lancé ni écrit" 0 "" ls_cs03 "$ls43_trop" develop
git --git-dir="$ls_c/.git" worktree remove --force "$ls_c/docs-x"; git --git-dir="$ls_c/.git" branch -q -D docs/x
ls_env=(FACTORY_CONTAINER_SUITE=YES)
ls_invalide="CONTAINER_SUITE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE)."
verifier "cs03_lancer avant-fusion : même refus, rien lancé" 0 "" ls_cs03 "$ls_invalide" avant-fusion 001-01
verifier "cs03_lancer develop : même refus, rien lancé" 0 "" ls_cs03 "$ls_invalide" develop
# la valeur lue est celle du dossier de la cible (celui où la suite tournerait), même quand « lancer » part d'un autre dossier
printf 'CONTAINER_SUITE=YES\n' > .factory.conf; gd_ add .factory.conf; gd_ commit -q -m "clé invalide"
cd "$ls_c/develop" || exit 1; ls_env=()
verifier "cs03_.factory.conf invalide du dossier de la cible, lancé depuis develop : 64, rien lancé" 0 "" ls_cs03 "$ls_invalide" fin-issue 001-01

# CS-01 (PRD 040) : numéro vide, 0, négatif, non numérique, hors des processus du test ou du groupe de la suite de tests : aucun signal et le cas échoue.
# « kill » est doublé : même une garde cassée n'enverrait rien.
ls_garde() { (kill() { echo "$*" >> "$racine_tmp/ls.signaux"; }; ls_signaler TERM "$@"); }
ls_signaux_envoyes() { cat "$racine_tmp/ls.signaux" 2>/dev/null; rm -f "$racine_tmp/ls.signaux"; }
ls_refusee() { # ls_refusee <nom du cas> <cible> [groupe]
  local nom="$1"; shift
  rm -f "$racine_tmp/ls.signaux"
  verifier_exact "cs01_signal, $nom : cas en échec" 1 "  ECHEC préparation : aucun signal TERM envoyé
        cible « $1 » refusée" ls_garde "$@"
  verifier_exact "cs01_signal, $nom : aucun signal envoyé" 0 "" ls_signaux_envoyes
}
perl -MPOSIX -e 'setpgid(0, 0); sleep shift' "$LS_LIMITE" "$racine_tmp/ls.du-test" & ls_du_test=$!
perl -MPOSIX -e 'setpgid(0, 0); sleep shift' "$LS_LIMITE" & ls_etranger=$!
perl -e 'sleep shift' "$LS_LIMITE" "$racine_tmp/ls.du-groupe" & ls_du_groupe=$!
ls_jusqu_a "préparation : les deux témoins ont leur groupe" sh -c '[ "$(ps -o pgid= -p "$1" | tr -d " ")" = "$1" ] && [ "$(ps -o pgid= -p "$2" | tr -d " ")" = "$2" ]' sh "$ls_du_test" "$ls_etranger"
ls_refusee "numéro vide" ""
ls_refusee "numéro 0" 0
ls_refusee "numéro négatif" "-$ls_du_test"
ls_refusee "numéro 1 (« -1 » viserait tout)" 1
ls_refusee "numéro non numérique" abc
ls_refusee "deux numéros" "$ls_du_test $ls_du_test"
ls_refusee "texte à évaluer" '$(touch marque)'
ls_refusee "la suite de tests elle-même" "$$"
ls_refusee "processus du groupe de la suite de tests" "$ls_du_groupe"
ls_refusee "processus du groupe de la suite de tests, signal à son groupe" "$ls_du_groupe" groupe
ls_refusee "processus qui n'est pas du test" "$ls_etranger"
verifier_exact "cs01_signal, processus du test dans son groupe : accepté" 0 "" ls_garde "$ls_du_test"
verifier_exact "cs01_signal, processus du test : un seul signal, à lui" 0 "-TERM $ls_du_test" ls_signaux_envoyes
ls_groupe_refuse() { (kill() { [ "$1" = -0 ] || echo "$*" >> "$racine_tmp/ls.signaux"; }; ls_signaler_groupe TERM "$1"); }
for ls_hostile in "" 0 1 -1 abc "$(ls_groupe "$$")"; do
  verifier "cs01_signal à un groupe « $ls_hostile » : cas en échec" 1 "aucun signal TERM envoyé" ls_groupe_refuse "$ls_hostile"
done
verifier_exact "cs01_signal à un groupe refusé : aucun signal envoyé, aucun fichier « marque »" 0 "absent" sh -c 'cat "$1" 2>/dev/null; if [ -e marque ]; then echo présent; else echo absent; fi' sh "$racine_tmp/ls.signaux"
kill "$ls_du_test" "$ls_etranger" "$ls_du_groupe"; wait "$ls_du_test" "$ls_etranger" "$ls_du_groupe" 2>/dev/null # $! : les trois témoins de ce cas

# CA-15 (PRD 040, section 10) : les PRD 021 et 033 disent l'ordre des événements, avec la seule durée de la limite de sécurité
ls_prd() { # ls_prd <PRD> <RG-xx ou CA-xx> <phrase attendue>... : la ligne porte chaque phrase et aucune autre durée que « au moins 120 s »
  local l p
  l="$(lire_depot "$depot" "docs/prd/$1" | grep "^- \*\*$2[ *]")"; shift 2
  for p in "$@"; do [[ "$l" == *"$p"* ]] || { echo "phrase absente : $p"; return 1; }; done
  l="${l//au moins 120 s/}"
  [[ ! "$l" =~ [0-9]+\ (s|secondes?)([^[:alnum:]]|$) && "$l" != *"sans modification"* ]] || { echo "durée ou « sans modification » encore écrits : $l"; return 1; }
}
ls_prd021=021-procedures-deliver-en-scripts.md; ls_prd033=033-suites-detachees-sans-faux-echec.md
ls_limite_prd="(limite de sécurité d'au moins 120 s)"
verifier "ca15_PRD 021 RG-10 : lancer rend la main sans attendre la fin de la suite" 0 "" ls_prd "$ls_prd021" RG-10 "\`lancer\` rend la main sans attendre la fin de la suite, et la suite continue"
verifier "ca15_PRD 021 CA-01 : suite factice qui attend un feu vert, sans attendre sa fin" 0 "" ls_prd "$ls_prd021" CA-01 "une suite factice qui attend un feu vert puis réussit" "rend la main sans attendre la fin de la suite $ls_limite_prd"
verifier "ca15_PRD 021 CA-02 : suite factice qui attend un feu vert" 0 "" ls_prd "$ls_prd021" CA-02 "Given une suite factice qui attend un feu vert" "la suite va à son terme une fois le feu vert donné $ls_limite_prd"
verifier "ca15_PRD 021 CA-03 : refus sans attendre la fin de la suite en cours" 0 "" ls_prd "$ls_prd021" CA-03 "(suite factice qui attend un feu vert)" "code 1, sans attendre la fin de la suite en cours $ls_limite_prd, rien lancé"
verifier "ca15_PRD 033 RG-06 : lancer rend la main sans attendre la fin de la suite" 0 "" ls_prd "$ls_prd033" RG-06 "\`lancer\` rend la main sans attendre la fin de la suite, comme avant."
verifier "ca15_PRD 033 CA-07 : feu vert, sans attendre la fin, et le CA-02 du PRD 021 n'est plus exigé inchangé" 0 "" ls_prd "$ls_prd033" CA-07 "une suite factice qui attend un feu vert" "\`lancer\` a rendu la main sans attendre la fin de la suite $ls_limite_prd, et le cas CA-02 du PRD 021 passe ;"
fi
if section "PRD 035 / issue 035-06 : lancer-suite.sh et la suite en conteneur (deux créneaux, copie du commit : CA-20 à CA-23, CS-06, CS-07)" \
  factory/scripts/lancer-suite.sh factory/scripts/suite-conteneur.sh factory/scripts/fin-issue.sh factory/scripts/verify-clean.sh factory/scripts/lib-suite.sh factory/scripts/lib-config.sh \
  scripts/lancer-suite.sh scripts/suite-conteneur.sh scripts/fin-issue.sh scripts/verify-clean.sh scripts/worktree-issue.sh factory/scripts/worktree-issue.sh scripts/lib-suite.sh factory/scripts/tests factory/scripts/tests/run.sh docs/x docs/prd/001-m.md; then
# lc_* : dépôts jetables « de la factory » (marqueur) en structure bare, vrais scripts, faux docker et faux podman en tête du PATH : aucun vrai moteur n'est atteignable.
# Le build du projet (.factory-verify) et sa suite avec l'historique sont factices ; sur la machine, le build attend le feu vert LC_FEU s'il est donné.
lc_bin="$(mktemp -d "$racine_tmp/lc.XXXXXX")"; faux_moteur "$lc_bin/docker"; faux_moteur "$lc_bin/podman"; mkdir "$lc_bin/tmp"
lc_pret() { # lc_pret : projet commité, conteneur bare, dossiers de develop, de trois issues et d'une branche docs ; on se place dans celui de 001-01
  garde_git lc_pret || return $?
  local n source_
  st_depot; source_="$p"
  gd_ config user.name t; gd_ config user.email t@t; gd_ config commit.gpgsign false
  : > .factory-depot; printf '.factory/\n.factory.local.conf\n' > .gitignore; echo un > suivi.txt
  mkdir -p factory/scripts/tests; printf '#!/usr/bin/env bash\necho "TESTS OK : 2 vérifications"\n' > factory/scripts/tests/run.sh; chmod +x factory/scripts/tests/run.sh
  printf '%s\n' '[ -z "${LC_FEU:-}" ] || bash "$LS_ATTENDRE_FEU" "$LC_FEU" || exit 99; echo "TESTS OK : 3 vérifications"' > .factory-verify
  printf 'void ca10_x() {}\n' > src/test/A.java
  for n in 01 02 03; do issue_id "$p" "001-$n" "En cours" docs/prd/001-m.md "[CA-10]" "[]"; done
  gd_ add -A; gd_ commit -q -m fixtures
  lc_c="$(mktemp -d "$racine_tmp/lcc.XXXXXX")/cont"
  "$source_/scripts/worktree-issue.sh" initialiser "$source_" "$lc_c" >/dev/null 2>&1 || return 1
  git --git-dir="$lc_c/.git" remote remove origin
  git --git-dir="$lc_c/.git" config user.name t; git --git-dir="$lc_c/.git" config user.email t@t; git --git-dir="$lc_c/.git" config commit.gpgsign false
  git --git-dir="$lc_c/.git" worktree add -q "$lc_c/develop" develop
  for n in 01 02 03; do git --git-dir="$lc_c/.git" worktree add -q -b "feat/001-$n-x" "$lc_c/feat-001-$n-x" develop; done
  git --git-dir="$lc_c/.git" worktree add -q -b docs/x "$lc_c/docs-x" develop
  lc_c="$(cd "$lc_c" && pwd -P)"
  cd "$lc_c/feat-001-01-x" || return 1
  lc_sha="$(git rev-parse HEAD)"; lc_court="$(git rev-parse --short HEAD)"; lc_creneaux="$lc_c/.git/factory-suite.creneaux"
  : > "$lc_bin/appels"; rm -rf "$lc_bin/tmp"; mkdir "$lc_bin/tmp"
}
# lc [VARIABLE=valeur...] <commande...> : CONTAINER_SUITE=yes, faux moteurs, dossier temporaire à soi
lc() { env "PATH=$lc_bin:$PATH" "TMPDIR=$lc_bin/tmp" "FAUX_JOURNAL=$lc_bin/appels" 'FAUX_VERIFY_SORTIE=Tests : TESTS OK : 5 vérifications\nVERIFY OK\n' FACTORY_CONTAINER_SUITE=yes FACTORY_REUSE_SUITE_RESULT=no "$@"; }
lc_journal() { # lc_journal <type> [id d'issue, défaut 001-01]
  case "$1" in
    docs) printf '%s/docs-x/.factory/suites/docs-x-%s-docs.log' "$lc_c" "$lc_court" ;;
    develop) printf '%s/develop/.factory/suites/develop-%s-develop.log' "$lc_c" "$lc_court" ;;
    *) printf '%s/feat-%s-x/.factory/suites/%s-%s-%s.log' "$lc_c" "${2:-001-01}" "${2:-001-01}" "$lc_court" "$1" ;;
  esac
}
lc_jusqu_a() { ls_jusqu_a "$*" "$@"; } # lc_jusqu_a <commande>
lc_fini() { lc_jusqu_a grep -q '^SUITE FIN : ' "$1"; } # lc_fini <journal>
lc_rien_tenu() { [ ! -e "$lc_c/.git/factory-suite.lock" ] && [ ! -e "$lc_creneaux/1" ] && [ ! -e "$lc_creneaux/2" ] && [ ! -e "$lc_creneaux/3" ]; }
lc_libre() { lc_jusqu_a lc_rien_tenu; }
lc_normal() { sed -E 's/factory-suite-[0-9a-f]{12}/factory-suite-X/g' "$@"; }
lc_runs() { sed -n 's/^docker run .* suite-conteneur //p' "$lc_bin/appels"; }
lc_date='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}'
lc_lancee() { echo "SUITE LANCÉE : $1 $2 sur $lc_court ; journal : $(lc_journal "$1" "$2")"; }
lc_vide() { [ -z "$(ls -A "$lc_bin/tmp")" ] || { ls -A "$lc_bin/tmp"; return 1; }; }

# CA-27 (PRD 021) : la copie du commit porte la base de l'issue, donc le contrôle du bit exécutable y voit le même changement que dans le dossier de l'issue
lc_pret
chmod -x factory/scripts/tests/run.sh; gd_ add -A; gd_ commit -q -m "bit retiré"
lc_court="$(git rev-parse --short HEAD)"
(cd "$lc_c/develop" && echo deux > apres.txt && gd_ add -A && gd_ commit -q -m "develop avance après la création de la branche")
lc_cas27() { # lancer fin-issue 001-01, puis les deux dernières lignes de son journal
  local j; j="$(lc_journal fin-issue)"
  lc scripts/lancer-suite.sh lancer fin-issue 001-01 > "$lc_bin/out" 2>&1 || { cat "$lc_bin/out"; return 1; }
  lc_fini "$j" && lc_libre || { echo "pas fini"; return 1; }
  tail -n 2 "$j"
}
verifier_exact "ca27_lancer fin-issue en conteneur, develop avancé depuis la branche : un bit exécutable retiré par la branche est refusé dans la copie" 0 "FIN-ISSUE ECHEC : bit exécutable changé : factory/scripts/tests/run.sh (100755 => 100644) ; à corriger, ou à lister dans les Notes de l'issue (« Mode autorisé : <chemin> <ancien> => <nouveau> »)
SUITE FIN : ECHEC (code 1)" lc_cas27
lc_pret
for lc_ref in develop main master; do ! git show-ref -q --verify "refs/heads/$lc_ref" || gd_ branch -m "$lc_ref" "sans-base-$lc_ref"; done
verifier_exact "ca27_lancer fin-issue en conteneur, base de l'issue non résolue : aucune référence créée dans la copie, fin-issue.sh refuse" 0 "FIN-ISSUE ECHEC : base de l'issue introuvable (contrôle du bit exécutable)
SUITE FIN : ECHEC (code 1)" lc_cas27

# CA-20 : chaque type passe par le conteneur, dans l'ordre de RG-17
lc_pret
lc_fin_issue="Commit vérifié : $lc_sha
SUITE EN CONTENEUR : factory-suite-X
Tests : TESTS OK : 5 vérifications
VERIFY OK
OK     001-01-x.md: 1 critère(s), tous couverts
FIN-ISSUE OK 001-01 $lc_court : 5 tests, 0 échec, 0 ignoré ; suite en conteneur"
lc_historique="SUITE EN CONTENEUR : factory-suite-X
TESTS OK : 1 vérifications"
lc_develop="SUITE EN CONTENEUR : factory-suite-X
Tests : TESTS OK : 5 vérifications
VERIFY OK"
lc_cas20() { # lc_cas20 <type> <cible> <journal attendu sans la ligne de fin> <commandes des « run » attendues> [VARIABLE=valeur...]
  local type="$1" cible="$2" journal="$3" runs="$4" args fin="SUITE FIN : ${lc_verdict:-OK}"; shift 4
  : > "$lc_bin/appels"; args=("$type"); [ "$type" = develop ] || args+=("$cible")
  lc "$@" scripts/lancer-suite.sh lancer "${args[@]}" > "$lc_bin/out" 2>&1 || { cat "$lc_bin/out"; return 1; }
  [ "$(cat "$lc_bin/out")" = "$(lc_lancee "$type" "$cible")" ] || { cat "$lc_bin/out"; return 1; }
  lc_fini "$(lc_journal "$type" "$cible")" && lc_libre || { echo "pas fini"; cat "$(lc_journal "$type" "$cible")"; return 1; }
  [ "$(lc_normal "$(lc_journal "$type" "$cible")")" = "$journal
$fin" ] || { echo "journal :"; cat "$(lc_journal "$type" "$cible")"; return 1; }
  [ "$(lc_runs)" = "$runs" ] || { echo "runs : $(lc_runs)"; return 1; }
  lc_vide
}
verifier "ca20_fin-issue : un run (verify-clean), journal et SUITE FIN : OK, rien ne reste" 0 "" lc_cas20 fin-issue 001-01 "$lc_fin_issue" "scripts/verify-clean.sh --"
verifier "ca20_avant-fusion : deux runs, le build puis l'historique" 0 "" lc_cas20 avant-fusion 001-01 "$lc_fin_issue
$lc_historique" "scripts/verify-clean.sh --
factory/scripts/tests/run.sh"
verifier "ca20_docs : un run de la suite avec l'historique" 0 "" lc_cas20 docs docs/x "$lc_historique" "factory/scripts/tests/run.sh"
verifier "ca20_develop : un run de verify-clean" 0 "" lc_cas20 develop develop "$lc_develop" "scripts/verify-clean.sh"
lc_verdict="ECHEC (code 1)"
verifier "ca20_develop en échec dans le conteneur : SUITE FIN : ECHEC (code 1)" 0 "" lc_cas20 develop develop "SUITE EN CONTENEUR : factory-suite-X
rouge" "scripts/verify-clean.sh" FAUX_RUN_CODE=1 'FAUX_VERIFY_SORTIE=rouge\n'
verifier "ca20_avant-fusion, build en échec : l'historique ne tourne pas" 0 "" lc_cas20 avant-fusion 001-01 "Commit vérifié : $lc_sha
SUITE EN CONTENEUR : factory-suite-X
rouge
OK     001-01-x.md: 1 critère(s), tous couverts
FIN-ISSUE ECHEC : build en échec (code 1) ; nombre de tests ignorés illisible dans le résumé (« rien »), aucun succès annoncé" "scripts/verify-clean.sh --" FAUX_RUN_CODE=1 'FAUX_VERIFY_SORTIE=rouge\n'
lc_verdict=""
lc_avis="AVIS CONTAINER_SUITE : image absente (scripts/suite-conteneur.sh construire) ; la suite tourne sur la machine (une seule suite à la fois).
SUITE SUR LA MACHINE : image absente (scripts/suite-conteneur.sh construire)"
verifier "ca20_docs, image absente : l'avis est dans le journal, la suite tourne sur la machine" 0 "" lc_cas20 docs docs/x "$lc_avis
TESTS OK : 2 vérifications" "" FAUX_IMAGE=1

# CA-23 : dans le conteneur, la suite s'exécute directement
verifier "ca23_lancer develop dans le conteneur : suite directe, aucun appel au moteur, aucun créneau" 0 "" lc_cas20 develop develop "Tests : TESTS OK : 3 vérifications
VERIFY OK" "" FACTORY_EN_CONTENEUR=1
verifier "ca23_lancer develop dans le conteneur : le moteur n'est pas appelé" 0 "" test ! -s "$lc_bin/appels"
verifier "ca23_lancer avant-fusion dans le conteneur : suite directe" 0 "" lc_cas20 avant-fusion 001-01 "Commit vérifié : $lc_sha
Tests : TESTS OK : 3 vérifications
VERIFY OK
OK     001-01-x.md: 1 critère(s), tous couverts
FIN-ISSUE OK 001-01 $lc_court : 3 tests, 0 échec, 0 ignoré
TESTS OK : 2 vérifications" "" FACTORY_EN_CONTENEUR=1
verifier "ca23_lancer avant-fusion dans le conteneur : le moteur n'est pas appelé" 0 "" test ! -s "$lc_bin/appels"

# CA-21 : deux créneaux, une cible au plus une fois, libération, reprise ; le verrou unique hors conteneur
lc_pret
lc_attend() { lc "FAUX_RUN_ATTENTE=$lc_bin/signal.$1" "$lc_c/feat-$1-x/scripts/lancer-suite.sh" lancer fin-issue "$1"; } # lc_attend <issue> : suite dont le conteneur attend son signal
lc_signal() { : > "$lc_bin/signal.$1"; }
lc_signaux_neufs() { rm -f "$lc_bin"/signal.*; }
lc_une_seule_ligne() { head -c 1500 | tr '\n' '|'; }
lc_pret_ou_fini() { [ -e "$lc_bin/signal.$1.pret" ] || grep -q '^SUITE FIN : ' "$2"; }
# lc_preparer <issue> <commande de lancement...> : la suite est lancée et son conteneur attend son signal ; sinon échec « préparation » avec la sortie et le journal (RG-05)
lc_preparer() {
  local issue="$1" sortie code journal; shift
  sortie="$("$@" 2>&1)"; code=$?; sortie="$(lc_une_seule_ligne <<<"$sortie")"
  journal="$(lc_journal fin-issue "$issue")"
  [ "$code" -eq 0 ] || ls_arret "préparation : lancer fin-issue $issue" "code $code ; sortie : $sortie"
  ls_jusqu_a "préparation : le conteneur de $issue ou la fin de sa suite (sortie : $sortie)" lc_pret_ou_fini "$issue" "$journal"
  [ -e "$lc_bin/signal.$issue.pret" ] || ls_arret "préparation : la suite de $issue s'est arrêtée avant le conteneur" "sortie du premier lancer : $sortie ; journal : $(lc_une_seule_ligne < "$journal")"
}
lc_refus_cible() { # lc_refus_cible <issue> <commande...> : code 1 et le refus qui nomme la suite de cette cible
  local cible="$1" sortie code; shift
  sortie="$("$@" 2>&1)" code=$?
  [ "$code" -eq 1 ] && [[ "$sortie" =~ ^SUITE\ REFUSÉE\ :\ une\ suite\ tourne\ déjà\ \(fin-issue\ $cible\ sur\ $lc_court,\ lancée\ le\ $lc_date\)$ ]] && return 0
  echo "code $code ; $sortie"; return 1
}
lc_etat_depot() { find "$lc_c" -path "$lc_c/.git" -prune -o -print | LC_ALL=C sort; ls "$lc_c/.git" | grep factory-suite; ls "$lc_creneaux" 2>/dev/null; cat "$lc_creneaux"/* 2>/dev/null; true; }
lc_signaux_neufs
verifier_exact "ca21_premier lancer : SUITE LANCÉE, la main est rendue" 0 "$(lc_lancee fin-issue 001-01)" lc_attend 001-01
verifier "ca21_même cible une seconde fois (un créneau libre) : refus" 0 "" lc_refus_cible 001-01 lc_attend 001-01
verifier_exact "ca21_second lancer, autre cible : SUITE LANCÉE" 0 "$(lc_lancee fin-issue 001-02)" lc_attend 001-02
verifier_exact "ca21_dossier des créneaux en 700, créneaux en 600" 0 "drwx------ -rw------- -rw-------" sh -c 'echo "$(ls -ld "$1" | cut -c1-10) $(ls -l "$1/1" | cut -c1-10) $(ls -l "$1/2" | cut -c1-10)"' sh "$lc_creneaux"
verifier_exact "ca21_les suites en conteneur ne prennent pas le verrou des suites sur la machine" 0 "" sh -c 'ls "$1" | grep -x factory-suite.lock; true' sh "$lc_c/.git"
lc_jusqu_a test -e "$lc_bin/signal.001-01.pret"; lc_jusqu_a test -e "$lc_bin/signal.001-02.pret"
lc_avant="$(lc_etat_depot)"
verifier_exact "ca21_troisième lancer : refus exact, code 1" 1 "SUITE REFUSÉE : 2 suites en conteneur déjà en cours" lc_attend 001-03
verifier_exact "ca21_ce refus n'a rien écrit" 0 "$lc_avant" lc_etat_depot
verifier "ca21_etat d'une suite en conteneur : en cours, code 3" 3 "^SUITE EN COURS : fin-issue 001-02 sur $lc_court, lancée le $lc_date ; journal : $(lc_journal fin-issue 001-02)\$" lc scripts/lancer-suite.sh etat fin-issue 001-02
lc_etat_deux() { local s code; s="$(lc scripts/lancer-suite.sh etat)"; code=$?; [ "$code" -eq 3 ] && [ "$(printf '%s\n' "$s" | sed -E 's/^SUITE EN COURS : fin-issue (001-0[12]) .*/\1/' | LC_ALL=C sort | tr '\n' ' ')" = "001-01 001-02 " ] || { echo "code $code ; $s"; return 1; }; }
verifier "ca21_etat sans argument : les deux suites en cours, code 3" 0 "" lc_etat_deux
verifier "ca21_une suite sur la machine reste permise pendant que deux conteneurs tournent" 0 "^SUITE LANCÉE : docs " lc FACTORY_CONTAINER_SUITE=no scripts/lancer-suite.sh lancer docs docs/x
lc_fini "$(lc_journal docs docs/x)"
verifier "ca21_hors conteneur, une cible déjà dans un créneau est refusée" 0 "" lc_refus_cible 001-01 lc FACTORY_CONTAINER_SUITE=no scripts/lancer-suite.sh lancer fin-issue 001-01
lc_signal 001-01; lc_fini "$(lc_journal fin-issue 001-01)"; lc_jusqu_a test ! -e "$lc_creneaux/1"
verifier_exact "ca21_le signal libère le créneau : un nouveau lancer est accepté" 0 "$(lc_lancee fin-issue 001-03)" lc_attend 001-03
lc_signal 001-02; lc_signal 001-03; lc_libre
verifier "ca21_toutes les suites finies : aucun créneau, aucune copie" 0 "" lc_vide
lc_cas20 develop develop "SUITE EN CONTENEUR : factory-suite-X
rouge" "scripts/verify-clean.sh" FAUX_RUN_CODE=1 'FAUX_VERIFY_SORTIE=rouge\n' >/dev/null 2>&1
verifier "ca21_après un échec, aucun créneau tenu" 0 "" lc_rien_tenu
# Processus disparu : créneaux périmés repris avec un avis
lc_mort="$(sh -c 'echo $$')"
for lc_n in 1 2; do printf 'pid %s\ntype develop\ncible develop\nsha abc1234\ndate 2026-01-02T03:04:05\njournal /nulle/part/x.log\n' "$lc_mort" > "$lc_creneaux/$lc_n"; done
lc_signaux_neufs; lc_signal 001-01
verifier_exact "ca21_créneaux d'un processus disparu : repris avec un avis, puis SUITE LANCÉE" 0 "Créneau périmé repris : develop develop sur abc1234 (processus terminé)
Créneau périmé repris : develop develop sur abc1234 (processus terminé)
$(lc_lancee fin-issue 001-01)" lc_attend 001-01
lc_libre
# Suite tuée par KILL (CA-04 du PRD 040) : la préparation est contrôlée avant le signal, la suite orpheline est finie avant de relancer
lc_orpheline_finie() { [ ! -e "$lc_creneaux/1.conteneur" ] && ! kill -0 -- "-$1" 2>/dev/null; } # lc_orpheline_finie <groupe de la suite>
lc_cas_kill() { # lc_cas_kill [VARIABLE=valeur...] : code 0 si le créneau de la suite tuée est repris au lancer suivant
  local pid pid_conteneur="" groupe sortie code
  lc_signaux_neufs
  lc_preparer 001-01 lc "$@" "FAUX_RUN_ATTENTE=$lc_bin/signal.001-01" "$lc_c/feat-001-01-x/scripts/lancer-suite.sh" lancer fin-issue 001-01
  pid="$(sed -n 's/^pid //p' "$lc_creneaux/1" 2>/dev/null)"
  [ ! -f "$lc_creneaux/1.conteneur" ] || read -r _ _ pid_conteneur _ < "$lc_creneaux/1.conteneur"
  groupe="$(ls_groupe "$pid_conteneur")"
  ls_cible_sure "$pid" && ls_numero "$groupe" || ls_arret "préparation : la suite tient un créneau et attend dans le conteneur" "processus « $pid », groupe « $groupe » ; journal : $(lc_une_seule_ligne < "$(lc_journal fin-issue 001-01)")"
  ls_signaler KILL "$pid" || return 1
  ls_jusqu_a "la mort de la suite tuée" ls_disparu "$pid"
  lc_signal 001-01
  ls_jusqu_a "la fin de la suite orpheline" lc_orpheline_finie "$groupe"
  sortie="$(lc_attend 001-01 2>&1)"; code=$?
  [ "$code" -eq 0 ] && [ "${sortie%%$'\n'*}" = "Créneau périmé repris : fin-issue 001-01 sur $lc_court (processus terminé)" ] || { echo "code $code ; $sortie"; return 1; }
  lc_libre
}
verifier "ca04_ca21_suite tuée par KILL : son créneau est repris au lancer suivant" 0 "" lc_cas_kill
rm -rf "$lc_bin/tmp"; mkdir "$lc_bin/tmp" # la copie d'une suite tuée par KILL reste
# CA-05 (PRD 040) : préparation rendue impossible (« run » refusé : la suite finit sur la machine sans conteneur) ; « kill » doublé relève tout signal
lc_sans_preparation() {
  local sortie code
  rm -f "$lc_bin/signaux"
  sortie="$(kill() { if [ "$1" = -0 ]; then builtin kill "$@"; else echo "$*" >> "$lc_bin/signaux"; fi; }; lc_cas_kill FAUX_RUN_REFUS=125 2>&1)"; code=$?
  [ "$code" -eq 1 ] && [[ "$sortie" == "préparation : la suite de 001-01 s'est arrêtée avant le conteneur : sortie du premier lancer : $(lc_lancee fin-issue 001-01)| ; journal : "*"SUITE SUR LA MACHINE"*"SUITE FIN : OK|" ]] \
    && [ ! -e "$lc_bin/signaux" ] && return 0
  echo "code $code ; $sortie ; signaux : $(cat "$lc_bin/signaux" 2>/dev/null)"; return 1
}
verifier "ca05_préparation impossible : échec « préparation » avec la sortie du premier lancer et le journal, aucun signal" 0 "" lc_sans_preparation
lc_libre
# Interruption de la suite (TERM) : conteneur supprimé, créneau rendu, aucune copie ne reste
lc_signaux_neufs; : > "$lc_bin/appels"
lc_preparer 001-01 lc_attend 001-01
lc_pid="$(sed -n 's/^pid //p' "$lc_creneaux/1")"; ls_signaler TERM "$lc_pid"
lc_libre
# Sans feu vert, le faux conteneur ne finit que supprimé, ou en abandonnant : sa trace dirait que la suite l'a attendu.
verifier "ca03_ca21_suite interrompue : créneau rendu sans attendre la fin du conteneur (aucune trace d'abandon)" 0 "" test ! -e "$lc_bin/signal.001-01.abandon"
verifier "ca03_ca21_suite interrompue : le conteneur est supprimé par son nom" 0 "" grep -qE '^docker rm -f factory-suite-[0-9a-f]{12}$' "$lc_bin/appels"
verifier "ca21_suite interrompue : aucune copie ne reste" 0 "" lc_vide
# Lancements simultanés : jamais plus de deux, jamais deux fois la même cible
lc_simultanes() { # lc_simultanes <issue...> : lancer en même temps ; écrit le nombre de lancées et de refus, puis libère tout
  local n i=0; lc_signaux_neufs; rm -f "$lc_bin"/sim.*
  for n in "$@"; do i=$((i + 1)); lc_attend "$n" > "$lc_bin/sim.$i" 2>&1 & done; wait
  echo "$(cat "$lc_bin"/sim.* | grep -c '^SUITE LANCÉE') $(cat "$lc_bin"/sim.* | grep -c '^SUITE REFUSÉE')"
  for n in "$@"; do lc_signal "$n"; done; lc_libre
}
verifier_exact "ca21_trois lancer simultanés : deux lancées, un refus" 0 "2 1" lc_simultanes 001-01 001-02 001-03
verifier_exact "ca21_deux lancer simultanés de la même cible : une lancée, un refus" 0 "1 1" lc_simultanes 001-01 001-01
# Hors conteneur (no, puis repli) : verrou unique, comme avant
for lc_v in "FACTORY_CONTAINER_SUITE=no" "FAUX_IMAGE=1"; do
  lc_pret
  lc "$lc_v" "LC_FEU=$lc_bin/feu" scripts/lancer-suite.sh lancer fin-issue 001-01 >/dev/null 2>&1
  verifier "ca21_$lc_v : le second lancer est refusé (verrou unique)" 0 "" lc_refus_cible 001-01 lc "$lc_v" scripts/lancer-suite.sh lancer fin-issue 001-02
  verifier "ca21_$lc_v : aucun créneau" 1 "" test -e "$lc_creneaux"
  : > "$lc_bin/feu"; lc_fini "$(lc_journal fin-issue 001-01)"; lc_libre; rm -f "$lc_bin/feu"
done
# Créneau accordé puis « run » refusé : la suite ne passe sur la machine que si le verrou des suites sur la machine est libre
lc_pret
lc FACTORY_CONTAINER_SUITE=no "LC_FEU=$lc_bin/feu" "$lc_c/feat-001-02-x/scripts/lancer-suite.sh" lancer fin-issue 001-02 >/dev/null 2>&1
lc FAUX_RUN_REFUS=125 scripts/lancer-suite.sh lancer fin-issue 001-01 >/dev/null 2>&1; lc_fini "$(lc_journal fin-issue 001-01)"
verifier "ca21_repli depuis un créneau, une suite tient déjà la machine : refusée, rien lancé sur la machine" 0 "" sh -c 'grep -qE "^SUITE REFUSÉE : une suite tourne déjà \(fin-issue 001-02 " "$1" && ! grep -q "TESTS OK" "$1" && [ "$(tail -n 1 "$1")" = "SUITE FIN : ECHEC (code 1)" ]' sh "$(lc_journal fin-issue 001-01)"
: > "$lc_bin/feu"; lc_fini "$(lc_journal fin-issue 001-02)"; lc_libre; rm -f "$lc_bin/feu"
lc FAUX_RUN_REFUS=125 "LC_FEU=$lc_bin/feu" scripts/lancer-suite.sh lancer avant-fusion 001-01 >/dev/null 2>&1
lc_jusqu_a test -e "$lc_c/.git/factory-suite.lock"
verifier "ca21_repli depuis un créneau : la suite tient le verrou de la machine, une autre est refusée" 0 "" sh -c 'cd "$1/feat-001-02-x" && FACTORY_CONTAINER_SUITE=no scripts/lancer-suite.sh lancer fin-issue 001-02 | grep -q "^SUITE REFUSÉE : une suite tourne déjà (avant-fusion 001-01 "' sh "$lc_c"
lc_une_ligne() { [ "$(lc scripts/lancer-suite.sh etat | grep -c '^SUITE EN COURS : avant-fusion 001-01 ')" -eq 1 ]; }
verifier "ca21_etat : cette suite, qui tient créneau et verrou, n'est dite qu'une fois" 0 "" lc_une_ligne
: > "$lc_bin/feu"; lc_fini "$(lc_journal avant-fusion 001-01)"
verifier "ca21_repli à chaque étape d'avant-fusion : les deux étapes passent, verrou et créneau rendus" 0 "" lc_libre
verifier_exact "ca21_son journal finit bien" 0 "SUITE FIN : OK" tail -n 1 "$(lc_journal avant-fusion 001-01)"
rm -f "$lc_bin/feu"
verifier "ca21_LANCER_SUITE_CRENEAU forgée : suite-conteneur.sh refuse, rien lancé sur la machine" 1 "^SUITE REFUSÉE : emplacement du créneau non sûr\$" sh -c 'PATH="$1:$PATH" FAUX_JOURNAL="$1/appels" FAUX_IMAGE=1 LANCER_SUITE_CRENEAU=/etc/passwd scripts/suite-conteneur.sh historique 2>/dev/null >/dev/null; c=$?; PATH="$1:$PATH" FAUX_JOURNAL="$1/appels" FAUX_IMAGE=1 LANCER_SUITE_CRENEAU=/etc/passwd scripts/suite-conteneur.sh historique 2>&1 | grep "^SUITE REFUSÉE\|TESTS OK"; exit $c' sh "$lc_bin"

# RG-18 : une branche qui n'a pas les scripts de cette version lancerait son build sur la machine : elle ne prend pas de créneau mais le verrou de la machine
lc_raison_ancienne="branche sans les scripts de la suite en conteneur de cette version"
lc_ancienne() { # lc_ancienne <issue> <commande qui rend la branche ancienne> : commit dans la branche, puis lancer depuis une branche à jour
  garde_git lc_ancienne || return $?
  local d="$lc_c/feat-$1-x" journal s
  (cd "$d" && eval "$2" && git add -A && git commit -qm ancienne) || return 1
  : > "$lc_bin/appels"; rm -f "$lc_bin/feu"
  s="$(lc "LC_FEU=$lc_bin/feu" scripts/lancer-suite.sh lancer fin-issue "$1" 2>&1)" || { echo "$s"; return 1; }
  journal="$d/.factory/suites/$1-$(git -C "$d" rev-parse --short HEAD)-fin-issue.log"
  [ -e "$lc_c/.git/factory-suite.lock" ] && [ ! -e "$lc_creneaux/1" ] && [ ! -e "$lc_creneaux/2" ] || { echo "verrou attendu, sans créneau : $(ls "$lc_c/.git" "$lc_creneaux" 2>&1)"; : > "$lc_bin/feu"; return 1; }
  : > "$lc_bin/feu"; lc_fini "$journal"; lc_libre; rm -f "$lc_bin/feu"
  ! grep -q '^docker run' "$lc_bin/appels" && grep -qx "SUITE SUR LA MACHINE : $lc_raison_ancienne" "$journal" && [ "$(tail -n 1 "$journal")" = "SUITE FIN : OK" ] || { cat "$journal"; return 1; }
}
lc_pret
verifier "ca21_branche sans lib-suite.sh : verrou de la machine, aucun créneau, aucun conteneur" 0 "" lc_ancienne 001-02 'git rm -q factory/scripts/lib-suite.sh scripts/lib-suite.sh'
verifier "ca21_branche d'un autre protocole de créneaux : de même" 0 "" lc_ancienne 001-03 'sed "s/^SUITE_PROTOCOLE=.*/SUITE_PROTOCOLE=0/" factory/scripts/lib-suite.sh > s && cat s > factory/scripts/lib-suite.sh && rm s'

# D-168 : le créneau reste pris tant que son conteneur vit, lanceur tué par KILL compris. Durée maximale de 3 minutes : au-delà des limites de sécurité, et le minuteur d'un lancement tué ne survit pas longtemps à la suite.
lc_pret
lc_signaux_neufs; : > "$lc_bin/ps"
lc_registre="$lc_creneaux/1.conteneur"
lcp() { lc "FAUX_PS_FICHIER=$lc_bin/ps" FACTORY_CONTAINER_SUITE_TIMEOUT=3 "$@"; }
lc_tenu() { lcp "FAUX_RUN_ATTENTE=$lc_bin/signal.$1" "$lc_c/feat-$1-x/scripts/lancer-suite.sh" lancer fin-issue "$1"; } # lc_tenu <issue>
lc_deux="SUITE REFUSÉE : 2 suites en conteneur déjà en cours"
lc_preparer 001-01 lc_tenu 001-01
verifier "ca21_conteneur d'une suite en créneau : moteur, nom, processus et échéance notés en 600" 0 "" sh -c 'grep -qxE "docker factory-suite-[0-9a-f]{12} [0-9]+ [0-9]+" "$1" && [ "$(ls -l "$1" | cut -c1-10)" = -rw------- ]' sh "$lc_registre"
lc_nom="" lc_pid_suite=""; [ ! -f "$lc_registre" ] || read -r _ lc_nom lc_pid_suite _ < "$lc_registre"
lc_pid="$(sed -n 's/^pid //p' "$lc_creneaux/1")"; ls_signaler KILL "$lc_pid" && ls_jusqu_a "la mort du lanceur tué" ls_disparu "$lc_pid"
lc_preparer 001-02 lc_tenu 001-02
verifier_exact "ca21_lanceur tué par KILL, suite-conteneur.sh vivant : le créneau reste pris, jamais un troisième conteneur" 1 "$lc_deux" lc_tenu 001-03
verifier "ca21_lanceur tué par KILL : la même cible est refusée" 0 "" lc_refus_cible 001-01 lc_tenu 001-01
# Toute la chaîne tuée : seul le conteneur reste, il se voit par « ps »
printf '%s\n' "$lc_nom" > "$lc_bin/ps"
ls_signaler KILL "$lc_pid_suite" groupe && ls_jusqu_a "la mort de suite-conteneur.sh" ls_disparu "$lc_pid_suite"
verifier_exact "ca21_toute la suite tuée, conteneur encore là : le créneau reste pris" 1 "$lc_deux" lc_tenu 001-03
verifier_exact "ca21_moteur qui ne répond plus avant l'échéance : le créneau reste pris" 1 "$lc_deux" lcp FAUX_PS_CODE=1 "$lc_c/feat-001-03-x/scripts/lancer-suite.sh" lancer fin-issue 001-03
: > "$lc_bin/ps"
verifier "ca21_conteneur disparu : le créneau est repris avec son avis" 0 "^Créneau périmé repris : fin-issue 001-01 sur $lc_court \(processus terminé\)\$" lc_tenu 001-03
lc_signal 001-02; lc_signal 001-03; lc_libre
verifier "ca21_suites finies, conteneurs disparus : plus rien de noté" 0 "" sh -c '! ls "$1" | grep -q conteneur' sh "$lc_creneaux"
# Registre posé à la main : lanceur et suite-conteneur.sh disparus
lc_mort="$(sh -c 'echo $$')"
lc_pose() { # lc_pose <échéance> : créneau 1 d'un processus disparu et son conteneur factory-suite-222222222222
  printf 'pid %s\ntype develop\ncible develop\nsha abc1234\ndate 2026-01-02T03:04:05\njournal /nulle/part/x.log\n' "$lc_mort" > "$lc_creneaux/1"
  printf 'docker factory-suite-222222222222 %s %s\n' "$lc_mort" "$1" > "$lc_registre"
}
lc_repris="^Créneau périmé repris : develop develop sur abc1234 \(processus terminé\)\$"
lc_lance_apres() { # lc_lance_apres [VARIABLE=valeur...] : un lancer, puis attente de sa fin ; sa sortie
  local s code
  s="$(lcp "$@" "$lc_c/feat-001-01-x/scripts/lancer-suite.sh" lancer fin-issue 001-01 2>&1)"; code=$?
  lc_fini "$(lc_journal fin-issue 001-01)"
  printf '%s\n' "$s"; return "$code"
}
lc_suite_finie() { ls_disparu "$(sed -n 's/^pid //p' "$lc_creneaux/1")"; } # moteur muet : le créneau reste noté, seul son processus finit
lc_pose 1000000000; : > "$lc_bin/ps"
verifier "ca21_échéance passée, moteur qui ne répond pas : le créneau est repris (jamais bloqué)" 0 "$lc_repris" lc_lance_apres FAUX_PS_CODE=1
lc_jusqu_a lc_suite_finie; rm -f "$lc_registre"
printf 'factory-suite-222222222222\n' > "$lc_bin/ps"; lc_pose 1000000000; : > "$lc_bin/appels"
lc_occupe_apres_echeance() { local s; s="$(lc_lance_apres)"; ! grep -q "Créneau périmé repris" <<<"$s" && [ -e "$lc_registre" ] && grep -qx 'docker rm -f factory-suite-222222222222' "$lc_bin/appels" || { echo "$s"; return 1; }; }
verifier "ca21_échéance passée, conteneur toujours là : sa suppression est demandée, le créneau reste pris" 0 "" lc_occupe_apres_echeance
: > "$lc_bin/ps"
verifier "ca21_puis le conteneur disparaît : créneau repris" 0 "$lc_repris" lc_lance_apres
lc_libre
# Fin d'une suite alors que le moteur ne répond plus : rien ne prouve que le conteneur a disparu
lcp FAUX_PS_CODE=1 "$lc_c/feat-001-01-x/scripts/lancer-suite.sh" lancer fin-issue 001-01 >/dev/null 2>&1; lc_fini "$(lc_journal fin-issue 001-01)"
lc_jusqu_a lc_suite_finie
verifier "ca21_moteur qui ne répond pas à la fin de la suite : créneau et conteneur restent notés" 0 "" test -e "$lc_registre" -a -e "$lc_creneaux/1"
verifier "ca21_moteur qui répond de nouveau, conteneur absent : repris au lancer suivant" 0 "^Créneau périmé repris : fin-issue 001-01 " lc_lance_apres
lc_libre
# Chaîne orpheline : son créneau n'est plus tenu, elle ne démarre aucun conteneur
lc_pose 1000000000; rm -f "$lc_registre"
lc_orpheline() {
  local s code; : > "$lc_bin/appels"
  s="$(lc "LANCER_SUITE_CRENEAU=$lc_creneaux/1" "LANCER_SUITE_PID=$lc_mort" scripts/suite-conteneur.sh historique 2>&1)"; code=$?
  [ "$code" -eq 1 ] && [ "$s" = "SUITE REFUSÉE : le créneau n'est plus tenu par cette suite" ] && ! grep -q '^docker run' "$lc_bin/appels" && [ ! -e "$lc_registre" ] || { echo "code $code ; $s"; return 1; }
}
verifier "ca21_lanceur disparu avant le démarrage du conteneur : suite-conteneur.sh n'en démarre aucun" 0 "" lc_orpheline
# CS-06 : le registre est une donnée
lc_pose 1000000000; printf '%s\n' 'docker $(touch marque) 1 1' > "$lc_registre"
lc_registre_hostile() { local s; s="$(lc_lance_apres)" && grep -q '^Créneau périmé repris' <<<"$s" && [ ! -e marque ] && [ ! -e "$lc_c/feat-001-01-x/marque" ] || { echo "$s"; return 1; }; }
verifier "cs06_registre de conteneur hostile : lu comme du texte, créneau repris, rien exécuté" 0 "" lc_registre_hostile
lc_libre; rm -f "$lc_registre"

# CA-22 : après le retour de « lancer », rien de ce que fait la session n'atteint la suite
lc_pret
printf 'END_ISSUE_BUILD_ARGUMENTS=-Plocal\n' > .factory.local.conf
rm -f "$lc_bin"/signal.* "$lc_bin/lecture"; mkdir -p "$lc_bin/cap"
lc_ca22="$(lc "FAUX_RUN_ATTENTE=$lc_bin/signal.s" "FAUX_LECTURE=$lc_bin/lecture" "FAUX_CAPTURE=$lc_bin/cap" scripts/lancer-suite.sh lancer avant-fusion 001-01 2>&1)"
lc_garde="$lc_bin/journal-garde"; rm -f "$lc_garde"; ln "$(lc_journal avant-fusion 001-01)" "$lc_garde" # le journal part avec le worktree : un second nom le garde pour le test
verifier_exact "ca22_lancer rend la main" 0 "$(lc_lancee avant-fusion 001-01)" printf '%s\n' "$lc_ca22"
# la session : commit sur la branche, changement de branche, fichier suivi supprimé, fichier non suivi modifié, nettoyage des non suivis et ignorés (l'effet de « git clean »), worktree retiré
echo deux > suivi.txt; gd_ commit -qam apres; gd_ checkout -q -b ailleurs; rm src/test/A.java; echo x > non-suivi; echo y >> non-suivi
rm -rf non-suivi .factory.local.conf; cd "$lc_c/develop" || exit 1
gd_ worktree remove --force "$lc_c/feat-001-01-x"
verifier "ca22_le worktree de l'issue n'existe plus pendant que la suite tourne" 0 "" test ! -e "$lc_c/feat-001-01-x"
: > "$lc_bin/signal.s"
lc_fini "$lc_garde"; lc_libre
verifier_exact "ca22_verdict final : celui du commit annoncé, aux deux étapes" 0 "Commit vérifié : $lc_sha
SUITE EN CONTENEUR : factory-suite-X
Tests : TESTS OK : 5 vérifications
VERIFY OK
OK     001-01-x.md: 1 critère(s), tous couverts
FIN-ISSUE OK 001-01 $lc_court : 5 tests, 0 échec, 0 ignoré ; arguments : -Plocal (configuration) ; suite en conteneur
SUITE EN CONTENEUR : factory-suite-X
TESTS OK : 1 vérifications
SUITE FIN : OK" lc_normal "$lc_garde"
verifier_exact "ca22_le conteneur a lu, à chaque étape, le commit annoncé et son contenu" 0 "$lc_sha
un
$lc_sha
un" cat "$lc_bin/lecture"
verifier "ca22_la configuration locale n'entre pas dans le conteneur" 1 "" test -e "$lc_bin/cap/montage/.factory.local.conf"
verifier "ca22_aucune copie ne reste après la suite" 0 "" lc_vide
cd "$lc_c/feat-001-02-x" || exit 1
lc_rien_lance() { [ ! -e .factory ] && lc_rien_tenu && lc_vide; } # aucun journal, aucun créneau, aucune copie
printf 'END_ISSUE_BUILD_ARGUMENTS=-Pailleurs\n' > "$lc_bin/conf-ailleurs"; ln -s "$lc_bin/conf-ailleurs" .factory.local.conf
verifier_exact "ca22_configuration locale en lien symbolique : refus" 1 "SUITE REFUSÉE : configuration locale non sûre (.factory.local.conf est un lien symbolique)" lc scripts/lancer-suite.sh lancer fin-issue 001-02
verifier "ca22_ce refus : rien lancé ni gardé" 0 "" lc_rien_lance
rm .factory.local.conf
verifier_exact "ca22_copie impossible : refus" 1 "SUITE REFUSÉE : copie temporaire impossible" lc "TMPDIR=$lc_bin/absent" scripts/lancer-suite.sh lancer fin-issue 001-02
verifier "ca22_copie impossible : rien lancé ni gardé" 0 "" lc_rien_lance
# Interruption pendant la copie : un faux git reste sur « fetch » jusqu'au feu vert, donné après le signal
mkdir "$lc_bin/lent"; printf '#!/bin/sh\ncase " $* " in *" fetch "*) bash "$LS_ATTENDRE_FEU" "%s/fetch-feu" ;; esac\nexec "%s" "$@"\n' "$lc_bin" "$(command -v git)" > "$lc_bin/lent/git"; chmod +x "$lc_bin/lent/git"
lc_interrompu() {
  local pid code; rm -f "$lc_bin"/fetch-feu*
  # env lancé directement, pas par la fonction lc : sous bash 3.2, « fonction & » garde un sous-shell et le signal l'atteindrait, lui, au lieu de « lancer ».
  env "PATH=$lc_bin/lent:$lc_bin:$PATH" "TMPDIR=$lc_bin/tmp" "FAUX_JOURNAL=$lc_bin/appels" FACTORY_CONTAINER_SUITE=yes "$(command -v perl)" -MPOSIX -e 'setpgid(0, 0); $SIG{HUP} = $SIG{INT} = $SIG{TERM} = "DEFAULT"; exec @ARGV' "$PWD/scripts/lancer-suite.sh" lancer fin-issue 001-02 > "$lc_bin/out" 2>&1 &
  pid=$!
  lc_jusqu_a test -e "$lc_bin/fetch-feu.pret"
  ls_signaler TERM "$pid" || return 1
  : > "$lc_bin/fetch-feu"; wait "$pid"; code=$?
  [ "$code" -eq 143 ] || { echo "code $code ; $(cat "$lc_bin/out")"; return 1; }
  lc_rien_lance
}
verifier "ca22_lancer interrompu avant la fin de la copie : copie supprimée, aucun créneau pris" 0 "" lc_interrompu

# CS-06 : les fichiers de créneau sont des données
lc_pret
mkdir -m 700 "$lc_creneaux"
lc_hostile() { # lc_hostile <contenu> : posé dans les deux créneaux ; repris avec un avis, suite lancée, rien exécuté
  local s
  printf '%s\n' "$1" > "$lc_creneaux/1"; printf '%s\n' "$1" > "$lc_creneaux/2"
  s="$(lc scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)" || { echo "$s" | head -c 600; return 1; }
  lc_libre
  [ "$s" = "Créneau périmé repris : créneau illisible
Créneau périmé repris : créneau illisible
$(lc_lancee fin-issue 001-01)" ] && [ ! -e marque ] && [ ! -e "$lc_creneaux/marque" ] && return 0
  printf '%s' "$s" | head -c 600; return 1
}
lc_ligne() { printf 'pid %s\ntype develop\ncible develop\nsha abc1234\ndate 2026-01-02T03:04:05\njournal /nulle/part/x.log' "$1"; }
verifier "cs06_ligne « \$(touch marque) » : créneau illisible repris" 0 "" lc_hostile '$(touch marque)'
verifier "cs06_processus non numérique : créneau illisible repris" 0 "" lc_hostile "$(lc_ligne '$(touch marque)')"
verifier "cs06_processus 0 (le groupe du lanceur) : créneau illisible repris" 0 "" lc_hostile "$(lc_ligne 0)"
verifier "cs06_ligne de 100000 caractères : créneau illisible repris" 0 "" lc_hostile "pid $(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "1" }')"
printf 'intact\n' > "$lc_bin/cible.txt"; mkdir -p "$lc_bin/cible.d"
lc_non_sur() { # lc_non_sur [VARIABLE=valeur...] : refus, rien lancé ni écrit, cibles des liens intactes
  local s code
  s="$(lc "$@" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)"; code=$?
  [ "$code" -eq 1 ] && [ "$s" = "SUITE REFUSÉE : emplacement du créneau non sûr" ] && [ ! -e "$(lc_journal fin-issue 001-01).neuf" ] && [ ! -e marque ] \
    && [ "$(cat "$lc_bin/cible.txt")" = intact ] && [ -z "$(ls -A "$lc_bin/cible.d")" ] && [ ! -e "$lc_c/.git/factory-suite.lock" ] && return 0
  echo "code $code ; $s"; return 1
}
rm -rf .factory
for lc_n in 1 2 prise 1.conteneur 2.conteneur; do
  ln -s "$lc_bin/cible.txt" "$lc_creneaux/$lc_n"
  verifier "cs06_lien symbolique à la place de « $lc_n » : refus" 0 "" lc_non_sur
  rm "$lc_creneaux/$lc_n"
done
mkdir "$lc_creneaux/2"
verifier "cs06_dossier à la place d'un créneau : refus" 0 "" lc_non_sur
rmdir "$lc_creneaux/2"; rm -rf "$lc_creneaux"; ln -s "$lc_bin/cible.d" "$lc_creneaux"
verifier "cs06_lien symbolique à la place du dossier des créneaux : refus" 0 "" lc_non_sur
verifier "cs06_ce lien, hors conteneur : refus aussi" 0 "" lc_non_sur FACTORY_CONTAINER_SUITE=no
verifier "cs06_aucun journal écrit par ces refus" 1 "" test -e .factory
rm "$lc_creneaux"; mkdir -m 700 "$lc_creneaux"
for lc_n in 4 5 autre; do printf '%s\n' "$(lc_ligne $$)" > "$lc_creneaux/$lc_n"; done
lc_signaux_neufs
verifier "cs06_fichiers en plus : ignorés, une première suite part" 0 "^SUITE LANCÉE" lc_attend 001-01
verifier "cs06_fichiers en plus : une seconde" 0 "^SUITE LANCÉE" lc_attend 001-02
verifier_exact "cs06_jamais plus de deux créneaux" 1 "SUITE REFUSÉE : 2 suites en conteneur déjà en cours" lc_attend 001-03
lc_signal 001-01; lc_signal 001-02; lc_libre
lc_forge() { garde_ecriture lc_forge "$1" || return $?; rm -rf "$1"; mkdir -p "$1/depot"; echo x > "$1/temoin"; } # lc_forge <dossier> : une fausse copie, sous-dossier « depot » compris
lc_intact() { [ "$(cat "$1/temoin" 2>/dev/null)" = x ] && [ -d "$1/depot" ] || { echo "dossier désigné atteint : $(ls -A "$1" 2>&1)"; return 1; }; }
lc_executer_forge() { # lc_executer_forge <valeur de LANCER_SUITE_COPIE> : executer la refuse et le dossier désigné reste
  local code
  lc_forge "$lc_bin/cible.d"
  LANCER_SUITE_EXECUTEUR=1 LANCER_SUITE_COPIE="$1" LANCER_SUITE_CRENEAU="$lc_creneaux/1" scripts/lancer-suite.sh executer develop develop >/dev/null 2>&1; code=$?
  [ "$code" -eq 1 ] || { echo "code $code"; return 1; }
  lc_intact "$lc_bin/cible.d"
}
verifier "cs06_LANCER_SUITE_COPIE forgée, nom hors forme : executer ne la prend pas et n'y supprime rien" 0 "" lc_executer_forge "$lc_bin/cible.d"
mkdir "$lc_bin/lien"; ln -s ../cible.d "$lc_bin/lien/factory-suite-aaaaaaaaaaaa"
verifier "cs06_LANCER_SUITE_COPIE forgée, lien au bon nom : refusée aussi" 0 "" lc_executer_forge "$lc_bin/lien/factory-suite-aaaaaaaaaaaa"
lc_heritee() { # variables héritées par « lancer » : jamais suivies, la suite tourne dans le dossier de la cible
  local d="$lc_bin/factory-suite-bbbbbbbbbbbb" s
  lc_forge "$d"
  s="$(lc FACTORY_CONTAINER_SUITE=no "LANCER_SUITE_COPIE=$d" "LANCER_SUITE_CRENEAU=$lc_creneaux/1" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)" || { echo "$s"; return 1; }
  lc_libre && lc_fini "$(lc_journal fin-issue 001-01)" && lc_intact "$d" && [ "$(tail -n 1 "$(lc_journal fin-issue 001-01)")" = "SUITE FIN : OK" ]
}
verifier "cs06_LANCER_SUITE_COPIE héritée par lancer : jamais suivie" 0 "" lc_heritee

# CS-07 : les refus de sécurité de lancer-suite.sh sont les mêmes avec yes et no
for lc_v in yes no; do
  lc_pret
  lc7() { lc "FACTORY_CONTAINER_SUITE=$lc_v" scripts/lancer-suite.sh "$@"; }
  lc_avant="$(lc_etat_depot)"
  verifier "cs07_$lc_v, argument hors liste blanche : usage, 64" 64 "^Usage" lc7 lancer fin-issue '001-01;touch marque'
  verifier "cs07_$lc_v, executer à la main : usage, 64" 64 "^Usage" lc7 executer fin-issue 001-01
  verifier_exact "cs07_$lc_v, ces refus n'écrivent rien" 0 "$lc_avant" lc_etat_depot
  : > non-suivi
  verifier_exact "cs07_$lc_v, dossier non propre : refus" 1 "SUITE REFUSÉE : dossier de travail non propre (001-01)" lc7 lancer fin-issue 001-01
  rm non-suivi; ln -s "$lc_bin/cible.d" .factory
  verifier_exact "cs07_$lc_v, .factory en lien symbolique : refus" 1 "SUITE REFUSÉE : emplacement du journal non sûr" lc7 lancer fin-issue 001-01
  rm .factory; mkdir -p .factory/suites; ln -s "$lc_bin/cible.txt" "$(lc_journal fin-issue 001-01)"
  verifier_exact "cs07_$lc_v, journal en lien symbolique : refus" 1 "SUITE REFUSÉE : emplacement du journal non sûr" lc7 lancer fin-issue 001-01
  verifier_exact "cs07_$lc_v, la cible du lien est intacte" 0 "intact" cat "$lc_bin/cible.txt"
  rm -rf .factory
  lc7 lancer fin-issue 001-01 >/dev/null 2>&1; lc_fini "$(lc_journal fin-issue 001-01)"; lc_libre
  verifier_exact "cs07_$lc_v, dossiers du journal en 700, journal en 600" 0 "drwx------ drwx------ -rw-------" sh -c 'echo "$(ls -ld .factory | cut -c1-10) $(ls -ld .factory/suites | cut -c1-10) $(ls -l "$1" | cut -c1-10)"' sh "$(lc_journal fin-issue 001-01)"
  printf 'SUITE FIN : OK\nSUITE FIN : ECHEC (code \033[31m)\n' > "$(lc_journal fin-issue 001-01)"
  verifier_exact "cs07_$lc_v, journal hostile : interrompue, rien recopié" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $lc_court : ECHEC (interrompue) ; journal : $(lc_journal fin-issue 001-01)" lc7 etat fin-issue 001-01
done
lc_pret
printf 'pid %s\ntype develop\ncible develop\nsha abc1234\ndate 2026-01-02T03:04:05\njournal /nulle/part/x.log\n' "$(sh -c 'echo $$')" > "$lc_c/.git/factory-suite.lock"
verifier "cs07_yes en repli, verrou périmé : repris avec le même avis qu'avant" 0 "^Verrou périmé repris : develop develop sur abc1234 \(processus terminé\)\$" lc FAUX_IMAGE=1 scripts/lancer-suite.sh lancer fin-issue 001-01
lc_libre

# CA-03 (PRD 043, RG-04) : découpage coupé. La référence golden/ca03-043-decoupage-coupe.txt a été produite par ces mêmes cas sur develop avant la livraison (e426ff0) :
# pour les quatre types, verts puis en échec, appels au faux moteur, sortie de lancer, code, créneaux pris pendant le conteneur, journal (noms, commit et dossiers masqués).
lc43_masquer() { sed -E -e "s|$lc_c|<dépôt>|g" -e "s|$lc_bin|<bin>|g" -e "s|$lc_sha|<commit>|g" -e "s|$lc_court|<court>|g" -e 's/factory-suite-[0-9a-f]{12}/factory-suite-X/g' -e 's/--user [0-9]+:[0-9]+/--user <uid>/g' -e 's/factory-suite\.fin=[0-9]+/factory-suite.fin=<échéance>/g' -e 's|-v [^ ]*/factory-suite-X/depot:|-v <copie>/depot:|g' "$@"; }
lc43_cas() { # lc43_cas <type> <cible> <code du conteneur> [VARIABLE=valeur...] : la trace d'une suite, du lancement à sa fin
  local type="$1" cible="$2" code_run="$3" journal args sortie code creneaux_pris vars=(); shift 3
  [ "$code_run" -eq 0 ] || vars=(FAUX_RUN_CODE=1 'FAUX_RUN_SORTIE=rouge\n')
  lc_signaux_neufs; : > "$lc_bin/appels"; journal="$(lc_journal "$type" "$cible")"; rm -f "$journal"
  args=("$type"); [ "$type" = develop ] || args+=("$cible")
  sortie="$(lc "$@" ${vars[@]+"${vars[@]}"} "FAUX_RUN_ATTENTE=$lc_bin/signal.43" scripts/lancer-suite.sh lancer "${args[@]}" 2>&1)"; code=$?
  [ "$code" -eq 0 ] || { echo "lancer $type : code $code ; $sortie"; return 1; }
  ls_jusqu_a "préparation : le conteneur de $type ou la fin de sa suite" lc_pret_ou_fini 43 "$journal"
  creneaux_pris="$(ls "$lc_creneaux" 2>/dev/null | tr '\n' ' ')"
  lc_signal 43
  lc_fini "$journal" && lc_libre && lc_vide || { echo "$type : pas fini, ou copie restante"; return 1; }
  { printf '== %s, conteneur %s\ncode de lancer : %s\n%s\ncréneaux pendant le conteneur : %s\n-- moteur\n' "$type" "$code_run" "$code" "$sortie" "$creneaux_pris"
    cat "$lc_bin/appels"; echo "-- journal"; cat "$journal"; } | lc43_masquer
}
lc43_trace() { # lc43_trace [VARIABLE=valeur...] : les huit suites
  local c
  for c in 0 1; do
    lc43_cas fin-issue 001-01 "$c" "$@" && lc43_cas avant-fusion 001-01 "$c" "$@" && lc43_cas docs docs/x "$c" "$@" && lc43_cas develop develop "$c" "$@" || return 1
  done
}
lc43_identique() { # lc43_identique [VARIABLE=valeur...] : la trace est celle de la référence
  local obtenu; obtenu="$(lc43_trace "$@")" || { printf '%s\n' "$obtenu"; return 1; }
  if [ -n "${LC43_CAPTURE:-}" ]; then printf '%s\n' "$obtenu" > "$LC43_CAPTURE"; return 0; fi
  diff "$ici/golden/ca03-043-decoupage-coupe.txt" <(printf '%s\n' "$obtenu")
}
lc_pret
verifier "ca03_clés du découpage absentes, maximum 3 : les quatre types, verts et en échec, comme avant la livraison" 0 "" lc43_identique FACTORY_CONTAINER_SUITE_MAX=3
verifier "ca03_clé d'activation absente, 3 parties, maximum 3 : comme avant la livraison" 0 "" lc43_identique FACTORY_CONTAINER_SUITE_PARTS=3 FACTORY_CONTAINER_SUITE_MAX=3
verifier "ca03_CONTAINER_SUITE_SPLIT=no, 2 parties, maximum 3 : comme avant la livraison" 0 "" lc43_identique FACTORY_CONTAINER_SUITE_SPLIT=no FACTORY_CONTAINER_SUITE_PARTS=2 FACTORY_CONTAINER_SUITE_MAX=3
verifier "ca03_CONTAINER_SUITE_SPLIT=no, 3 parties, maximum 3 : comme avant la livraison" 0 "" lc43_identique FACTORY_CONTAINER_SUITE_SPLIT=no FACTORY_CONTAINER_SUITE_PARTS=3 FACTORY_CONTAINER_SUITE_MAX=3

# PRD 041, issue 041-02 : le nombre de créneaux est CONTAINER_SUITE_MAX. Aucune durée : chaque suite attend le signal de son faux conteneur.
# Faux moteurs dans un dossier neuf : le minuteur d'une suite tuée plus haut finit par un « rm » qui, dans l'ancien dossier, arrêterait un faux conteneur de même signal.
lc_bin="$(mktemp -d "$racine_tmp/lc.XXXXXX")"; faux_moteur "$lc_bin/docker"; faux_moteur "$lc_bin/podman"; mkdir "$lc_bin/tmp" "$lc_bin/cible.d"
printf 'intact\n' > "$lc_bin/cible.txt"
lc_max() { # lc_max <maximum, « - » : clé absente> <signal> <dossier> <arguments de lancer...> : un lancer dont le conteneur attend signal.<signal>
  local reglage=() signal="$2" dossier="$3"
  [ "$1" = - ] || reglage=("FACTORY_CONTAINER_SUITE_MAX=$1"); shift 3
  lc ${reglage[@]+"${reglage[@]}"} "FAUX_RUN_ATTENTE=$lc_bin/signal.$signal" "$lc_c/$dossier/scripts/lancer-suite.sh" lancer "$@"
}
lc_issue() { lc_max "$1" "$2" "feat-$2-x" fin-issue "$2"; } # lc_issue <maximum> <issue>
lc_part() { # lc_part <maximum> <issue> : la suite est lancée et son conteneur attend
  lc_preparer "$2" lc_issue "$1" "$2"
}
lc_termine() { # lc_termine <issue> : signal donné, la suite de cette issue a rendu son créneau
  lc_signal "$1"; lc_fini "$(lc_journal fin-issue "$1")"
  lc_jusqu_a lc_sans_cible "$1"
}
lc_sans_cible() { ! grep -qx "cible $1" "$lc_creneaux"/[0-9] 2>/dev/null; }
lc_refus_nombre() { echo "SUITE REFUSÉE : $1 suites en conteneur déjà en cours"; }

# CA-07 : maximum 1
lc_pret; lc_signaux_neufs
lc_part 1 001-01
lc_avant="$(lc_etat_depot)"
verifier_exact "ca07_maximum 1, une suite en cours, second lancer d'une autre cible : refus exact, code 1" 1 "$(lc_refus_nombre 1)" lc_issue 1 001-02
verifier_exact "ca07_ce refus n'a rien lancé ni écrit" 0 "$lc_avant" lc_etat_depot
lc_termine 001-01
verifier_exact "ca07_après la fin de la première, un lancer est accepté" 0 "$(lc_lancee fin-issue 001-02)" lc_issue 1 001-02
lc_termine 001-02; lc_libre

# CA-05 : clé absente puis 2 : sortie, code et fichiers du CA-21 du PRD 035, octet pour octet
lc_fichiers_creneaux() { ls "$lc_creneaux" | grep -vx '.*\.conteneur' | tr '\n' ' '; }
for lc_m in - 2; do
  lc_pret; lc_signaux_neufs
  verifier_exact "ca05_clé « $lc_m » : premier lancer, SUITE LANCÉE" 0 "$(lc_lancee fin-issue 001-01)" lc_issue "$lc_m" 001-01
  verifier_exact "ca05_clé « $lc_m » : second lancer, autre cible, SUITE LANCÉE" 0 "$(lc_lancee fin-issue 001-02)" lc_issue "$lc_m" 001-02
  lc_jusqu_a test -e "$lc_bin/signal.001-01.pret"; lc_jusqu_a test -e "$lc_bin/signal.001-02.pret"
  verifier_exact "ca05_clé « $lc_m » : créneaux 1 et 2, aucun autre fichier" 0 "1 2 " lc_fichiers_creneaux
  lc_avant="$(lc_etat_depot)"
  verifier_exact "ca05_clé « $lc_m » : troisième lancer, refus d'avant, octet pour octet, code 1" 1 "SUITE REFUSÉE : 2 suites en conteneur déjà en cours" lc_issue "$lc_m" 001-03
  verifier_exact "ca05_clé « $lc_m » : ce refus n'a rien écrit" 0 "$lc_avant" lc_etat_depot
  lc_termine 001-01; lc_termine 001-02; lc_libre
done

# CA-06 : maximum 3, quatre cibles
lc_pret; lc_signaux_neufs
lc_part 3 001-01
verifier "ca06_maximum 3, même cible une seconde fois alors qu'il reste deux créneaux : refus" 0 "" lc_refus_cible 001-01 lc_issue 3 001-01
lc_part 3 001-02
verifier_exact "ca06_maximum 3, troisième lancer : SUITE LANCÉE" 0 "$(lc_lancee fin-issue 001-03)" lc_issue 3 001-03
lc_jusqu_a lc_pret_ou_fini 001-03 "$(lc_journal fin-issue 001-03)"
verifier "ca06_le conteneur du troisième créneau a démarré" 0 "" test -e "$lc_bin/signal.001-03.pret"
verifier "ca06_etat d'une suite du troisième créneau : en cours, code 3" 3 "^SUITE EN COURS : fin-issue 001-03 sur $lc_court, lancée le $lc_date ; journal : $(lc_journal fin-issue 001-03)\$" lc scripts/lancer-suite.sh etat fin-issue 001-03
verifier "ca06_même cible que le troisième créneau : refus" 0 "" lc_refus_cible 001-03 lc_issue 3 001-03
lc_avant="$(lc_etat_depot)"
verifier_exact "ca06_quatrième lancer, autre cible : refus exact, code 1" 1 "$(lc_refus_nombre 3)" lc_max 3 docs docs-x docs docs/x
verifier_exact "ca06_ce refus n'a rien lancé ni écrit" 0 "$lc_avant" lc_etat_depot
lc_termine 001-02
verifier_exact "ca06_le signal libère un créneau : un nouveau lancer est accepté" 0 "$(lc_lancee docs docs/x)" lc_max 3 docs docs-x docs docs/x
lc_signal docs; lc_fini "$(lc_journal docs docs/x)"
lc_termine 001-01; lc_termine 001-03; lc_libre
verifier "ca06_toutes les suites finies : aucun créneau, aucune copie" 0 "" lc_vide

# CA-08 : maximum changé en cours de route, trois suites en cours
lc_pret; lc_signaux_neufs; : > "$lc_bin/appels"
lc_part 3 001-01; lc_part 3 001-02; lc_part 3 001-03
lc_sans_rm() { ! grep -q '^docker rm' "$lc_bin/appels" || { grep '^docker rm' "$lc_bin/appels"; return 1; }; }
lc_docs() { lc_max "$1" docs docs-x docs docs/x; } # lc_docs <maximum> : lancer de la quatrième cible
lc_avant="$(lc_etat_depot)"
verifier_exact "ca08_trois en cours, clé passée à 2 : refus avec 2" 1 "$(lc_refus_nombre 2)" lc_docs 2
verifier_exact "ca08_trois en cours, clé passée à 1 : refus avec 1" 1 "$(lc_refus_nombre 1)" lc_docs 1
verifier_exact "ca08_baisser la clé ne modifie ni créneau ni suite en cours" 0 "$lc_avant" lc_etat_depot
verifier "ca08_baisser la clé ne supprime aucun conteneur" 0 "" lc_sans_rm
lc_termine 001-01
verifier_exact "ca08_deux en cours dans les créneaux 2 et 3 (le 1 est libre), clé à 2 : refus" 1 "$(lc_refus_nombre 2)" lc_docs 2
verifier_exact "ca08_deux en cours, clé à 1 : refus" 1 "$(lc_refus_nombre 1)" lc_docs 1
lc_termine 001-02
verifier_exact "ca08_une en cours dans le créneau 3, clé à 1 : refus" 1 "$(lc_refus_nombre 1)" lc_docs 1
rm -f "$lc_bin/signal.docs"*
verifier_exact "ca08_une en cours, clé à 2 : accepté dès que le nombre est inférieur" 0 "$(lc_lancee docs docs/x)" lc_docs 2
lc_jusqu_a lc_pret_ou_fini docs "$(lc_journal docs docs/x)"
verifier_exact "ca08_deux en cours, clé à 2 : refus" 1 "$(lc_refus_nombre 2)" lc_issue 2 001-01
rm -f "$lc_bin/signal.001-01"*
verifier_exact "ca08_clé repassée à 3 : un créneau de plus au lancer suivant" 0 "$(lc_lancee fin-issue 001-01)" lc_issue 3 001-01
lc_jusqu_a test -e "$lc_bin/signal.001-01.pret"
verifier "ca08_aucun conteneur supprimé de bout en bout tant que les suites tournent" 0 "" test ! -e "$lc_bin/signal.001-03.tue" -a ! -e "$lc_bin/signal.docs.tue"
lc_signal docs; lc_termine 001-01; lc_termine 001-03; lc_libre
verifier "ca08_toutes les suites finies : aucun créneau, aucune copie" 0 "" lc_vide

# CA-10 : créneaux hostiles, maximum 3 puis 1
lc_non_sur_max() { local m="$1"; lc_non_sur "FACTORY_CONTAINER_SUITE_MAX=$m"; } # lc_non_sur_max <maximum>
lc_hostile_max() { # lc_hostile_max <maximum> <contenu> : posé dans les trois créneaux ; repris avec un avis, suite lancée, rien exécuté
  garde_git lc_hostile_max || return $?
  local s n
  for n in 1 2 3; do printf '%s\n' "$2" > "$lc_creneaux/$n"; done
  s="$(lc "FACTORY_CONTAINER_SUITE_MAX=$1" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)" || { head -c 600 <<<"$s"; return 1; }
  lc_fini "$(lc_journal fin-issue 001-01)"; lc_libre
  [ "$s" = "Créneau périmé repris : créneau illisible
Créneau périmé repris : créneau illisible
Créneau périmé repris : créneau illisible
$(lc_lancee fin-issue 001-01)" ] && [ ! -e marque ] && [ ! -e "$lc_creneaux/marque" ] && return 0
  head -c 600 <<<"$s"; return 1
}
for lc_m in 3 1; do
  lc_pret; mkdir -m 700 "$lc_creneaux"; lc_signaux_neufs
  rm -rf "$lc_bin/cible.d"; mkdir "$lc_bin/cible.d" # les cas précédents y ont posé une fausse copie
  verifier "ca10_maximum $lc_m, ligne « \$(touch marque) » : créneaux illisibles repris" 0 "" lc_hostile_max "$lc_m" '$(touch marque)'
  verifier "ca10_maximum $lc_m, processus non numérique : créneaux illisibles repris" 0 "" lc_hostile_max "$lc_m" "$(lc_ligne '$(touch marque)')"
  verifier "ca10_maximum $lc_m, ligne de 100000 caractères : créneaux illisibles repris" 0 "" lc_hostile_max "$lc_m" "pid $(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "1" }')"
  rm -rf .factory
  for lc_n in 1 2 3 prise 1.conteneur 2.conteneur 3.conteneur; do
    ln -s "$lc_bin/cible.txt" "$lc_creneaux/$lc_n"
    verifier "ca10_maximum $lc_m, lien symbolique à la place de « $lc_n » : refus" 0 "" lc_non_sur_max "$lc_m"
    rm "$lc_creneaux/$lc_n"
  done
  rm -rf "$lc_creneaux"; ln -s "$lc_bin/cible.d" "$lc_creneaux"
  verifier "ca10_maximum $lc_m, lien symbolique à la place du dossier : refus" 0 "" lc_non_sur_max "$lc_m"
  rm "$lc_creneaux"; mkdir -m 700 "$lc_creneaux"
  # plus de fichiers de créneau tenus (processus vivant : celui des tests) que le maximum, hors du créneau 1
  for lc_n in 2 3; do [ "$lc_m" -eq 3 ] && [ "$lc_n" -eq 2 ] || printf '%s\n' "$(lc_ligne $$)" > "$lc_creneaux/$lc_n"; done
  if [ "$lc_m" -eq 3 ]; then
    lc_part 3 001-01; lc_part 3 001-02
    verifier_exact "ca10_maximum 3, un créneau tenu par un fichier posé et deux suites : refus, jamais une de plus" 1 "$(lc_refus_nombre 3)" lc_issue 3 001-03
    lc_termine 001-01; lc_termine 001-02
  else
    verifier_exact "ca10_maximum 1, deux créneaux tenus au-delà du premier : refus, aucune suite acceptée" 1 "$(lc_refus_nombre 1)" lc_issue 1 001-01
    verifier "ca10_maximum 1, ces créneaux tenus ne sont pas supprimés" 0 "" test -f "$lc_creneaux/2" -a -f "$lc_creneaux/3"
  fi
  rm -f "$lc_creneaux/2" "$lc_creneaux/3"; lc_libre
  verifier "ca10_maximum $lc_m : le fichier marque n'existe pas" 0 "" test ! -e marque
done

# CA-09 : les suites sur la machine gardent leur verrou unique ; la clé ne leur ouvre rien et elles n'entrent pas dans le décompte
mkdir "$lc_bin/sans-moteur" # PATH fermé : les outils de la suite, ni docker ni podman
for lc_o in bash sh env git dirname basename awk sed od tr mkdir rmdir chmod rm cp mv ln ls cut cat grep wc cmp date tail tee mkfifo mktemp find sleep touch head sort uniq ps perl id uname expr readlink tar; do ln -s "$(command -v "$lc_o")" "$lc_bin/sans-moteur/$lc_o"; done
lc_machine() { # lc_machine <cas> : deux lancer avec le maximum à 3, sans conteneur possible ; le premier attend le feu vert
  garde_git lc_machine || return $?
  local vars=() raison="" j s
  case "$1" in
    no) vars=(FACTORY_CONTAINER_SUITE=no) ;;
    absent) vars=("PATH=$lc_bin/sans-moteur"); raison="moteur absent (docker ou podman)" ;;
    arrete) vars=(FAUX_DOCKER_INFO=1 FAUX_PODMAN_INFO=1); raison="démon arrêté" ;;
  esac
  lc_pret; rm -f "$lc_bin"/feu*
  j="$(lc_journal fin-issue 001-01)"
  s="$(lc FACTORY_CONTAINER_SUITE_MAX=3 ${vars[@]+"${vars[@]}"} "LC_FEU=$lc_bin/feu" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)" || { echo "premier lancer : $s"; return 1; }
  ls_jusqu_a "la suite sur la machine ($1) ou sa fin" lc_pret_ou_fini_feu "$j"
  [ -e "$lc_bin/feu.pret" ] || { echo "pas de suite en attente : $(lc_une_seule_ligne < "$j")"; return 1; }
  lc_refus_cible 001-01 lc FACTORY_CONTAINER_SUITE_MAX=3 ${vars[@]+"${vars[@]}"} scripts/lancer-suite.sh lancer fin-issue 001-02; s=$?
  [ ! -e "$lc_creneaux" ] || { echo "un créneau a été ouvert"; s=1; }
  : > "$lc_bin/feu"; lc_fini "$j"; lc_libre; rm -f "$lc_bin"/feu*
  [ -z "$raison" ] || grep -qx "SUITE SUR LA MACHINE : $raison" "$j" || { echo "raison attendue : $raison ; $(lc_une_seule_ligne < "$j")"; return 1; }
  return "$s"
}
lc_pret_ou_fini_feu() { [ -e "$lc_bin/feu.pret" ] || grep -q '^SUITE FIN : ' "$1"; }
verifier "ca09_CONTAINER_SUITE=no, maximum 3 : le second lancer est refusé (verrou unique), aucun créneau" 0 "" lc_machine no
verifier "ca09_moteur absent, maximum 3 : le second lancer est refusé (verrou unique), aucun créneau" 0 "" lc_machine absent
verifier "ca09_démon arrêté, maximum 3 : le second lancer est refusé (verrou unique), aucun créneau" 0 "" lc_machine arrete
lc_pret; lc_signaux_neufs; rm -f "$lc_bin"/feu*
lc_part 2 001-01
verifier_exact "ca09_repli sur la machine pendant qu'une suite en conteneur tient son créneau : permis" 0 "$(lc_lancee fin-issue 001-02)" lc FACTORY_CONTAINER_SUITE_MAX=2 FAUX_IMAGE=1 "LC_FEU=$lc_bin/feu" "$lc_c/feat-001-02-x/scripts/lancer-suite.sh" lancer fin-issue 001-02
lc_jusqu_a lc_pret_ou_fini_feu "$(lc_journal fin-issue 001-02)"
verifier "ca09_cette suite tient le verrou de la machine" 0 "" grep -qx "cible 001-02" "$lc_c/.git/factory-suite.lock"
verifier_exact "ca09_elle n'entre pas dans le décompte : avec 2, une seconde suite en conteneur est acceptée" 0 "$(lc_lancee fin-issue 001-03)" lc_issue 2 001-03
lc_jusqu_a lc_pret_ou_fini 001-03 "$(lc_journal fin-issue 001-03)"
verifier_exact "ca09_le maximum compte les seules suites en conteneur : avec 2, la suivante est refusée" 1 "$(lc_refus_nombre 2)" lc_docs 2
: > "$lc_bin/feu"; lc_fini "$(lc_journal fin-issue 001-02)"
lc_termine 001-01; lc_termine 001-03; lc_libre; rm -f "$lc_bin"/feu*

# CS-02 : les cas de sécurité du PRD 035, rejoués avec le maximum à 1, 2 et 3 ; « run » reçoit les mêmes arguments qu'en l'absence de la clé
lc_cs02_run() { # lc_cs02_run <maximum, « - » : clé absente> : arguments du « run » d'une suite entière, noms aléatoires neutralisés
  garde_git lc_cs02_run || return $?
  local reglage=() s
  [ "$1" = - ] || reglage=("FACTORY_CONTAINER_SUITE_MAX=$1")
  rm -rf "$lc_bin/cap"; mkdir "$lc_bin/cap"
  s="$(lc ${reglage[@]+"${reglage[@]}"} "FAUX_CAPTURE=$lc_bin/cap" scripts/lancer-suite.sh lancer fin-issue 001-01 2>&1)" || { echo "$s"; return 1; }
  lc_fini "$(lc_journal fin-issue 001-01)"; lc_libre
  lc_normal "$lc_bin/cap/args-run" | sed -E 's/^factory-suite\.fin=[0-9]+$/factory-suite.fin=N/' # l'échéance dépend de l'heure
}
lc_droits_creneaux() { echo "$(ls "$lc_creneaux" | tr '\n' ' ')$(ls -ld "$lc_creneaux" | cut -c1-10) $(ls -l "$lc_creneaux/1" | cut -c1-10) $(ls -l "$lc_creneaux/1.conteneur" | cut -c1-10)"; }
for lc_m in 1 2 3; do
  lc_pret; lc_signaux_neufs
  rm -rf "$lc_bin/cible.d"; mkdir "$lc_bin/cible.d"
  lc_ref_run="$(lc_cs02_run -)"
  verifier "cs02_maximum $lc_m : la référence est bien un « run » borné et sans réseau" 0 "" grep -qx -- "--network" "$lc_bin/cap/args-run"
  verifier_exact "cs02_maximum $lc_m : « run » reçoit les mêmes arguments, options et environnement qu'en l'absence de la clé" 0 "$lc_ref_run" lc_cs02_run "$lc_m"
  lc7() { lc "FACTORY_CONTAINER_SUITE_MAX=$lc_m" scripts/lancer-suite.sh "$@"; }
  rm -rf .factory
  lc_avant="$(lc_etat_depot)"
  verifier "cs02_maximum $lc_m, argument hors liste blanche : usage, 64" 64 "^Usage" lc7 lancer fin-issue '001-01;touch marque'
  verifier "cs02_maximum $lc_m, executer à la main : usage, 64" 64 "^Usage" lc7 executer fin-issue 001-01
  verifier_exact "cs02_maximum $lc_m, ces refus n'écrivent rien" 0 "$lc_avant" lc_etat_depot
  : > non-suivi
  verifier_exact "cs02_maximum $lc_m, dossier non propre : refus" 1 "SUITE REFUSÉE : dossier de travail non propre (001-01)" lc7 lancer fin-issue 001-01
  rm non-suivi; ln -s "$lc_bin/cible.d" .factory
  verifier_exact "cs02_maximum $lc_m, .factory en lien symbolique : refus" 1 "SUITE REFUSÉE : emplacement du journal non sûr" lc7 lancer fin-issue 001-01
  rm .factory; mkdir -p .factory/suites; ln -s "$lc_bin/cible.txt" "$(lc_journal fin-issue 001-01)"
  verifier_exact "cs02_maximum $lc_m, journal en lien symbolique : refus" 1 "SUITE REFUSÉE : emplacement du journal non sûr" lc7 lancer fin-issue 001-01
  verifier_exact "cs02_maximum $lc_m, la cible du lien est intacte" 0 "intact" cat "$lc_bin/cible.txt"
  rm -rf .factory
  for lc_n in 1 2 prise 1.conteneur 2.conteneur; do
    ln -s "$lc_bin/cible.txt" "$lc_creneaux/$lc_n"
    verifier "cs02_maximum $lc_m, lien symbolique à la place de « $lc_n » : refus" 0 "" lc_non_sur_max "$lc_m"
    rm "$lc_creneaux/$lc_n"
  done
  mkdir "$lc_creneaux/2"
  verifier "cs02_maximum $lc_m, dossier à la place d'un créneau : refus" 0 "" lc_non_sur_max "$lc_m"
  rmdir "$lc_creneaux/2"; rm -rf "$lc_creneaux"; ln -s "$lc_bin/cible.d" "$lc_creneaux"
  verifier "cs02_maximum $lc_m, lien symbolique à la place du dossier des créneaux : refus" 0 "" lc_non_sur_max "$lc_m"
  rm "$lc_creneaux"; mkdir -m 700 "$lc_creneaux"
  for lc_n in 1 2 3; do printf '%s\n' 'docker $(touch marque) 1 1' > "$lc_creneaux/$lc_n.conteneur"; printf '%s\n' '$(touch marque)' > "$lc_creneaux/$lc_n"; done
  verifier "cs02_maximum $lc_m, créneaux et registres hostiles : lus comme du texte, repris" 0 "^Créneau périmé repris : créneau illisible\$" lc7 lancer fin-issue 001-01
  lc_fini "$(lc_journal fin-issue 001-01)"; lc_libre
  verifier "cs02_maximum $lc_m, rien exécuté" 0 "" test ! -e marque -a ! -e "$lc_creneaux/marque"
  lc_part "$lc_m" 001-01
  verifier_exact "cs02_maximum $lc_m, dossier des créneaux en 700, créneau et registre en 600" 0 "1 1.conteneur drwx------ -rw------- -rw-------" lc_droits_creneaux
  lc_termine 001-01; lc_libre
  verifier_exact "cs02_maximum $lc_m, dossiers du journal en 700, journal en 600" 0 "drwx------ drwx------ -rw-------" sh -c 'echo "$(ls -ld .factory | cut -c1-10) $(ls -ld .factory/suites | cut -c1-10) $(ls -l "$1" | cut -c1-10)"' sh "$(lc_journal fin-issue 001-01)"
  printf 'SUITE FIN : OK\nSUITE FIN : ECHEC (code \033[31m)\n' > "$(lc_journal fin-issue 001-01)"
  verifier_exact "cs02_maximum $lc_m, journal hostile : interrompue, rien recopié" 1 "SUITE TERMINÉE : fin-issue 001-01 sur $lc_court : ECHEC (interrompue) ; journal : $(lc_journal fin-issue 001-01)" lc7 etat fin-issue 001-01
  verifier "cs02_maximum $lc_m, fin-issue.sh : build dans le conteneur, FIN-ISSUE OK" 0 "^FIN-ISSUE OK 001-01 $lc_court : 5 tests, 0 échec, 0 ignoré ; suite en conteneur\$" lc "FACTORY_CONTAINER_SUITE_MAX=$lc_m" scripts/fin-issue.sh 001-01
done

# PRD 041, revue 1 de 041-02 : le troisième créneau, sur une branche antérieure et en repli sur la machine
lc_ancienne_creneaux() { # lc_ancienne_creneaux <issue> : la branche reçoit les scripts d'avant le troisième créneau (créneaux 1 et 2 seulement, même protocole)
  garde_git lc_ancienne_creneaux || return $?
  (cd "$lc_c/feat-$1-x" &&
    sed '/^SUITE_CRENEAUX_REGLABLES=/d' factory/scripts/lib-suite.sh > s && cat s > factory/scripts/lib-suite.sh &&
    sed 's|factory-suite.creneaux/\[1-$CONTAINER_SUITE_MAX_LIMITE\]|factory-suite.creneaux/[12]|' factory/scripts/suite-conteneur.sh > s && cat s > factory/scripts/suite-conteneur.sh && rm s &&
    grep -qF 'factory-suite.creneaux/[12]) ' factory/scripts/suite-conteneur.sh &&
    git add -A && git commit -qm "scripts d'avant le troisième créneau")
}
lc_journal_courant() { echo "$lc_c/feat-$1-x/.factory/suites/$1-$(git -C "$lc_c/feat-$1-x" rev-parse --short HEAD)-fin-issue.log"; } # lc_journal_courant <issue> : journal au commit présent
lc_lance_feu() { # lc_lance_feu <issue> [VARIABLE=valeur...] : lancer au maximum 3 d'une suite qui, sur la machine, attend le feu vert ; rend la main quand elle attend ou a fini
  garde_git lc_lance_feu || return $?
  local issue="$1" s; shift
  rm -f "$lc_bin"/feu*
  s="$(lc FACTORY_CONTAINER_SUITE_MAX=3 "$@" "LC_FEU=$lc_bin/feu" "$lc_c/feat-$issue-x/scripts/lancer-suite.sh" lancer fin-issue "$issue" 2>&1)" || { echo "lancer : $s"; return 1; }
  ls_jusqu_a "la suite de $issue sur la machine ou sa fin" lc_pret_ou_fini_feu "$(lc_journal_courant "$issue")"
  [ -e "$lc_bin/feu.pret" ] || { echo "pas de suite en attente sur la machine : $(lc_une_seule_ligne < "$(lc_journal_courant "$issue")")"; return 1; }
}
lc_tient_verrou() { grep -qx "cible $1" "$lc_c/.git/factory-suite.lock" 2>/dev/null || { echo "verrou de la machine non tenu par $1"; return 1; }; }
lc_fin_machine() { # lc_fin_machine <issue> <raison> : feu vert ; la suite finit OK sur la machine pour cette raison, puis verrou et créneau 3 sont libres
  garde_git lc_fin_machine || return $?
  local j; j="$(lc_journal_courant "$1")"
  : > "$lc_bin/feu"; lc_fini "$j"
  lc_jusqu_a test ! -e "$lc_c/.git/factory-suite.lock" -a ! -e "$lc_creneaux/3"
  rm -f "$lc_bin"/feu*
  grep -qx "SUITE SUR LA MACHINE : $2" "$j" && [ "$(tail -n 1 "$j")" = "SUITE FIN : OK" ] || { echo "journal : $(lc_une_seule_ligne < "$j")"; return 1; }
}

# Constat 2 : « run » refusé à la suite qui tient le créneau 3 : repli sur la machine, sous le verrou
lc_pret; lc_signaux_neufs
lc_part 3 001-01; lc_part 3 001-02
verifier "ca06_troisième suite dont le « run » est refusé : lancée, elle attend sur la machine" 0 "" lc_lance_feu 001-03 FAUX_RUN_REFUS=125
verifier "ca06_cette suite tient le créneau 3" 0 "" grep -qx "cible 001-03" "$lc_creneaux/3"
verifier "ca06_cette suite tient le verrou des suites sur la machine" 0 "" lc_tient_verrou 001-03
verifier "ca06_son repli finit bien, verrou et créneau 3 rendus" 0 "" lc_fin_machine 001-03 "démarrage du conteneur refusé"
lc_termine 001-01; lc_termine 001-02; lc_libre

# Constat 1 : le créneau 3 n'est attribué qu'à un commit dont les scripts le connaissent
lc_pret; lc_signaux_neufs
lc_ancienne_creneaux 001-03
lc_part 3 001-01; lc_part 3 001-02
: > "$lc_bin/appels"
verifier "ca06_branche d'avant le troisième créneau, maximum 3, créneaux 1 et 2 tenus : lancée sur la machine" 0 "" lc_lance_feu 001-03
verifier "ca06_cette branche ne prend pas le créneau 3" 0 "" test ! -e "$lc_creneaux/3"
verifier "ca06_cette branche tient le verrou des suites sur la machine" 0 "" lc_tient_verrou 001-03
verifier "ca06_sa suite finit bien sur la machine" 0 "" lc_fin_machine 001-03 "branche sans les scripts de la suite en conteneur de cette version"
verifier "ca06_aucun conteneur démarré pour cette branche" 1 "" grep -q '^docker run' "$lc_bin/appels"
lc_termine 001-02
for lc_m in 2 3; do
  lc_signaux_neufs
  verifier "ca06_la même branche, maximum $lc_m, créneau 2 libre : lancée" 0 "^SUITE LANCÉE : fin-issue 001-03 " lc_issue "$lc_m" 001-03
  lc_jusqu_a lc_pret_ou_fini 001-03 "$(lc_journal_courant 001-03)"
  verifier "ca06_la même branche, maximum $lc_m : elle tourne en conteneur dans le créneau 2" 0 "" test -e "$lc_bin/signal.001-03.pret" -a -e "$lc_creneaux/2"
  lc_signal 001-03; lc_fini "$(lc_journal_courant 001-03)"; lc_jusqu_a lc_sans_cible 001-03
done
lc_termine 001-01; lc_libre
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
