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
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
