#!/usr/bin/env bash
# Tests de factory/scripts/fin-issue.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "fin-issue.sh" \
  docs/prd/001-m.md factory/scripts/criteres-sans-test.sh factory/scripts/fin-issue.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/verify-clean.sh scripts/fin-issue.sh scripts/verify-clean.sh; then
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
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
