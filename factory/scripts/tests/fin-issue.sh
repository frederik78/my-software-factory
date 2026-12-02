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
printf 'FIN_ISSUE_IGNORES_AUTORISES=6\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : ignorés autorisés par la configuration" 0 "FIN-ISSUE OK 001-01 .* : 7 tests, 0 échec, 6 ignorés \(autorisés\)" scripts/fin-issue.sh 001-01
printf 'FIN_ISSUE_IGNORES_AUTORISES=5\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : plus d'ignorés que l'autorisation = échec (borne)" 1 "FIN-ISSUE ECHEC : 6 test\(s\) ignoré" scripts/fin-issue.sh 001-01
printf 'FIN_ISSUE_IGNORES_AUTORISES=abc\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
verifier "fin-issue : autorisation invalide = 64" 64 "FIN_ISSUE_IGNORES_AUTORISES invalide" scripts/fin-issue.sh 001-01
git rm -qf .factory.conf; git -c user.name=t -c user.email=t@t commit -qm conf
fin_projet "echo bonjour"
verifier "fin-issue : nombre illisible = échec dit clairement" 1 "FIN-ISSUE ECHEC : nombre de tests ignorés illisible" scripts/fin-issue.sh 001-01
printf 'FIN_ISSUE_IGNORES_AUTORISES=inconnu\n' > .factory.conf; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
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
printf 'FIN_ISSUE_ARGUMENTS=-Dx=/A B/C D|-Pessai\n' > .factory.local.conf; printf '.factory.local.conf\n' >> .gitignore; git add -A; git -c user.name=t -c user.email=t@t commit -qm conf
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
printf 'FIN_ISSUE_ARGUMENTS=-Pessai\n' > .factory.local.conf
verifier "fin-issue : arguments de configuration signalés" 0 "FIN-ISSUE OK .* ; arguments : -Pessai \(configuration\)" scripts/fin-issue.sh 001-01
: > .factory.local.conf
fin_projet "echo '[INFO] Tests run: 2, Failures: 0, Errors: 0, Skipped: 1'"
verifier "fin-issue : autorisation venue de l'environnement signalée" 0 "FIN-ISSUE OK .* ; autorisation d'ignorés venue de l'environnement" env FACTORY_FIN_ISSUE_IGNORES_AUTORISES=1 scripts/fin-issue.sh 001-01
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
verifier "fin-issue : DOSSIER_TESTS absolu refusé" 64 "FIN-ISSUE ECHEC : DOSSIER_TESTS" env DOSSIER_TESTS="$p/src/test" scripts/fin-issue.sh 001-01
verifier "fin-issue : DOSSIER_TESTS avec .. refusé" 64 "FIN-ISSUE ECHEC : DOSSIER_TESTS" env DOSSIER_TESTS="src/../../x" scripts/fin-issue.sh 001-01
verifier "fin-issue : DOSSIER_TESTS relatif admis" 0 "FIN-ISSUE OK" env DOSSIER_TESTS="src/test" scripts/fin-issue.sh 001-01
# Configuration lue dans l'extraction de HEAD (F-05) : dossier de tests bash réglé par .factory.conf commité.
git rm -q -f src/test/A.java; mkdir -p tests-bash autre; printf 'verifier "ca10_x" 0 "" true\n' > tests-bash/run.sh; printf 'rien\n' > autre/LISEZMOI
printf 'args.txt\n.factory.local.conf\n' > .gitignore; printf 'DOSSIER_TESTS=tests-bash\n' > .factory.conf; commit_tout
verifier "ca19_dossier réglé par .factory.conf : issue couverte = FIN-ISSUE OK" 0 "FIN-ISSUE OK 001-01 " scripts/fin-issue.sh 001-01
verifier "ca19_critère sans cas = ECHEC critère sans test" 1 "FIN-ISSUE ECHEC : .*critère sans test" scripts/fin-issue.sh 001-02
verifier_exact "ca19_la raison « critère sans test » est absente du succès" 0 "" sh -c 'scripts/fin-issue.sh 001-01 2>&1 | grep "critère sans test"; true'
printf 'DOSSIER_TESTS=autre\n' > .factory.local.conf
verifier "ca25_.factory.local.conf non versionné ignoré dans l'extraction" 0 "FIN-ISSUE OK 001-01 " scripts/fin-issue.sh 001-01
/bin/rm -f .factory.local.conf
verifier "ca25_FACTORY_DOSSIER_TESTS s'applique dans l'extraction" 1 "FIN-ISSUE ECHEC : .*critère sans test" env FACTORY_DOSSIER_TESTS=autre scripts/fin-issue.sh 001-01
REFUS="FIN-ISSUE ECHEC : DOSSIER_TESTS doit être un chemin relatif"
for mauvais in "$p/tests-bash" .. ../x a/../b x/..; do
  etiquette="${mauvais#"$p"/}"; [ "$etiquette" != "tests-bash" ] || etiquette="chemin absolu"
  verifier "ca20_variable DOSSIER_TESTS=$etiquette refusée, sans build" 64 "^$REFUS" env DOSSIER_TESTS="$mauvais" scripts/fin-issue.sh 001-01
  verifier "ca20_FACTORY_DOSSIER_TESTS=$etiquette refusée" 64 "^$REFUS" env FACTORY_DOSSIER_TESTS="$mauvais" scripts/fin-issue.sh 001-01
  printf 'DOSSIER_TESTS=%s\n' "$mauvais" > .factory.local.conf
  verifier "ca20_.factory.local.conf DOSSIER_TESTS=$etiquette refusé" 64 "^$REFUS" scripts/fin-issue.sh 001-01
  /bin/rm -f .factory.local.conf
  printf 'DOSSIER_TESTS=%s\n' "$mauvais" > .factory.conf; commit_tout
  verifier "ca20_.factory.conf DOSSIER_TESTS=$etiquette refusé" 64 "^$REFUS" scripts/fin-issue.sh 001-01
  printf 'DOSSIER_TESTS=tests-bash\n' > .factory.conf; commit_tout
done
# Le refus précède le build : un build qui laisserait une trace n'est pas lancé.
fin_projet "touch '$p/build-lance.txt'; echo '[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0'"
printf 'DOSSIER_TESTS=../x\n' > .factory.conf; commit_tout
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
verifier "fin-issue : FIN_ISSUE_IGNORES_AUTORISES=inconnu tolère aussi ce résumé, et le dit" 0 "FIN-ISSUE OK 001-01 .* : tests non comptés, ignorés inconnus \(autorisé\)" env FACTORY_FIN_ISSUE_IGNORES_AUTORISES=inconnu scripts/fin-issue.sh 001-01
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
sortie="$(env FACTORY_FIN_ISSUE_IGNORES_AUTORISES=1 COMMANDE_VERIFY="$ma_commande" scripts/fin-issue.sh 001-01 -- -Dx=1 2>&1)"
printf '%s\n' "$sortie" | tail -1 | grep -Eq "autorisation d'ignorés venue de l'environnement ; suite réutilisée \(vérifiée le $DATE_ISO\)\$" && ok "cs05_fin-issue : la mention finit la ligne, même après la note d'autorisation" || ko "cs05_fin-issue : note d'autorisation" "$(printf '%s\n' "$sortie" | tail -1)"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
