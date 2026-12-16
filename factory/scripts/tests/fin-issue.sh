#!/usr/bin/env bash
# Tests de factory/scripts/fin-issue.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "fin-issue.sh" \
  docs/prd/001-m.md factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/verify-clean.sh factory/scripts/tests/golden/ca07-fin-issue-resumes.txt scripts/fin-issue.sh scripts/verify-clean.sh; then
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT # ces cas relancent fin-issue.sh sur le même commit : sans réutilisation (013-02)
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q .; printf 'args.txt\n' > .gitignore
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"
issue_id "$p" 001-02 "En cours" docs/prd/001-m.md "[CA-99]" "[]"
maven() { printf "echo '[INFO] Tests run: %s, Failures: 0, Errors: 0, Skipped: %s'" "$1" "$2"; }
fin_projet "$(maven 7 0)"; court="$(git rev-parse --short HEAD)"
verifier_exact "fin-issue : dernière ligne de succès" 0 "FIN-ISSUE OK 001-01 $court : 7 tests, 0 échec, 0 ignoré" sh -c 'scripts/fin-issue.sh 001-01 2>&1 | tail -1; exit $(scripts/fin-issue.sh 001-01 >/dev/null 2>&1; echo $?)'
verifier "fin-issue : commit vérifié complet affiché" 0 "Commit vérifié : $(git rev-parse HEAD)" scripts/fin-issue.sh 001-01
verifier "fin-issue : critère manquant" 1 "FIN-ISSUE ECHEC : .*critère" scripts/fin-issue.sh 001-02
verifier "fin-issue : issue inconnue = 64" 64 "Aucune issue" scripts/fin-issue.sh 999
verifier "fin-issue : sans argument = 64" 64 "Usage" scripts/fin-issue.sh
verifier "fin-issue : argument après l'issue sans -- = 64" 64 "Usage" scripts/fin-issue.sh 001-01 x
fin_projet "exit 3"
verifier "fin-issue : build rouge" 1 "FIN-ISSUE ECHEC : .*build" scripts/fin-issue.sh 001-01
fin_projet "$(maven 7 6)"
verifier "fin-issue : tests ignorés = échec" 1 "FIN-ISSUE ECHEC : 6 test\(s\) ignoré" scripts/fin-issue.sh 001-01
printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=6\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : ignorés autorisés par la configuration" 0 "FIN-ISSUE OK 001-01 .* : 7 tests, 0 échec, 6 ignorés \(autorisés\)" scripts/fin-issue.sh 001-01
printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=5\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : plus d'ignorés que l'autorisation = échec (borne)" 1 "FIN-ISSUE ECHEC : 6 test\(s\) ignoré" scripts/fin-issue.sh 001-01
printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=abc\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : autorisation invalide = 64" 64 "END_ISSUE_ALLOWED_SKIPPED_TESTS invalide" scripts/fin-issue.sh 001-01
git rm -qf .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
fin_projet "echo bonjour"
verifier "fin-issue : nombre illisible = échec dit clairement" 1 "FIN-ISSUE ECHEC : nombre de tests ignorés illisible" scripts/fin-issue.sh 001-01
printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : illisible autorisé explicitement" 0 "FIN-ISSUE OK 001-01 .* : tests non comptés, ignorés inconnus \(autorisé\)" scripts/fin-issue.sh 001-01
git rm -qf .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
fin_projet "$(maven 0 0)"
verifier "fin-issue : zéro test = échec" 1 "FIN-ISSUE ECHEC : aucun test" scripts/fin-issue.sh 001-01
fin_projet "echo '= 5 passed, 2 skipped in 0.1s ='"
verifier "fin-issue : ignorés lus chez pytest" 1 "FIN-ISSUE ECHEC : 2 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Ran 4 tests in 0.1s'; echo 'OK (skipped=1)'"
verifier "fin-issue : ignorés lus chez unittest" 1 "FIN-ISSUE ECHEC : 1 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Ran 4 tests in 0.1s'; echo OK"
verifier "fin-issue : unittest sans ignoré" 0 "FIN-ISSUE OK 001-01 .* : 4 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'TESTS OK : 9 vérifications'"
verifier "fin-issue : suite de la factory" 0 "FIN-ISSUE OK 001-01 .* : 9 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '[INFO] Tests run: 5, Failures: 0, Errors: 0, Skipped: 2'; echo '[INFO] Tests run: 3, Failures: 0, Errors: 0, Skipped: 0'"
verifier "verify-clean : Maven, les résumés de plusieurs modules sont additionnés" 0 "Tests : Tests run: 8, Failures: 0, Errors: 0, Skipped: 2" scripts/verify-clean.sh
verifier "fin-issue : ignorés d'un premier module vus" 1 "FIN-ISSUE ECHEC : 2 test\(s\) ignoré" scripts/fin-issue.sh 001-01
ecrit="$p/args.txt"
fin_projet "printf '[%s]\n' \"\$@\" > '$ecrit'; $(maven 1 0)"
verifier "fin-issue : argument avec espaces après --" 0 "FIN-ISSUE OK" scripts/fin-issue.sh 001-01 -- "-Dessai.chrome=/A B/Google Chrome"
[ "$(cat args.txt)" = "[-Dessai.chrome=/A B/Google Chrome]" ] && ok "fin-issue : l'argument arrive entier" || ko "fin-issue : l'argument arrive entier" "$(cat args.txt)"
printf 'END_ISSUE_BUILD_ARGUMENTS=-Dx=/A B/C D|-Pessai\n' > .factory.local.conf; printf '.factory.local.conf\n' >> .gitignore; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : arguments de la configuration" 0 "FIN-ISSUE OK" scripts/fin-issue.sh 001-01 -- -Z
[ "$(cat args.txt)" = "[-Dx=/A B/C D]
[-Pessai]
[-Z]" ] && ok "fin-issue : configuration découpée sur |, espaces gardés, puis arguments de --" || ko "fin-issue : configuration découpée" "$(cat args.txt)"
# Revue, itération 1
: > .factory.local.conf; gc_() { garde_git gc_ "$@" || return $?; git -c user.name=t -c user.email=t@t "$@"; }
fin_projet "echo '[ERROR] Tests run: 5, Failures: 2, Errors: 1, Skipped: 0'"
verifier "fin-issue : échecs Maven avec un build au code 0" 1 "FIN-ISSUE ECHEC : 3 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo '= 3 failed, 2 passed in 0.1s ='"
verifier "fin-issue : échecs pytest avec un build au code 0" 1 "FIN-ISSUE ECHEC : 3 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo '= 1 error, 2 passed in 0.1s ='"
verifier "fin-issue : erreur pytest" 1 "FIN-ISSUE ECHEC : 1 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo '= 5 passed, 2 deselected, 1 xfailed in 0.1s ='"
verifier "fin-issue : pytest deselected et xfailed comptés comme ignorés" 1 "FIN-ISSUE ECHEC : 3 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Ran 4 tests in 0.1s'; echo 'OK (skipped=2)'; echo 'Ran 4 tests in 0.1s'; echo OK"
verifier "verify-clean : suites unittest additionnées" 0 "Tests : Ran 8 tests ; OK \(skipped=2\)" scripts/verify-clean.sh
verifier "fin-issue : ignorés de la première suite unittest vus" 1 "FIN-ISSUE ECHEC : 2 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Ran 4 tests in 0.1s'; echo 'FAILED (failures=1, errors=2)'"
verifier "fin-issue : échecs unittest avec un build au code 0" 1 "FIN-ISSUE ECHEC : 3 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo 'Tests:       1 skipped, 2 failed, 5 passed, 8 total'"
verifier "fin-issue : jest, échecs lus" 1 "FIN-ISSUE ECHEC : 2 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo 'Tests:       1 skipped, 5 passed, 6 total'"
verifier "fin-issue : jest, ignorés lus" 1 "FIN-ISSUE ECHEC : 1 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Tests:       5 passed, 5 total'"
verifier "fin-issue : jest, succès" 0 "FIN-ISSUE OK 001-01 .* : 5 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "printf 'ℹ tests 5\nℹ pass 4\nℹ fail 0\nℹ cancelled 0\nℹ skipped 1\nℹ todo 0\n'"
verifier "fin-issue : node:test, ignorés lus" 1 "FIN-ISSUE ECHEC : 1 test\(s\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "printf '# tests 5\n# pass 3\n# fail 1\n# cancelled 1\n# skipped 0\n# todo 0\n'"
verifier "fin-issue : node:test en TAP, échecs lus" 1 "FIN-ISSUE ECHEC : 2 test\(s\) en échec" scripts/fin-issue.sh 001-01
fin_projet "printf '# tests 5\n# pass 5\n# fail 0\n# cancelled 0\n# skipped 0\n# todo 0\n'"
verifier "fin-issue : node:test, succès" 0 "FIN-ISSUE OK 001-01 .* : 5 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'; true"
verifier "fin-issue : arguments de ligne de commande signalés" 0 "FIN-ISSUE OK .* ; arguments : -Dtest=Seul \(ligne de commande\)" scripts/fin-issue.sh 001-01 -- -Dtest=Seul
printf 'END_ISSUE_BUILD_ARGUMENTS=-Pessai\n' > .factory.local.conf
verifier "fin-issue : arguments de configuration signalés" 0 "FIN-ISSUE OK .* ; arguments : -Pessai \(configuration\)" scripts/fin-issue.sh 001-01
: > .factory.local.conf
fin_projet "echo '[INFO] Tests run: 2, Failures: 0, Errors: 0, Skipped: 1'"
verifier "fin-issue : autorisation venue de l'environnement signalée" 0 "FIN-ISSUE OK .* ; autorisation d'ignorés venue de l'environnement" env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=1 scripts/fin-issue.sh 001-01
fin_projet "echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
touch cache-invisible; git -c status.showUntrackedFiles=no status --porcelain >/dev/null; git config status.showUntrackedFiles no
verifier "fin-issue : non suivi vu malgré status.showUntrackedFiles=no" 1 "FIN-ISSUE ECHEC : arbre Git non propre" scripts/fin-issue.sh 001-01
git config --unset status.showUntrackedFiles; : > .gitignore.tmp; /bin/rm -f cache-invisible .gitignore.tmp
printf 'marque\n' > marque.txt; git add marque.txt; gc_ commit -qm marque; git update-index --skip-worktree marque.txt; printf 'x\n' >> marque.txt
verifier "fin-issue : fichier skip-worktree refusé" 1 "FIN-ISSUE ECHEC : fichiers marqués" scripts/fin-issue.sh 001-01
git update-index --no-skip-worktree marque.txt; git update-index --assume-unchanged marque.txt
verifier "fin-issue : fichier assume-unchanged refusé" 1 "FIN-ISSUE ECHEC : fichiers marqués" scripts/fin-issue.sh 001-01
git update-index --no-assume-unchanged marque.txt; git checkout -q -- marque.txt 2>/dev/null || printf 'marque\n' > marque.txt
printf 'void ca77_x() {}\n' > src/test/Ignore.java; printf 'src/test/Ignore.java\n' >> .gitignore; git add .gitignore; gc_ commit -qm ignore
issue_id "$p" 001-03 "En cours" docs/prd/001-m.md "[CA-77]" "[]"; git add -A; gc_ commit -qm i3
verifier "fin-issue : test dans un fichier ignoré, critère manquant" 1 "FIN-ISSUE ECHEC : .*critère sans test" scripts/fin-issue.sh 001-03
fin_projet "touch '$p/pendant.txt'; echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
verifier "fin-issue : arbre modifié pendant la vérification" 1 "FIN-ISSUE ECHEC : arbre Git modifié pendant" scripts/fin-issue.sh 001-01
/bin/rm -f pendant.txt
fin_projet "echo 'Ran 3 tests in 0.1s'; echo 'FAILED (unexpected successes=1)'"
verifier "fin-issue : verdict FAILED sans échec compté" 1 "FIN-ISSUE ECHEC : .*verdict FAILED" scripts/fin-issue.sh 001-01
fin_projet "echo 'Tests:       1 skipped, 5 passed, 6 total'; echo 'Tests:       2 passed, 2 total'"
verifier "fin-issue : jest, ignorés du premier résumé vus" 1 "FIN-ISSUE ECHEC : 1 test\\(s\\) ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '= 1 failed, 1 passed in 0.1s ='; echo '= 2 passed in 0.1s ='"
verifier "fin-issue : pytest unit puis integ, échec du premier vu" 1 "FIN-ISSUE ECHEC : 1 test\\(s\\) en échec" scripts/fin-issue.sh 001-01
fin_projet "echo '= 3 passed in 0.1s ='; echo '= 2 passed, 1 skipped in 0.1s ='"
verifier "verify-clean : résumés pytest additionnés" 0 "Tests : 5 passed, 1 skipped" scripts/verify-clean.sh
fin_projet "printf '# tests 2\\n# pass 1\\n# fail 1\\n# cancelled 0\\n# skipped 0\\n# todo 0\\n# tests 3\\n# pass 3\\n# fail 0\\n# cancelled 0\\n# skipped 0\\n# todo 0\\n'"
verifier "fin-issue : deux blocs node:test, échec du premier vu" 1 "FIN-ISSUE ECHEC : 1 test\\(s\\) en échec" scripts/fin-issue.sh 001-01
fin_projet "touch '$p/cree.txt'; echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"; git config status.showUntrackedFiles no
verifier "fin-issue : fichier créé par le build vu malgré status.showUntrackedFiles=no" 1 "FIN-ISSUE ECHEC : arbre Git modifié pendant" scripts/fin-issue.sh 001-01
git config --unset status.showUntrackedFiles; /bin/rm -f cree.txt
fin_projet "echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
verifier "fin-issue : TESTS_DIR absolu refusé" 64 "FIN-ISSUE ECHEC : TESTS_DIR" env TESTS_DIR="$p/src/test" scripts/fin-issue.sh 001-01
verifier "fin-issue : TESTS_DIR avec .. refusé" 64 "FIN-ISSUE ECHEC : TESTS_DIR" env TESTS_DIR="src/../../x" scripts/fin-issue.sh 001-01
verifier "fin-issue : TESTS_DIR relatif admis" 0 "FIN-ISSUE OK" env TESTS_DIR="src/test" scripts/fin-issue.sh 001-01
# Configuration lue dans l'extraction de HEAD (F-05) : dossier de tests bash réglé par .factory.conf commité.
git rm -q -f src/test/A.java; mkdir -p tests-bash autre; printf 'verifier "ca10_x" 0 "" true\n' > tests-bash/run.sh; printf 'rien\n' > autre/LISEZMOI
printf 'args.txt\n.factory.local.conf\n' > .gitignore; printf 'TESTS_DIR=tests-bash\n' > .factory.conf; commit_tout
verifier "ca19_dossier réglé par .factory.conf : issue couverte = FIN-ISSUE OK" 0 "FIN-ISSUE OK 001-01 " scripts/fin-issue.sh 001-01
verifier "ca19_critère sans cas = ECHEC critère sans test" 1 "FIN-ISSUE ECHEC : .*critère sans test" scripts/fin-issue.sh 001-02
verifier_exact "ca19_la raison « critère sans test » est absente du succès" 0 "" sh -c 'scripts/fin-issue.sh 001-01 2>&1 | grep "critère sans test"; true'
printf 'TESTS_DIR=autre\n' > .factory.local.conf
verifier "ca25_.factory.local.conf non versionné ignoré dans l'extraction" 0 "FIN-ISSUE OK 001-01 " scripts/fin-issue.sh 001-01
/bin/rm -f .factory.local.conf
verifier "ca25_FACTORY_TESTS_DIR s'applique dans l'extraction" 1 "FIN-ISSUE ECHEC : .*critère sans test" env FACTORY_TESTS_DIR=autre scripts/fin-issue.sh 001-01
REFUS="FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif"
for mauvais in "$p/tests-bash" .. ../x a/../b x/..; do
  etiquette="${mauvais#"$p"/}"; [ "$etiquette" != "tests-bash" ] || etiquette="chemin absolu"
  verifier "ca20_variable TESTS_DIR=$etiquette refusée, sans build" 64 "^$REFUS" env TESTS_DIR="$mauvais" scripts/fin-issue.sh 001-01
  verifier "ca20_FACTORY_TESTS_DIR=$etiquette refusée" 64 "^$REFUS" env FACTORY_TESTS_DIR="$mauvais" scripts/fin-issue.sh 001-01
  printf 'TESTS_DIR=%s\n' "$mauvais" > .factory.local.conf
  verifier "ca20_.factory.local.conf TESTS_DIR=$etiquette refusé" 64 "^$REFUS" scripts/fin-issue.sh 001-01
  /bin/rm -f .factory.local.conf
  printf 'TESTS_DIR=%s\n' "$mauvais" > .factory.conf; commit_tout
  verifier "ca20_.factory.conf TESTS_DIR=$etiquette refusé" 64 "^$REFUS" scripts/fin-issue.sh 001-01
  printf 'TESTS_DIR=tests-bash\n' > .factory.conf; commit_tout
done
# Le refus précède le build : un build qui laisserait une trace n'est pas lancé.
fin_projet "touch '$p/build-lance.txt'; echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
printf 'TESTS_DIR=../x\n' > .factory.conf; commit_tout
verifier "ca20_aucun build lancé avant le refus" 64 "^$REFUS" scripts/fin-issue.sh 001-01
[ ! -e build-lance.txt ] && ok "ca20_build non lancé (aucune trace)" || ko "ca20_build non lancé" "build-lance.txt existe"
/bin/rm -f build-lance.txt
git rm -q -f -r tests-bash autre .factory.conf; printf 'args.txt\n' > .gitignore; commit_tout
fin_projet "echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
# Plusieurs types de résumé : un seul serait lu, les ignorés ou échecs des autres se perdraient.
MELANGE='FIN-ISSUE ECHEC : nombre de tests ignorés illisible dans le résumé \(« plusieurs types de résumé'
M_OK="echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
fin_projet "$M_OK && echo 'Tests: 4 skipped, 5 passed, 9 total'"
verifier "fin-issue : Maven puis jest = résumé illisible" 1 "$MELANGE \(Maven, jest\)" scripts/fin-issue.sh 001-01
verifier "verify-clean : Maven puis jest, code du build gardé" 0 "VERIFY OK" scripts/verify-clean.sh
fin_projet "echo 'Ran 1 test in 0.001s'; echo OK; echo '2 passed, 4 skipped'"
verifier "fin-issue : unittest puis pytest = résumé illisible" 1 "$MELANGE \(unittest, pytest\)" scripts/fin-issue.sh 001-01
fin_projet "echo '= 1 passed in 0.1s ='; echo 'Tests: 4 skipped, 1 passed, 5 total'"
verifier "fin-issue : pytest puis jest = résumé illisible" 1 "$MELANGE \(pytest, jest\)" scripts/fin-issue.sh 001-01
fin_projet "echo 'Tests: 1 failed, 1 passed, 2 total'; echo '= 3 passed in 0.1s ='"
verifier "fin-issue : échec jest avant pytest, enchaînés par ; = résumé illisible" 1 "$MELANGE \(pytest, jest\)" scripts/fin-issue.sh 001-01
fin_projet "$M_OK; echo 'Tests: 4 skipped, 5 passed, 9 total'"
verifier "fin-issue : END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown tolère aussi ce résumé, et le dit" 0 "FIN-ISSUE OK 001-01 .* : tests non comptés, ignorés inconnus \(autorisé\)" env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01
# Une ligne de journal qui ressemble à un résumé n'en est pas un.
fin_projet "echo '=== build failed ==='; echo '3 passed checks'; echo 'Ran 3 tests in the previous phase'; echo 'Tests: compiled 3 total'; echo '# tests 5'; echo '2 failed logins'; $M_OK"
verifier "fin-issue : Maven et lignes de journal ordinaires, pas de faux échec" 0 "FIN-ISSUE OK 001-01 .* : 1 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo 'Ran 3 tests in the previous phase'; echo '= 2 passed in 0.1s ='"
verifier "fin-issue : pytest et « Ran n tests in » de journal, pas de faux échec" 0 "FIN-ISSUE OK 001-01 .* : 2 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '=== build failed ==='; echo 'Tests: 2 passed, 2 total'"
verifier "fin-issue : jest et ligne « build failed », pas de faux échec" 0 "FIN-ISSUE OK 001-01 .* : 2 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '= 3 passed in 0.1s ='; echo '= 2 passed in 0.1s ='"
verifier "fin-issue : un seul lanceur répété reste additionné" 0 "FIN-ISSUE OK 001-01 .* : 5 tests, 0 échec, 0 ignoré" scripts/fin-issue.sh 001-01
fin_projet "echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
out="$(env TMPDIR="$p/absent" scripts/fin-issue.sh 001-01 2>&1)"; code=$?; [ "$code" -eq 1 ] && [ "$(printf '%s\n' "$out" | tail -1 | cut -c1-15)" = "FIN-ISSUE ECHEC" ] && ok "fin-issue : mktemp en échec, dernière ligne écrite" || ko "fin-issue : mktemp en échec, dernière ligne écrite" "$code $out"
touch nouveau.txt
verifier "fin-issue : fichier non suivi = échec (il serait testé sans être dans le commit)" 1 "FIN-ISSUE ECHEC : arbre Git non propre" scripts/fin-issue.sh 001-01
: > nouveau.txt; git add nouveau.txt
verifier "fin-issue : modification non commitée = échec" 1 "FIN-ISSUE ECHEC : arbre Git non propre" scripts/fin-issue.sh 001-01
git -c user.name=t -c user.email=t@t commit -qm n
: > .factory.local.conf # sans argument : la commande de build ci-dessous les recopierait dans la ligne de résumé
fin_projet "git -C '$p' -c user.name=t -c user.email=t@t commit -q --allow-empty -m pendant; $(maven 1 0)"
verifier "fin-issue : commit pendant la vérification = échec" 1 "FIN-ISSUE ECHEC : HEAD a changé" scripts/fin-issue.sh 001-01
unset FACTORY_REUSE_SUITE_RESULT
fi
if section "fin-issue.sh : résultat gardé" \
  factory/scripts/fin-issue.sh factory/scripts/verify-clean.sh scripts/fin-issue.sh scripts/verify-clean.sh docs/prd/001-m.md; then
unset FACTORY_REUSE_SUITE_RESULT
DATE_ISO='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z'
# CA-09 : fin-issue.sh sur un commit déjà vérifié ne relance pas le build, mais refait tous ses contrôles.
gr_projet; court="$(git rev-parse --short HEAD)"; gr_amorcer; avant="$(gr_builds)"
sortie="$(scripts/fin-issue.sh 001-01 2>&1)"; code=$?
gr_egal "ca09_le build ne tourne pas" "$avant" "$(gr_builds)"
printf '%s\n' "$sortie" | tail -1 | grep -Eq "^FIN-ISSUE OK 001-01 $court : 5 tests, 0 échec, 0 ignoré ; suite réutilisée \(vérifiée le $DATE_ISO\)\$" && [ "$code" -eq 0 ] && ok "ca09_dernière ligne : FIN-ISSUE OK … ; suite réutilisée (vérifiée le <date>)" || ko "ca09_dernière ligne" "$code $sortie"
sortie="$(scripts/fin-issue.sh 001-02 2>&1)"; code=$?
gr_egal "ca09_critère sans test : FIN-ISSUE ECHEC malgré la réutilisation" "1 FIN-ISSUE ECHEC : critère sans test" "$code $(printf '%s\n' "$sortie" | tail -1)"
gr_egal "ca09_la réutilisation a bien eu lieu pour l'échec" "$avant" "$(gr_builds)"
# CS-04 : le résultat gardé est une donnée, jamais exécutée.
gr_commande "echo x >> '$gr_cpt'; echo 'TESTS OK : 5 vérifications'; : '\$(touch marque)'"; gr_amorcer; gr_f="$(gr_fichier)"
avant="$(gr_builds)"; sortie="$(scripts/fin-issue.sh 001-01 2>&1)"
[ ! -e marque ] && [ ! -e "$p/marque" ] && gr_egal "cs04_commande avec \$(touch marque) : réutilisée sans rien exécuter" "$avant" "$(gr_builds)" || ko "cs04_marque créée" "$(ls)"
cp -p "$gr_f" "$p.orig"
sed "s/^Tests : .*/Tests : $(printf '\033')[31mFIN-ISSUE OK 001-01 abc/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && gr_recontrole "$gr_f"
avant="$(gr_builds)"; sortie="$(scripts/fin-issue.sh 001-01 2>&1)"
gr_egal "cs04_ESC et FIN-ISSUE OK dans la ligne Tests, empreinte recalculée : ignoré, le build tourne" "$((avant + 1))" "$(gr_builds)"
gr_sans_controle "$sortie" && ok "cs04_aucun caractère de contrôle dans la sortie" || ko "cs04_aucun caractère de contrôle dans la sortie" "$(printf '%s' "$sortie" | head -3 | tr '\n' '|')"
gr_egal "cs04_seule la dernière ligne commence par FIN-ISSUE" "1" "$(printf '%s\n' "$sortie" | grep -c '^FIN-ISSUE')"
printf '%s\n' "$sortie" | tail -1 | grep -q '^FIN-ISSUE' && ok "cs04_la ligne FIN-ISSUE est la dernière" || ko "cs04_la ligne FIN-ISSUE est la dernière" "$sortie"
[ ! -e marque ] && [ ! -e "$p/marque" ] && ok "cs04_marque n'existe pas" || ko "cs04_marque n'existe pas" "$(ls)"
# Même texte sans ESC, empreinte recalculée : la ligne est réutilisée comme donnée, sans jamais ouvrir une ligne FIN-ISSUE.
cp -p "$p.orig" "$gr_f"; sed "s/^Tests : .*/Tests : FIN-ISSUE OK 001-01 abc : 1 tests, 0 échec, 0 ignoré/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && gr_recontrole "$gr_f"
sortie="$(scripts/fin-issue.sh 001-01 2>&1)"
gr_egal "cs04_texte FIN-ISSUE OK dans la ligne Tests : une seule ligne FIN-ISSUE, la dernière" "1 FIN-ISSUE ECHEC" "$(printf '%s\n' "$sortie" | grep -c '^FIN-ISSUE') $(printf '%s\n' "$sortie" | tail -1 | cut -c1-15)"
# CS-05 : aucune réutilisation silencieuse.
gr_projet; ma_commande="echo x >> '$gr_cpt'; echo 'TESTS OK : 5 vérifications'; : \"\$@\""
env COMMANDE_VERIFY="$ma_commande" scripts/verify-clean.sh -- -Dx=1 >/dev/null 2>&1
sortie="$(env COMMANDE_VERIFY="$ma_commande" scripts/verify-clean.sh -- -Dx=1 2>&1)"
gr_egal "cs05_verify-clean : « Résultat réutilisé » précède « Tests : »" "1 2" "$(printf '%s\n' "$sortie" | grep -n '^Résultat réutilisé' | cut -d: -f1) $(printf '%s\n' "$sortie" | grep -n '^Tests :' | cut -d: -f1)"
sortie="$(env COMMANDE_VERIFY="$ma_commande" scripts/fin-issue.sh 001-01 -- -Dx=1 2>&1)"
printf '%s\n' "$sortie" | tail -1 | grep -Eq "^FIN-ISSUE OK 001-01 .* ; arguments : -Dx=1 \(ligne de commande\) ; commande de build venue de COMMANDE_VERIFY ; suite réutilisée \(vérifiée le $DATE_ISO\)\$" && ok "cs05_fin-issue : la mention finit la ligne OK, après les notes d'arguments et de COMMANDE_VERIFY" || ko "cs05_fin-issue : ordre des notes" "$(printf '%s\n' "$sortie" | tail -1)"
gr_egal "cs05_fin-issue : le build n'a tourné qu'une fois" "1" "$(gr_builds)"
sortie="$(env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=1 COMMANDE_VERIFY="$ma_commande" scripts/fin-issue.sh 001-01 -- -Dx=1 2>&1)"
printf '%s\n' "$sortie" | tail -1 | grep -Eq "autorisation d'ignorés venue de l'environnement ; suite réutilisée \(vérifiée le $DATE_ISO\)\$" && ok "cs05_fin-issue : la mention finit la ligne, même après la note d'autorisation" || ko "cs05_fin-issue : note d'autorisation" "$(printf '%s\n' "$sortie" | tail -1)"
fi
if section "fin-issue.sh : clés aux noms anglais et valeurs anglaises (PRD 020, CA-04, CA-10)" \
  docs/prd/001-m.md factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/verify-clean.sh scripts/fin-issue.sh scripts/migrer-config.sh scripts/verify-clean.sh; then
v20_reuse="${FACTORY_REUSE_SUITE_RESULT-v20_absente}" # valeur d'avant, rendue à la fin de la section : une variable exportée ici fausserait les sections qui suivent
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q .; printf 'args.txt\n' > .gitignore
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"
v20_fin_projet() { # v20_fin_projet <commande de build> : dépôt git propre dont le build double est <commande>, un test ca10 dans src/test
  garde_git v20_fin_projet || return $?
  printf '%s\n' "$1" > .factory-verify; printf 'void ca10_x() {}\n' > src/test/A.java
  git add -A >/dev/null; git -c user.name=t -c user.email=t@t commit -qm "etat $RANDOM" --allow-empty
}
# CA-04 : END_ISSUE_BUILD_ARGUMENTS et END_ISSUE_ALLOWED_SKIPPED_TESTS lus sous leurs nouveaux noms
v20_fin_projet "printf '[%s]\\n' \"\$@\" > '$p/args.txt'; echo '[INFO] Tests run: 2, Failures: 0, Errors: 0, Skipped: 1'"
printf 'END_ISSUE_BUILD_ARGUMENTS=-Pessai|-Dx=1\nEND_ISSUE_ALLOWED_SKIPPED_TESTS=1\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "ca04_END_ISSUE_ALLOWED_SKIPPED_TESTS=1 : un test ignoré est admis, sans avertissement" 0 "FIN-ISSUE OK 001-01 .* : 2 tests, 0 échec, 1 ignoré \(autorisé\) ; arguments : -Pessai -Dx=1 \(configuration\)$" scripts/fin-issue.sh 001-01
[ "$(cat args.txt)" = "[-Pessai]
[-Dx=1]" ] && ok "ca04_le build double reçoit les arguments de END_ISSUE_BUILD_ARGUMENTS" || ko "ca04_le build double reçoit les arguments de END_ISSUE_BUILD_ARGUMENTS" "$(cat args.txt 2>&1)"
verifier_exact "ca04_aucun avertissement avec les nouveaux noms" 0 "" sh -c 'scripts/fin-issue.sh 001-01 2>&1 >/dev/null'
verifier "ca04_FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS dans l'environnement : la ligne OK le signale" 0 "FIN-ISSUE OK .* ; autorisation d'ignorés venue de l'environnement" env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=1 scripts/fin-issue.sh 001-01
verifier "ca04_FACTORY_END_ISSUE_BUILD_ARGUMENTS dans l'environnement : la ligne OK le dit" 0 "FIN-ISSUE OK .* ; arguments : -Pautre \(environnement\)" env FACTORY_END_ISSUE_BUILD_ARGUMENTS=-Pautre scripts/fin-issue.sh 001-01
git rm -q -f .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
# Anciens noms : encore lus, avec l'avertissement de RG-05 (une seule fois), la ligne OK inchangée
printf 'FIN_ISSUE_IGNORES_AUTORISES=1\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier_exact "ca04_FIN_ISSUE_IGNORES_AUTORISES (ancien nom) : un ignoré admis, un seul avertissement de RG-05 et aucun autre texte" 0 "AVERTISSEMENT : clé FIN_ISSUE_IGNORES_AUTORISES obsolète (.factory.conf) : renommez-la END_ISSUE_ALLOWED_SKIPPED_TESTS (scripts/migrer-config.sh)" sh -c 'scripts/fin-issue.sh 001-01 2>&1 >/dev/null'
git rm -q -f .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf

# CA-10 : unknown accepté, inconnu traduit avec avertissement, le reste refusé (64)
v20_fin_projet "echo bonjour"
verifier "ca10_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown : résumé illisible admis" 0 "FIN-ISSUE OK 001-01 .* : tests non comptés, ignorés inconnus \(autorisé\)" env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01
verifier_exact "ca10_unknown : aucun avertissement" 0 "" sh -c 'FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01 2>&1 >/dev/null'
verifier_exact "ca10_inconnu (ancienne valeur) : traduit, avec l'avertissement de RG-09 une seule fois" 0 "AVERTISSEMENT : valeur inconnu obsolète pour END_ISSUE_ALLOWED_SKIPPED_TESTS : écrivez unknown" sh -c 'FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=inconnu scripts/fin-issue.sh 001-01 2>&1 >/dev/null'
verifier "ca10_inconnu : le résultat est le même que unknown" 0 "FIN-ISSUE OK 001-01 .* : tests non comptés, ignorés inconnus \(autorisé\)" env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=inconnu scripts/fin-issue.sh 001-01
for v in Unknown UNKNOWN Inconnu 'inconnu ' 'unknown ' $'unknown\n' $'inconnu\n' Yes YES yes $'yes\n' 'oui ' oui 'unknown 1' -1 1.5; do
  verifier "ca10_END_ISSUE_ALLOWED_SKIPPED_TESTS=« $(printf '%s' "$v" | tr '\n' '~') » : refusé (64), message au nouveau nom, aucun build" 64 "^END_ISSUE_ALLOWED_SKIPPED_TESTS invalide : vide, entier >= 0 ou « unknown » attendu\.$" env "FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=$v" scripts/fin-issue.sh 001-01
done
# Dossier de tests : refus d'un chemin hors du dépôt sous le nouveau comme sous l'ancien nom, message au nouveau nom
for nom in TESTS_DIR DOSSIER_TESTS FACTORY_TESTS_DIR FACTORY_DOSSIER_TESTS; do
  verifier "ca04_$nom absolu : refusé (64), message au nouveau nom" 64 "^FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif à l'intérieur du dépôt$" env "$nom=/etc" scripts/fin-issue.sh 001-01
  verifier "ca04_$nom avec .. : refusé (64), message au nouveau nom" 64 "^FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif à l'intérieur du dépôt$" env "$nom=../x" scripts/fin-issue.sh 001-01
done
for nom in TESTS_DIR DOSSIER_TESTS; do
  printf '%s=/etc\n' "$nom" > .factory.local.conf
  verifier "ca04_$nom absolu dans .factory.local.conf : refusé (64)" 64 "^FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif" scripts/fin-issue.sh 001-01
  /bin/rm -f .factory.local.conf; printf '%s=../x\n' "$nom" > .factory.conf
  verifier "ca04_$nom avec .. dans .factory.conf : refusé (64)" 64 "^FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif" scripts/fin-issue.sh 001-01
  /bin/rm -f .factory.conf
done
# PRD 025, issue 025-02, CA-07 : les autres résumés ne changent pas d'un octet. Référence : la dernière ligne et le code de fin-issue.sh avant le PRD 025 (30a2c4e),
# une ligne « <cas>|<code>|<dernière ligne> » par cas, le commit remplacé par <c>.
v25_cas_reference() { # v25_cas_reference <fichier> : les cas, un par ligne « <cas>|<autorisation>|<commande de build> » ; rend « <cas>|<code>|<dernière ligne> »
  local cas aut build derniere code
  while IFS='|' read -r cas aut build; do
    [ -n "$cas" ] || continue
    fin_projet "$build"
    derniere="$(env "FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=$aut" scripts/fin-issue.sh 001-01 2>&1 | tail -1 | sed -E 's/^(FIN-ISSUE OK 001-01 )[0-9a-f]+ /\1<c> /')"
    env "FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=$aut" scripts/fin-issue.sh 001-01 >/dev/null 2>&1; code=$?
    printf '%s|%s|%s\n' "$cas" "$code" "$derniere"
  done < "$1"
}
cat > "$racine_tmp/v25-cas" <<'CAS'
suite OK||echo 'TESTS OK : 120 vérifications'
Maven sans ignoré||echo '[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 0'
Maven ignorés refusés||echo '[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 6'
Maven ignorés autorisés|6|echo '[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 6'
Maven en échec||echo '[INFO] Tests run: 7, Failures: 1, Errors: 1, Skipped: 0'; exit 1
pytest sans ignoré||echo '= 5 passed in 0.1s ='
pytest ignorés||echo '= 5 passed, 2 skipped in 0.1s ='
jest sans ignoré||echo 'Tests:       5 passed, 5 total'
jest ignorés||echo 'Tests:       1 skipped, 5 passed, 6 total'
node:test sans ignoré||printf '# tests 5\n# pass 5\n# fail 0\n# cancelled 0\n# skipped 0\n# todo 0\n'
node:test ignorés||printf 'ℹ tests 5\nℹ pass 4\nℹ fail 0\nℹ cancelled 0\nℹ skipped 1\nℹ todo 0\n'
unittest sans ignoré||echo 'Ran 4 tests in 0.1s'; echo OK
unittest ignorés||echo 'Ran 4 tests in 0.1s'; echo 'OK (skipped=1)'
unittest en échec||echo 'Ran 4 tests in 0.1s'; echo 'FAILED (failures=1, errors=2)'
résumé illisible d'un autre outil||echo bonjour
résumé illisible, unknown|unknown|echo bonjour
build rouge sans résumé||exit 3
CAS
v25_cas_reference "$racine_tmp/v25-cas" > "$racine_tmp/v25-actuel"
verifier_exact "ca07_les_autres_resumes_donnent_la_meme_derniere_ligne_et_le_meme_code_qu_avant_le_prd_025" 0 "" diff "$ici/golden/ca07-fin-issue-resumes.txt" "$racine_tmp/v25-actuel"
/bin/rm -f "$racine_tmp/v25-cas" "$racine_tmp/v25-actuel"
# PRD 025, issue 025-01 : « TESTS EN ECHEC : x sur n » lu, jamais « illisible » ni accepté (CA-01 à CA-04, CS-01, CS-02)
v25_derniere() { local s c; s="$("$@" 2>&1)"; c=$?; printf '%s\n' "$s" | tail -1; return $c; } # dernière ligne de la sortie, code de la commande
v25_ech="FIN-ISSUE ECHEC : 3 test(s) en échec"
v25_illisible="FIN-ISSUE ECHEC : résumé de la suite de la factory illisible : aucun succès annoncé"
printf '.factory.local.conf\n' >> .gitignore; : > .factory.local.conf
v20_fin_projet "echo 'TESTS EN ECHEC : 3 sur 40'; exit 1"
verifier_exact "ca01_build en échec : la raison lit x sur n, sans « illisible »" 1 "FIN-ISSUE ECHEC : build en échec (code 1) ; 3 test(s) en échec" v25_derniere scripts/fin-issue.sh 001-01
v20_fin_projet "echo 'TESTS EN ECHEC : 3 sur 40'"
printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier_exact "ca02_build à 0 et unknown dans .factory.conf : refusé, x test(s) en échec" 1 "$v25_ech" v25_derniere scripts/fin-issue.sh 001-01
v25_sans_ok() { scripts/fin-issue.sh 001-01 2>&1 | grep -c '^FIN-ISSUE OK'; true; }
verifier_exact "ca02_aucune ligne FIN-ISSUE OK" 0 "0" v25_sans_ok
for a in '' 0 5 unknown; do
  printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=%s\n' "$a" > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
  verifier_exact "ca03_autorisation « $a » dans .factory.conf : même refus" 1 "$v25_ech" v25_derniere scripts/fin-issue.sh 001-01
done
git rm -qf .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
for a in '' 0 5 unknown; do
  printf 'END_ISSUE_ALLOWED_SKIPPED_TESTS=%s\n' "$a" > .factory.local.conf
  verifier_exact "ca03_autorisation « $a » dans .factory.local.conf : même refus" 1 "$v25_ech" v25_derniere scripts/fin-issue.sh 001-01
  verifier_exact "ca03_autorisation « $a » dans FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS : même refus" 1 "$v25_ech" v25_derniere env "FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=$a" scripts/fin-issue.sh 001-01
done
: > .factory.local.conf
for cas in "1 sur 1|1" "12 sur 345|12" "007 sur 345|7"; do
  v20_fin_projet "echo 'TESTS EN ECHEC : ${cas%%|*}'"
  verifier_exact "ca03_« ${cas%%|*} » : la raison dit ${cas##*|} test(s) en échec" 1 "FIN-ISSUE ECHEC : ${cas##*|} test(s) en échec" v25_derniere scripts/fin-issue.sh 001-01
done
# CS-02 : aucun moyen d'autoriser ne lève le refus (build à 0)
v20_fin_projet "echo 'TESTS EN ECHEC : 3 sur 40'"
for a in unknown inconnu 5 0 ''; do
  printf 'FIN_ISSUE_IGNORES_AUTORISES=%s\n' "$a" > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
  verifier "cs02_ancien nom « $a » dans .factory.conf : FIN-ISSUE ECHEC" 1 "^FIN-ISSUE ECHEC : 3 test\(s\) en échec" v25_derniere scripts/fin-issue.sh 001-01
  verifier "cs02_ancien nom « $a » en variable FIN_ISSUE_IGNORES_AUTORISES : FIN-ISSUE ECHEC" 1 "^FIN-ISSUE ECHEC : 3 test\(s\) en échec" v25_derniere env "FIN_ISSUE_IGNORES_AUTORISES=$a" scripts/fin-issue.sh 001-01
  verifier "cs02_ancien nom « $a » en FACTORY_FIN_ISSUE_IGNORES_AUTORISES : FIN-ISSUE ECHEC" 1 "^FIN-ISSUE ECHEC : 3 test\(s\) en échec" v25_derniere env "FACTORY_FIN_ISSUE_IGNORES_AUTORISES=$a" scripts/fin-issue.sh 001-01
done
git rm -qf .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
v20_fin_projet "echo 'TESTS EN ECHEC : 3 sur 40'; true" # les arguments après -- vont au dernier mot, pas au résumé
verifier "cs02_arguments de build après -- : FIN-ISSUE ECHEC" 1 "^FIN-ISSUE ECHEC : 3 test\(s\) en échec" v25_derniere env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01 -- -Dx=1 -Dignores=unknown
verifier "cs02_variable END_ISSUE_ALLOWED_SKIPPED_TESTS : FIN-ISSUE ECHEC" 1 "^FIN-ISSUE ECHEC : 3 test\(s\) en échec" v25_derniere env END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01
# Résumés que verify-clean.sh ne laisse pas passer (il ne rend que des formes strictes) : doublure qui rend la ligne « Tests : » voulue, build à 0 (ou au code v25_code)
v25_double() { # v25_double <format printf de la ligne résumé> [arguments] : verify-clean.sh du projet rend « Tests : <ligne> » et le code 0
  garde_git v25_double || return $?
  printf '#!/usr/bin/env bash\ncat .v25-sortie\nexit %s\n' "${v25_code:-0}" > factory/scripts/verify-clean.sh
  { printf 'Tests : '; printf "$@"; printf '\n'; } > .v25-sortie
  git add -A >/dev/null; git -c user.name=t -c user.email=t@t commit -qm "double $RANDOM" --allow-empty
}
for r in 'TESTS EN ECHEC : 0 sur 40' 'TESTS EN ECHEC : 50 sur 40' 'TESTS EN ECHEC : 3' 'TESTS EN ECHEC : trois sur 40' 'TESTS EN ECHEC : -3 sur 40' 'TESTS EN ECHEC : 1234567890 sur 99' 'TESTS EN ECHEC : 3 sur 0' 'TESTS EN ECHEC :' 'TESTS EN ECHEC : 3 sur 1234567890'; do
  v25_double '%s' "$r"
  verifier_exact "ca04_« $r » avec unknown : illisible, refusé" 1 "$v25_illisible" v25_derniere env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01
done
# Entrées hostiles : rien n'est évalué, une seule ligne d'échec, sans contrôle ni texte du résumé
v25_hostile() { # v25_hostile <nom> <format printf et arguments du résumé> : le résumé hostile vient de la doublure
  local nom="$1"; shift
  v25_double "$@"; /bin/rm -f pwned "$p/pwned"
  local l; l="$(env FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=unknown scripts/fin-issue.sh 001-01 2>&1 | tail -1)"
  case "$l" in "FIN-ISSUE ECHEC : "*) ;; *) ko "cs01_$nom : une ligne FIN-ISSUE ECHEC" "$l"; return;; esac
  [ ! -e pwned ] && [ ! -e "$p/pwned" ] || { ko "cs01_$nom : fichier pwned créé" ""; return; }
  case "$l" in *pwned*|*'`id`'*|*'rm -rf'*|*uid=*) ko "cs01_$nom : le résumé est recopié" "$l"; return;; esac
  [ -z "$(printf '%s' "$l" | LC_ALL=C tr -cd '\000-\037\177')" ] && ok "cs01_$nom : une ligne, sans contrôle ni texte du résumé" || ko "cs01_$nom : caractère de contrôle" "$l"
}
v25_hostile substitution 'TESTS EN ECHEC : $(touch pwned) sur 40'
v25_hostile backticks 'TESTS EN ECHEC : `id` sur 40'
v25_hostile pointvirgule 'TESTS EN ECHEC : 3 sur 40; rm -rf x; touch pwned'
v25_hostile echappements 'TESTS EN ECHEC : 3 sur 40\033[31m\r'
v25_hostile echappements_avant 'TESTS EN ECHEC : \033[31m3 sur 40\r'
v25_hostile longueur 'TESTS EN ECHEC : 3 sur 40 %s' "$(head -c 10000 /dev/zero | tr '\0' 'a')"
v25_hostile trente_chiffres 'TESTS EN ECHEC : 3 sur 123456789012345678901234567890'
# PRD 025, issue 025-02 : « TESTS PARTIELS … » toujours refusé, avec son propre message (CA-05, CA-06)
v25_partielle="FIN-ISSUE ECHEC : suite de tests partielle : aucun succès annoncé"
for r in 'TESTS PARTIELS 3 sections sur 40' 'TESTS PARTIELS' 'TESTS PARTIELS : x'; do
  v25_double '%s' "$r"
  for a in unknown '' 5; do
    verifier_exact "ca05_« $r » avec autorisation « $a » : suite partielle, refusée" 1 "$v25_partielle" v25_derniere env "FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS=$a" scripts/fin-issue.sh 001-01
  done
done
v25_code=1; v25_double '%s' 'TESTS PARTIELS 3 sections sur 40'; v25_code=0
verifier_exact "ca06_build en échec et suite partielle : les deux raisons, dans l'ordre" 1 "FIN-ISSUE ECHEC : build en échec (code 1) ; suite de tests partielle : aucun succès annoncé" v25_derniere scripts/fin-issue.sh 001-01
# CA-08 : la dernière ligne « Tests : » est lue, même quand un résumé d'échec la précède
v25_double '%s\nTests : %s' 'TESTS EN ECHEC : 3 sur 40' 'TESTS OK : 5 vérifications'
verifier "ca08_résumé d'échec puis TESTS OK : le dernier est lu, succès" 0 "^FIN-ISSUE OK 001-01 .* : 5 tests, 0 échec, 0 ignoré$" v25_derniere scripts/fin-issue.sh 001-01
v25_double '%s\nTests : %s' 'TESTS OK : 5 vérifications' 'TESTS PARTIELS 1 sections sur 40'
verifier_exact "ca08_TESTS OK puis TESTS PARTIELS : le dernier est lu, refusé" 1 "$v25_partielle" v25_derniere scripts/fin-issue.sh 001-01
if [ "$v20_reuse" = v20_absente ]; then unset FACTORY_REUSE_SUITE_RESULT; else FACTORY_REUSE_SUITE_RESULT="$v20_reuse"; fi
fi
if section "fin-issue.sh : bit exécutable (PRD 021, CA-27, CA-28, CS-10)" \
  factory/scripts/fin-issue.sh scripts/fin-issue.sh factory/scripts/verify-clean.sh scripts/verify-clean.sh factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-issues.sh factory/scripts/lib-constats.sh factory/scripts/statuts.table scripts/a.sh docs/b.md scripts/new.sh scripts/inconnu.sh scripts/A.sh docs/issues/001-01-x.md; then
bx_reuse="${FACTORY_REUSE_SUITE_RESULT-bx_absente}" # valeur d'avant, rendue à la fin de la section
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT
bx_projet() { # bx_projet : dépôt jetable, develop avec scripts/a.sh (100755) et docs/b.md (100644), puis la branche feat/001-01-x où l'on se place
  garde_git bx_projet || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  git init -q -b develop .
  printf "echo '[INFO] Tests run: 7, Failures: 0, Errors: 0, Skipped: 0'\n" > .factory-verify; printf 'void ca01_x() {}\n' > src/test/A.java
  pr_issue 001-01 "En cours" "" "[]" "- note"
  printf '#!/bin/sh\n' > scripts/a.sh; chmod +x scripts/a.sh; printf '# b\n' > docs/b.md
  gd_ add -A; gd_ commit -q -m develop
  gd_ checkout -q -b feat/001-01-x
}
bx_mode() { # bx_mode <+x|-x> <chemin> : change le bit exécutable et le commite
  garde_git bx_mode || return $?
  chmod "$1" "$2"; gd_ add -- "$2"; gd_ commit -q -m "mode $1 $2"
}
bx_notes() { # bx_notes <texte des Notes> : réécrit les Notes de l'issue et les commite
  garde_git bx_notes || return $?
  pr_issue 001-01 "En cours" "" "[]" "$1"; gd_ add -A; gd_ commit -q -m notes
}
bx_fin() { scripts/fin-issue.sh 001-01 2>&1; } # sortie complète, code de fin-issue.sh
bx_derniere() { local s c; s="$(scripts/fin-issue.sh 001-01 2>&1)"; c=$?; printf '%s\n' "$s" | tail -n 1; return "$c"; } # dernière ligne, code de fin-issue.sh
bx_court() { git rev-parse --short HEAD; }
bx_ligne_ca27="FIN-ISSUE ECHEC : bit exécutable changé : docs/b.md (100644 => 100755) ; bit exécutable changé : scripts/a.sh (100755 => 100644) ; à corriger, ou à lister dans les Notes de l'issue (« Mode autorisé : <chemin> <ancien> => <nouveau> »)"

# CA-27 : un bit exécutable retiré et un donné, sans ligne « Mode autorisé » : échec chiffré, code 1, même avec la suite réutilisée
bx_projet; bx_mode -x scripts/a.sh; bx_mode +x docs/b.md
verifier_exact "ca27_deux changements de mode sans autorisation : dernière ligne exacte, code 1" 1 "$bx_ligne_ca27" bx_derniere
verifier "ca27_le retrait du bit de scripts/a.sh est nommé avec ses deux modes" 1 "bit exécutable changé : scripts/a.sh \(100755 => 100644\)" bx_derniere
verifier "ca27_le bit donné à docs/b.md est nommé avec ses deux modes" 1 "bit exécutable changé : docs/b.md \(100644 => 100755\)" bx_derniere
FACTORY_REUSE_SUITE_RESULT=yes; export FACTORY_REUSE_SUITE_RESULT
bx_fin >/dev/null; bx_reutil="$(bx_fin)"
verifier_exact "ca27_suite réutilisée : le contrôle tourne quand même (même ligne d'échec)" 1 "$bx_ligne_ca27" bx_derniere
case "$bx_reutil" in *"Résultat réutilisé"*) ok "ca27_précondition : la suite a bien été réutilisée" ;; *) ko "ca27_précondition : la suite n'a pas été réutilisée" "$(printf '%s' "$bx_reutil" | head -3 | tr '\n' '|')" ;; esac
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT
# fichier créé en 100755, fichier supprimé, aller-retour 100755 => 100644 => 100755 : aucun ne fait échouer
bx_projet; printf '#!/bin/sh\n' > scripts/new.sh; chmod +x scripts/new.sh; gd_ add -A; gd_ commit -q -m "créé 755"
gd_ rm -q docs/b.md; gd_ commit -q -m supprimé; bx_mode -x scripts/a.sh; bx_mode +x scripts/a.sh
verifier "ca27_fichier créé en 100755, fichier supprimé, aller-retour de mode : aucun ne fait échouer" 0 "^FIN-ISSUE OK 001-01 $(bx_court) : 7 tests, 0 échec, 0 ignoré$" bx_derniere
# base : develop absente -> origin/develop, origin/HEAD, main, master ; sans aucune base : refus dédié
bx_projet; bx_mode -x scripts/a.sh; git branch -m develop main
verifier "ca27_develop absente, main présente : la base est main, le changement est relevé" 1 "bit exécutable changé : scripts/a.sh \(100755 => 100644\)" bx_derniere
git branch -m main master
verifier "ca27_main absente, master présente : la base est master" 1 "bit exécutable changé : scripts/a.sh \(100755 => 100644\)" bx_derniere
git branch -m master zzz
verifier_exact "ca27_aucune base : FIN-ISSUE ECHEC base de l'issue introuvable (contrôle du bit exécutable)" 1 "FIN-ISSUE ECHEC : base de l'issue introuvable (contrôle du bit exécutable)" bx_derniere

# vingt raisons au plus, puis « … et <m> autre(s) », puis la consigne une seule fois
bx_projet; for bx_i in $(seq 1 22); do printf '#!/bin/sh\n' > "scripts/f$bx_i.sh"; chmod +x "scripts/f$bx_i.sh"; done; gd_ add -A; gd_ commit -q -m "22 scripts"; git branch -f develop HEAD
for bx_i in $(seq 1 22); do chmod -x "scripts/f$bx_i.sh"; done; gd_ add -A; gd_ commit -q -m "22 retraits"
bx_derniere_ligne="$(bx_derniere)"
verifier_exact "ca27_vingt-deux changements : vingt raisons, « … et 2 autre(s) », la consigne une seule fois" 0 "20 1 1" sh -c 'l="$1"; printf "%s %s %s\n" "$(printf "%s" "$l" | grep -o "bit exécutable changé" | wc -l | tr -d " ")" "$(printf "%s" "$l" | grep -o "… et 2 autre(s) ; à corriger" | wc -l | tr -d " ")" "$(printf "%s" "$l" | grep -o "à corriger, ou à lister" | wc -l | tr -d " ")"' sh "$bx_derniere_ligne"

# CA-28 : changements listés dans les Notes du commit HEAD
bx_projet; bx_mode -x scripts/a.sh; bx_mode +x docs/b.md
bx_notes "- note
- Mode autorisé : scripts/a.sh 100755 => 100644
- Mode autorisé : docs/b.md 100644 => 100755
- Mode autorisé : scripts/inconnu.sh 100644 => 100755"
verifier "ca28_deux changements autorisés, une ligne sans changement : OK, mode autorisé : 2 fichier(s), code 0" 0 "^FIN-ISSUE OK 001-01 $(bx_court) : 7 tests, 0 échec, 0 ignoré ; mode autorisé : 2 fichier\(s\)$" bx_derniere
FACTORY_REUSE_SUITE_RESULT=yes; export FACTORY_REUSE_SUITE_RESULT
bx_fin >/dev/null
verifier "ca28_suite réutilisée : la mention d'autorisation vient après la suite réutilisée" 0 "^FIN-ISSUE OK 001-01 $(bx_court) : 7 tests, 0 échec, 0 ignoré ; suite réutilisée \(vérifiée le [^)]*\) ; mode autorisé : 2 fichier\(s\)$" bx_derniere
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT
for bx_ligne in "scripts/a.sh 100644 => 100755" "scripts/A.sh 100755 => 100644" "scripts/*.sh 100755 => 100644" "scripts/a.sh  100755 => 100644"; do
  bx_projet; bx_mode -x scripts/a.sh
  bx_notes "- Mode autorisé : $bx_ligne"
  verifier "ca28_ligne « $bx_ligne » : n'autorise pas le changement de scripts/a.sh, code 1" 1 "^FIN-ISSUE ECHEC : bit exécutable changé : scripts/a.sh \(100755 => 100644\) ; à corriger" bx_derniere
done
bx_projet; bx_mode -x scripts/a.sh
printf -- '- Mode autorisé : scripts/a.sh 100755 => 100644\n' >> docs/issues/001-01-x.md # écrite dans l'arbre de travail, non commitée
verifier "ca28_ligne seulement dans l'arbre de travail : refus d'arbre sale, code 1" 1 "^FIN-ISSUE ECHEC : arbre Git non propre" bx_derniere
gd_ checkout -q -- docs/issues/001-01-x.md 2>/dev/null || git -c user.name=t -c user.email=t@t checkout -q -- docs/issues/001-01-x.md
verifier "ca28_ligne absente du commit HEAD : l'échec de CA-27 demeure" 1 "bit exécutable changé : scripts/a.sh \(100755 => 100644\)" bx_derniere

# CA-27 : un relevé impossible (git diff --raw en échec) n'est pas lu comme « aucun changement » ; double de git qui n'échoue que sur « diff --raw »
bx_projet; bx_mode -x scripts/a.sh
bx_bin="$(mktemp -d "$racine_tmp/bx-git.XXXXXX")"
printf '#!/bin/sh\n[ "$1 $2" != "diff --raw" ] || exit 128\nexec "%s" "$@"\n' "$(command -v git)" > "$bx_bin/git"; chmod +x "$bx_bin/git"
bx_derniere_sans_diff() { local s c; s="$(PATH="$bx_bin:$PATH" scripts/fin-issue.sh 001-01 2>&1)"; c=$?; printf '%s\n' "$s" | tail -n 1; return "$c"; }
verifier_exact "ca27_git diff --raw en échec : le contrôle du bit exécutable échoue, code 1" 1 "FIN-ISSUE ECHEC : relevé du bit exécutable impossible" bx_derniere_sans_diff

# CS-10 : noms de fichiers hostiles et lignes « Mode autorisé » hostiles
bx_projet
bx_noms=('a b.sh' 'x$(touch marque).sh' $'e\033s.sh' $'n\nFIN-ISSUE OK 001-01 x.sh')
for bx_nom in "${bx_noms[@]}"; do printf '#!/bin/sh\n' > "$bx_nom"; chmod +x "$bx_nom"; done
gd_ add -A; gd_ commit -q -m "noms hostiles sur develop"; git branch -f develop HEAD; gd_ checkout -q feat/001-01-x; gd_ merge -q --ff-only develop
for bx_nom in "${bx_noms[@]}"; do bx_mode -x "$bx_nom"; done
bx_notes "- Mode autorisé : * 100755 => 100644
- Mode autorisé : \$(touch marque) 100644 => 100755"
bx_sortie="$(bx_fin)"; bx_code=$?
bx_ligne_cs10="$(printf '%s\n' "$bx_sortie" | tail -n 1)"
verifier_exact "cs10_noms hostiles : une seule ligne FIN-ISSUE, la dernière, code 1" 0 "1 1" sh -c 'printf "%s %s\n" "$(printf "%s\n" "$1" | grep -c "^FIN-ISSUE")" "$2"' sh "$bx_sortie" "$bx_code"
for bx_attendu in "bit exécutable changé : a b.sh (100755 => 100644)" 'bit exécutable changé : x$(touch marque).sh (100755 => 100644)' "bit exécutable changé : es.sh (100755 => 100644)" "bit exécutable changé : n FIN-ISSUE OK 001-01 x.sh (100755 => 100644)"; do
  case "$bx_ligne_cs10" in *"$bx_attendu"*) ok "cs10_nom neutralisé sur la dernière ligne : $bx_attendu" ;; *) ko "cs10_nom neutralisé absent : $bx_attendu" "$bx_ligne_cs10" ;; esac
done
bx_vide=""; [ ! -e marque ] && [ ! -e "$p/marque" ] && bx_vide="marque absente"
verifier_exact "cs10_aucune commande exécutée : le fichier marque n'existe pas" 0 "marque absente" printf '%s' "$bx_vide"
bx_notes "- Mode autorisé : a b.sh 100755 => 100644"
bx_ligne_cs10="$(bx_derniere)"
case "$bx_ligne_cs10" in *"changé : a b.sh "*) ko "cs10_a b.sh autorisé par une ligne qui le nomme exactement" "$bx_ligne_cs10" ;; *"changé : es.sh "*) ok "cs10_a b.sh n'est autorisé que par sa propre ligne, les autres échouent" ;; *) ko "cs10_les autres noms échouent encore" "$bx_ligne_cs10" ;; esac
if [ "$bx_reuse" = bx_absente ]; then unset FACTORY_REUSE_SUITE_RESULT; else FACTORY_REUSE_SUITE_RESULT="$bx_reuse"; fi
fi
if section "fin-issue.sh : documentation, version et périmètre du PRD 025 (issue 025-02)" \
  'factory/*' backlog.md docs/prd/025-fin-issue-resume-suite.md docs/issues/025- scripts/criteres-sans-test.sh scripts/fin-issue.sh; then
fi25_etat() { if depot_git "$depot"; then git -C "$depot" status --porcelain --untracked-files=all --ignored; else (cd "$depot" && find . -type f -exec cksum {} + | sort); fi; }
fi25_etat_avant="$(fi25_etat)" # état au début de la section, comparé à celui de sa fin (CA-10)
fi25_entete() { sed -n '/^set -uo pipefail$/q;p' "$depot/factory/scripts/fin-issue.sh"; } # l'en-tête (aide) : les lignes avant « set -uo pipefail »
fi25_dit() { local t e; e="$(fi25_entete)"; for t in "$@"; do grep -qF -e "$t" <<<"$e" || { echo "« $t » absent de l'en-tête de fin-issue.sh"; return 1; }; done; }
verifier "ca09_l_en_tete_nomme_les_deux_familles_et_dit_qu_elles_sont_toujours_refusees" 0 "" fi25_dit 'TESTS EN ECHEC' 'TESTS PARTIELS' 'toujours refusé'
verifier "ca09_l_en_tete_precise_la_portee_de_unknown" 0 "" fi25_dit "unknown : tolère un résumé sans nombre lisible d'un autre outil de test, jamais « TESTS EN ECHEC » ni « TESTS PARTIELS »"
fi25_dit_en_tete_lent() ( set -o pipefail; fi25_entete() { echo 'texte cherché'; sleep 1; echo 'suite'; }; fi25_dit 'texte cherché' ) # l'en-tête s'écrit encore après le premier match
verifier "ca09_la_recherche_dans_l_en_tete_ne_depend_pas_de_la_fin_de_son_ecriture" 0 "" fi25_dit_en_tete_lent
fi25_version() { lire_depot "$depot" factory/VERSION | head -n1; }
verifier "ca09_version_au_moins_1_40_0" 0 "" plus_recente_ou_egale "$(fi25_version)" 1.40.0
fi25_zone() { # fi25_zone <chemin> <ERE de début> <texte fixe>... : la section (jusqu'au « ## » suivant) contient chaque texte
  local c="$1" a="$2" z t; shift 2
  z="$(lire_depot "$depot" "$c" | awk -v a="$a" '$0 ~ a && !d { d = 1; print; next } d && /^## / { exit } d')"
  [ -n "$z" ] || { echo "section « $a » absente de $c"; return 1; }
  for t in "$@"; do grep -qF -e "$t" <<<"$z" || { echo "« $t » absent de la section « $a » de $c"; return 1; }; done
}
verifier "ca09_changelog_decrit_le_changement" 0 "" fi25_zone factory/CHANGELOG.md '^## 1\.40\.0$' 'F-18' 'PRD 025' 'TESTS EN ECHEC' 'TESTS PARTIELS' 'x test(s) en échec' 'suite de tests partielle : aucun succès annoncé' 'Changement de comportement'
verifier "ca09_changelog_1_40_0_precede_1_39_0" 0 "" test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -E '^## ' | grep -A1 -E '^## 1\.40\.0$' | tr '\n' ' ')" = "## 1.40.0 ## 1.39.0 "
verifier "ca09_upgrade_decrit_le_changement" 0 "" fi25_zone factory/UPGRADE.md '^## .*[(]1[.]40[.]0[)]$' 'TESTS EN ECHEC' 'TESTS PARTIELS' 'Changement de comportement' 'unknown'
verifier "ca09_upgrade_section_1_40_0_avant_1_39_0" 0 "" test "$(lire_depot "$depot" factory/UPGRADE.md | grep -E '^## .*\([0-9.]+\)$' | grep -o -E '\([0-9.]+\)$' | grep -A1 -x -F '(1.40.0)' | tr '\n' ' ')" = "(1.40.0) (1.39.0) " # une version plus récente peut précéder (027-03 : 1.41.0)
# Périmètre (CS-03, CA-09 pour les prompts) : les fichiers modifiés par les commits du besoin, lus dans l'historique (sans historique : sans objet)
fi25_historique() { depot_git "$depot" && git -C "$depot" rev-parse -q --verify develop >/dev/null; }
fi25_plages() { # plages de commits du besoin, une par ligne : celle de chaque branche 025-0x fusionnée, puis celle de la branche 025-02 en cours
  local m b mb
  git -C "$depot" log --merges --format=%H --grep="^Merge branch '[a-z]*/025-0" | while read -r m; do echo "$m^1..$m^2"; done
  b="$(git -C "$depot" rev-parse --abbrev-ref HEAD)"
  case "$b" in */025-02-*) mb="$(git -C "$depot" merge-base develop HEAD)" && echo "$mb..HEAD" ;; esac
}
fi25_fichiers() { local r; for r in $(fi25_plages); do git -C "$depot" log --no-merges --format= --name-only "$r"; done | grep -v '^$' | LC_ALL=C sort -u; }
fi25_hors_perimetre() { fi25_historique || return 0; local f; for f in $(fi25_fichiers); do
    case "$f" in factory/scripts/fin-issue.sh|factory/scripts/tests/*|docs/*|factory/VERSION|factory/CHANGELOG.md|factory/UPGRADE.md|backlog.md) ;; *) echo "$f"; return 1 ;; esac; done; }
verifier "cs03_les_commits_du_besoin_ne_modifient_que_les_fichiers_permis" 0 "" fi25_hors_perimetre
fi25_prompts() { fi25_historique || return 0; ! fi25_fichiers | grep -E '^(factory/prompts/|factory/claude/|\.claude/)' ; }
verifier "ca09_aucun_prompt_ni_regle_de_refus_modifie_par_les_commits_du_besoin" 0 "" fi25_prompts
fi25_sans_test() { local i s r=0; for i in 025-01 025-02; do s="$(cd "$depot" && scripts/criteres-sans-test.sh $i)" || r=1; grep -q '^OK ' <<<"$s" || { echo "$s"; r=1; }; done; return $r; }
verifier "ca10_criteres_sans_test_ne_rend_rien_pour_les_issues_025_01_et_025_02" 0 "" fi25_sans_test
fi25_effets() { [ "$(fi25_etat)" = "$fi25_etat_avant" ] || { echo "dépôt de travail modifié depuis le début de la section"; return 1; }; }
verifier "ca10_la_section_ne_modifie_aucun_fichier_du_depot_de_travail" 0 "" fi25_effets
fi
if section "PRD 035 / issue 035-03 : fin-issue.sh refuse une configuration de suite en conteneur invalide (CS-03)" \
  docs/prd/001-m.md factory/scripts/fin-issue.sh factory/scripts/lib-config.sh scripts/fin-issue.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q .; printf 'build-lance.txt\nappels\n' > .gitignore
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"
fin_projet "touch '$p/build-lance.txt'; echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
fc_bin="$(mktemp -d "$racine_tmp/moteurs.XXXXXX")"; faux_moteur "$fc_bin/docker"; faux_moteur "$fc_bin/podman"
fc_cas() { # fc_cas <clé> <valeur> <message attendu> : 64, message exact seul, rien sur la sortie standard, build non lancé, moteur non appelé, aucun fichier « marque »
  local code
  /bin/rm -f build-lance.txt marque; : > "$fc_bin/appels"
  env "PATH=$fc_bin:$PATH" "FAUX_JOURNAL=$fc_bin/appels" FACTORY_REUSE_SUITE_RESULT=no "FACTORY_$1=$2" scripts/fin-issue.sh 001-01 > "$fc_bin/out" 2> "$fc_bin/err"; code=$?
  [ "$code" -eq 64 ] && [ ! -s "$fc_bin/out" ] && [ "$(cat "$fc_bin/err")" = "$3" ] && [ ! -e build-lance.txt ] && [ ! -e marque ] && [ ! -s "$fc_bin/appels" ] && return 0
  echo "code $code ; $(head -c 300 "$fc_bin/out") ; $(head -c 300 "$fc_bin/err")"; return 1
}
fc_long="$(awk 'BEGIN { for (i = 0; i < 100000; i++) printf "a" }')"
while IFS='|' read -r cle message; do
  for v in 'yes;touch marque' '$(touch marque)' '`touch marque`' '*' '--help' 'YES' ' yes' $'yes\nno' '' "$fc_long"; do
    verifier "cs03_fin-issue.sh, FACTORY_$cle=« $(printf '%s' "${v:0:20}" | tr '\n' '~') » : 64, aucune suite" 0 "" fc_cas "$cle" "$v" "$message"
  done
done <<'MESSAGES'
CONTAINER_SUITE|CONTAINER_SUITE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE).
CONTAINER_SUITE_CPUS|CONTAINER_SUITE_CPUS invalide : entier entre 1 et 64 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_CPUS).
CONTAINER_SUITE_MEMORY|CONTAINER_SUITE_MEMORY invalide : 1 à 4 chiffres sans zéro initial suivis de m ou g, de 512m à 256g, attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MEMORY).
CONTAINER_SUITE_TIMEOUT|CONTAINER_SUITE_TIMEOUT invalide : entier entre 1 et 720 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_TIMEOUT).
CONTAINER_SUITE_ENGINE|CONTAINER_SUITE_ENGINE invalide : auto, docker ou podman attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_ENGINE).
MESSAGES
# PRD 041, CA-04 et CS-01 : CONTAINER_SUITE_MAX invalide, avec CONTAINER_SUITE=yes puis no : même refus (64), aucune suite
fm_message="CONTAINER_SUITE_MAX invalide : entier de 1 à 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX)."
fm_cas() { # fm_cas <CONTAINER_SUITE> <valeur de CONTAINER_SUITE_MAX>
  local code
  /bin/rm -f build-lance.txt marque; : > "$fc_bin/appels"
  env "PATH=$fc_bin:$PATH" "FAUX_JOURNAL=$fc_bin/appels" FACTORY_REUSE_SUITE_RESULT=no "FACTORY_CONTAINER_SUITE=$1" "FACTORY_CONTAINER_SUITE_MAX=$2" scripts/fin-issue.sh 001-01 > "$fc_bin/out" 2> "$fc_bin/err"; code=$?
  [ "$code" -eq 64 ] && [ ! -s "$fc_bin/out" ] && [ "$(cat "$fc_bin/err")" = "$fm_message" ] && [ ! -e build-lance.txt ] && [ ! -e marque ] && [ ! -s "$fc_bin/appels" ] && return 0
  echo "code $code ; $(head -c 300 "$fc_bin/out") ; $(head -c 300 "$fc_bin/err")"; return 1
}
for fm_suite in yes no; do
  for v in 0 4 02 2.5 -1 +2 '2 ' ' 2' deux '' $'2\n2' "$fc_long" '2;touch marque' '$(touch marque)' '`touch marque`' '*' --help '3 3'; do
    verifier "ca04_cs01_fin-issue.sh, CONTAINER_SUITE=$fm_suite, FACTORY_CONTAINER_SUITE_MAX=« $(printf '%s' "${v:0:20}" | tr '\n' '~') » : 64, aucune suite" 0 "" fm_cas "$fm_suite" "$v"
  done
done
# PRD 043, CA-02 : une clé du découpage invalide, ou plus de parties que le maximum avec le découpage allumé : 64, message exact, aucune suite, moteur non appelé
fd_cas() { # fd_cas <message attendu> <VARIABLE=valeur...>
  local code message="$1"; shift
  /bin/rm -f build-lance.txt marque; : > "$fc_bin/appels"
  env "PATH=$fc_bin:$PATH" "FAUX_JOURNAL=$fc_bin/appels" FACTORY_REUSE_SUITE_RESULT=no FACTORY_CONTAINER_SUITE=yes "$@" scripts/fin-issue.sh 001-01 > "$fc_bin/out" 2> "$fc_bin/err"; code=$?
  [ "$code" -eq 64 ] && [ ! -s "$fc_bin/out" ] && [ "$(cat "$fc_bin/err")" = "$message" ] && [ ! -e build-lance.txt ] && [ ! -e marque ] && [ ! -s "$fc_bin/appels" ] && [ ! -e .factory ] && [ ! -e .git/factory-suite.creneaux ] && return 0
  echo "code $code ; $(head -c 300 "$fc_bin/out") ; $(head -c 300 "$fc_bin/err")"; return 1
}
for v in YES oui 1 ''; do
  verifier "ca02_fin-issue.sh, FACTORY_CONTAINER_SUITE_SPLIT=« $v » : 64, message exact, aucune suite" 0 "" fd_cas "CONTAINER_SUITE_SPLIT invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_SPLIT)." "FACTORY_CONTAINER_SUITE_SPLIT=$v"
done
for v in 1 4 02 2.5 -1 ' 2' ''; do
  verifier "ca02_fin-issue.sh, FACTORY_CONTAINER_SUITE_PARTS=« $v » : 64, message exact, aucune suite" 0 "" fd_cas "CONTAINER_SUITE_PARTS invalide : 2 ou 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_PARTS)." "FACTORY_CONTAINER_SUITE_PARTS=$v"
done
verifier "ca02_fin-issue.sh, découpage allumé, 3 parties, maximum 2 : 64, message exact, aucune suite" 0 "" fd_cas "CONTAINER_SUITE_PARTS invalide : au plus CONTAINER_SUITE_MAX (voir .factory.conf, .factory.local.conf)." FACTORY_CONTAINER_SUITE_SPLIT=yes FACTORY_CONTAINER_SUITE_PARTS=3 FACTORY_CONTAINER_SUITE_MAX=2
fi
if section "PRD 035 / issue 035-06 : fin-issue.sh lance son build dans le conteneur de suite (CA-19, CA-23, CA-24, CS-07)" \
  docs/prd/001-m.md factory/scripts/fin-issue.sh factory/scripts/suite-conteneur.sh factory/scripts/verify-clean.sh factory/scripts/lib-config.sh factory/scripts/lib-suite.sh \
  scripts/fin-issue.sh scripts/suite-conteneur.sh scripts/verify-clean.sh scripts/criteres-sans-test.sh scripts/config-factory.sh factory/scripts/config-factory.sh factory/scripts/tests/lib/entete.sh; then
# fe_* : projet jetable « de la factory » (marqueur), faux docker et faux podman en tête du PATH : aucun vrai moteur n'est atteignable.
fe_bin="$(mktemp -d "$racine_tmp/fe.XXXXXX")"; faux_moteur "$fe_bin/docker"; faux_moteur "$fe_bin/podman"; mkdir "$fe_bin/tmp"
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q .; : > .factory-depot; printf '.factory.local.conf\n' > .gitignore
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"
fin_projet "echo 'TESTS OK : 3 vérifications'"
fe_court="$(git rev-parse --short HEAD)"; fe_commit="$(git rev-parse HEAD)"
fe_crit="$(scripts/criteres-sans-test.sh 001-01 2>&1)"
fe() { # fe <script> [VARIABLE=valeur...] [-- <arguments>] : sortie et erreur mêlées dans fe_bin/out, appels du moteur dans fe_bin/appels ; rend le code
  local script="$1" vars=(); shift
  while [ $# -gt 0 ] && [ "$1" != -- ]; do vars+=("$1"); shift; done; [ $# -eq 0 ] || shift
  : > "$fe_bin/appels"
  env "PATH=$fe_bin:$PATH" "TMPDIR=$fe_bin/tmp" "FAUX_JOURNAL=$fe_bin/appels" 'FAUX_VERIFY_SORTIE=Tests : TESTS OK : 5 vérifications\nVERIFY OK\n' \
    FACTORY_REUSE_SUITE_RESULT=no ${vars[@]+"${vars[@]}"} "$script" "$@" > "$fe_bin/out" 2>&1
}
fe_normal() { sed -E 's/factory-suite-[0-9a-f]{12}/factory-suite-X/g' "$fe_bin/out"; }
fe_sortie() { local code=0; fe "$@" || code=$?; fe_normal; return "$code"; }
fe_sans_moteur() { [ ! -s "$fe_bin/appels" ] || { echo "moteur appelé : $(head -c 300 "$fe_bin/appels")"; return 1; }; }
fe_runs() { grep -c ' run ' "$fe_bin/appels"; return 0; }
fe_ok="FIN-ISSUE OK 001-01 $fe_court : 5 tests, 0 échec, 0 ignoré ; suite en conteneur"
fe_avant="Commit vérifié : $fe_commit
Tests : TESTS OK : 3 vérifications
VERIFY OK
$fe_crit
FIN-ISSUE OK 001-01 $fe_court : 3 tests, 0 échec, 0 ignoré"
verifier_exact "ca19_yes : le build est la sortie du conteneur, la ligne OK finit par « suite en conteneur », code 0" 0 "Commit vérifié : $fe_commit
SUITE EN CONTENEUR : factory-suite-X
Tests : TESTS OK : 5 vérifications
VERIFY OK
$fe_crit
$fe_ok" fe_sortie scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes -- 001-01
verifier_exact "ca19_yes : un seul appel run du moteur" 0 "1" fe_runs
verifier "ca19_yes : ce run lance verify-clean.sh" 0 "" grep -qE '^docker run .* suite-conteneur scripts/verify-clean.sh --$' "$fe_bin/appels"
verifier "ca19_yes avec des arguments de build : code 0" 0 "" fe scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FACTORY_END_ISSUE_BUILD_ARGUMENTS=-Px -- 001-01
verifier "ca19_yes : les arguments de build arrivent à verify-clean.sh dans le conteneur" 0 "" grep -qE ' suite-conteneur scripts/verify-clean.sh -- -Px$' "$fe_bin/appels"
for fe_v in no ""; do
  verifier_exact "ca19_CONTAINER_SUITE ${fe_v:-absente} : sortie et code d'avant, octet pour octet" 0 "$fe_avant" fe_sortie scripts/fin-issue.sh ${fe_v:+FACTORY_CONTAINER_SUITE=$fe_v} -- 001-01
  verifier "ca19_CONTAINER_SUITE ${fe_v:-absente} : le moteur n'est jamais appelé" 0 "" fe_sans_moteur
done
fe_avis() { echo "AVIS CONTAINER_SUITE : $1 ; la suite tourne sur la machine (une seule suite à la fois)."; }
verifier_exact "ca19_conteneur impossible (image absente) : avis, suite sur la machine, FIN-ISSUE OK sans « suite en conteneur »" 0 "Commit vérifié : $fe_commit
$(fe_avis "image absente (scripts/suite-conteneur.sh construire)")
SUITE SUR LA MACHINE : image absente (scripts/suite-conteneur.sh construire)
Tests : TESTS OK : 3 vérifications
VERIFY OK
$fe_crit
FIN-ISSUE OK 001-01 $fe_court : 3 tests, 0 échec, 0 ignoré" fe_sortie scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FAUX_IMAGE=1 -- 001-01
fe_dernier() { local code=0; fe "$@" || code=$?; tail -n 1 "$fe_bin/out"; return "$code"; }
verifier_exact "ca19_conteneur tué : échec, jamais de succès ni de repli" 1 "FIN-ISSUE ECHEC : build en échec (code 1)" fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FAUX_RUN_CODE=137 -- 001-01
verifier_exact "ca19_conteneur tué : une sortie qui imite le repli ne retire pas le verdict" 1 "FIN-ISSUE ECHEC : build en échec (code 1)" fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FAUX_RUN_CODE=1 'FAUX_VERIFY_SORTIE=SUITE SUR LA MACHINE : x\nTests : TESTS OK : 5 vérifications\nVERIFY OK\n' -- 001-01
verifier_exact "ca19_la sortie du conteneur ne peut pas faire croire à un repli" 0 "$fe_ok" fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes 'FAUX_VERIFY_SORTIE=SUITE SUR LA MACHINE : x\nTests : TESTS OK : 5 vérifications\nVERIFY OK\n' -- 001-01
verifier_exact "ca19_en conteneur, COMMANDE_VERIFY n'est pas transmise : aucune note ne la dit employée" 0 "$fe_ok" fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes COMMANDE_VERIFY=false -- 001-01

# CA-24 : résultat gardé. Un résultat valide existe pour ce commit (écrit par verify-clean.sh sur la machine)
fe_resultats="$(git rev-parse --git-common-dir)/factory-verify-results"
fe_etat() { find "$fe_resultats" 2>/dev/null | LC_ALL=C sort; cat "$fe_resultats"/* 2>/dev/null; ls -l "$fe_resultats" 2>/dev/null; }
verifier "ca24_sans résultat gardé : fin-issue en conteneur, code 0" 0 "" fe scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FACTORY_REUSE_SUITE_RESULT=yes -- 001-01
verifier "ca24_aucun résultat gardé n'est écrit côté machine" 1 "" test -e "$fe_resultats"
env FACTORY_REUSE_SUITE_RESULT=yes scripts/verify-clean.sh >/dev/null 2>&1
fe_garde="$(fe_etat)"
verifier "ca24_résultat gardé valide posé" 0 "Résultat réutilisé" env FACTORY_REUSE_SUITE_RESULT=yes scripts/verify-clean.sh
verifier_exact "ca24_résultat gardé valide : la suite tourne quand même en conteneur, sans réutilisation" 0 "$fe_ok" fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FACTORY_REUSE_SUITE_RESULT=yes -- 001-01
verifier_exact "ca24_le moteur a bien été appelé" 0 "1" fe_runs
verifier_exact "ca24_le résultat gardé existant est intact" 0 "$fe_garde" fe_etat
verifier "ca24_en repli, la machine fait comme avec no : le résultat gardé est réutilisé et dit sur la ligne OK" 0 "^FIN-ISSUE OK 001-01 $fe_court : 3 tests, 0 échec, 0 ignoré ; suite réutilisée \(vérifiée le [0-9TZ:-]+\)$" \
  fe_dernier scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FACTORY_REUSE_SUITE_RESULT=yes FAUX_IMAGE=1 -- 001-01

# CA-23 : dans le conteneur (FACTORY_EN_CONTENEUR=1), aucun appel au moteur
verifier_exact "ca23_fin-issue.sh dans le conteneur : exécution directe, sortie comme avec no" 0 "$fe_avant" fe_sortie scripts/fin-issue.sh FACTORY_CONTAINER_SUITE=yes FACTORY_EN_CONTENEUR=1 -- 001-01
verifier "ca23_fin-issue.sh dans le conteneur : le moteur n'est jamais appelé" 0 "" fe_sans_moteur
verifier_exact "ca23_suite-conteneur.sh verifier dans le conteneur : la suite seule, sans avis" 0 "Tests : TESTS OK : 3 vérifications
VERIFY OK" fe_sortie scripts/suite-conteneur.sh FACTORY_CONTAINER_SUITE=yes FACTORY_EN_CONTENEUR=1 -- verifier
verifier "ca23_suite-conteneur.sh dans le conteneur : le moteur n'est jamais appelé" 0 "" fe_sans_moteur
verifier "ca23_une autre valeur que 1 ne désactive pas le conteneur" 0 "SUITE EN CONTENEUR" fe_sortie scripts/suite-conteneur.sh FACTORY_EN_CONTENEUR=0 -- verifier
verifier_exact "ca23_config-factory.sh dans le conteneur : CONTAINER_SUITE vaut no" 0 "no" env FACTORY_CONTAINER_SUITE=yes FACTORY_EN_CONTENEUR=1 scripts/config-factory.sh --suite-conteneur
# La suite de la factory tourne elle-même dans le conteneur : elle oublie la variable, sinon ses cas « yes » n'y testeraient rien
verifier_exact "ca23_l'en-tête de la suite retire FACTORY_EN_CONTENEUR" 0 "absente" env -u FACTORY_TESTS_EN_COURS FACTORY_EN_CONTENEUR=1 bash -c '. "$1"; echo "${FACTORY_EN_CONTENEUR-absente}"' "$ici/run.sh" "$ici/lib/entete.sh"

# CS-07 : les refus de sécurité de fin-issue.sh sont les mêmes avec yes et no, avant tout appel au moteur
fe_refus() { # fe_refus <code> <dernière ligne> <yes|no>
  local code=0; fe scripts/fin-issue.sh "FACTORY_CONTAINER_SUITE=$3" ${fe_env[@]+"${fe_env[@]}"} -- 001-01 || code=$?
  [ "$code" -eq "$1" ] && [ "$(tail -n 1 "$fe_bin/out")" = "$2" ] && fe_sans_moteur && return 0
  echo "code $code ; $(tail -c 300 "$fe_bin/out")"; return 1
}
for fe_v in yes no; do
  fe_env=(); : > non-suivi
  verifier "cs07_$fe_v, arbre non propre : refus" 0 "" fe_refus 1 "FIN-ISSUE ECHEC : arbre Git non propre : commitez ou ignorez ces fichiers (verify-clean.sh testerait ce qui n'est pas dans le commit)" "$fe_v"
  rm -f non-suivi; git update-index --skip-worktree src/test/A.java
  verifier "cs07_$fe_v, fichier skip-worktree : refus" 0 "" fe_refus 1 "FIN-ISSUE ECHEC : fichiers marqués skip-worktree ou assume-unchanged : leur contenu copié peut différer du commit" "$fe_v"
  git update-index --no-skip-worktree src/test/A.java; fe_env=(TESTS_DIR=../ailleurs)
  verifier "cs07_$fe_v, TESTS_DIR hors du dépôt : refus 64" 0 "" fe_refus 64 "FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif à l'intérieur du dépôt" "$fe_v"
done
fe_env=()
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
