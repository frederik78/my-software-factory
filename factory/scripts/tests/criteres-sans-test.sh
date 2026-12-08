#!/usr/bin/env bash
# Tests de factory/scripts/criteres-sans-test.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "criteres-sans-test.sh" \
  docs/issues/001-09-x.md docs/issues/001-10-x.md docs/issues/001-11-x.md docs/prd/001-m.md factory/scripts/criteres-sans-test.sh \
  factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table scripts/criteres-sans-test.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
printf '@Test void ca10_x() {}\n@Test void cs07_y() {}\n' > src/test/A.java
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10, CS-07]" "[]"
verifier "liste en ligne couverte" 0 "OK .*2 critère" scripts/criteres-sans-test.sh 001-01
issue_id "$p" 001-02 "En cours" docs/prd/001-m.md "
  - CA-10
  - \"CS-07\"" "[]"
verifier "liste YAML sur plusieurs lignes lue (pas de faux OK à 0)" 0 "OK .*2 critère" scripts/criteres-sans-test.sh 001-02
issue_id "$p" 001-03 "En cours" docs/prd/001-m.md "[]" "[]"
verifier "aucun critère = erreur, jamais un faux OK" 1 "ERREUR .*aucun critère" scripts/criteres-sans-test.sh 001-03
printf -- '---\nid: 001-09\ntitre: Refacto\nprd: docs/prd/001-m.md\nstatut: En cours\ndepend_de: []\ncriteres: []\ncriteres_justification: refactorisation sans changement de comportement\nbranche:\n---\n' > docs/issues/001-09-x.md
verifier "aucun critère justifié (criteres_justification) = accepté, sans faux MANQUE" 0 "OK .*aucun critère, justifié" scripts/criteres-sans-test.sh 001-09
printf -- '---\nid: 001-10\ntitre: Refacto\nprd: docs/prd/001-m.md\nstatut: En cours\ndepend_de: []\ncriteres: []\ncriteres_justification:   \nbranche:\n---\n' > docs/issues/001-10-x.md
verifier "aucun critère, justification blanche = erreur" 1 "ERREUR .*aucun critère" scripts/criteres-sans-test.sh 001-10
printf -- '---\nid: 001-11\ntitre: T\nprd: docs/prd/001-m.md\nstatut: En cours\ndepend_de: []\ncriteres: [CA-99]\ncriteres_justification: issue large\nbranche:\n---\n' > docs/issues/001-11-x.md
verifier "justification sans effet quand des critères sont déclarés (CA-99 sans test)" 1 "MANQUE .*CA-99" scripts/criteres-sans-test.sh 001-11
issue_id "$p" 001-04 "En cours" docs/prd/001-m.md "[CA-1, CA-11]" "[]"
verifier "CA-1 ne se confond pas avec CA-10 / CA-11 sans test" 1 "MANQUE .*2/2" scripts/criteres-sans-test.sh 001-04
issue_id "$p" 001-05 "À faire" docs/prd/001-m.md "[CA-99]" "[]"
verifier "--tous ignore les issues « À faire »" 1 "" scripts/criteres-sans-test.sh --tous
out="$(scripts/criteres-sans-test.sh --tous 2>&1)"; printf '%s' "$out" | grep_entier "001-05" && ko "--tous ne liste pas 001-05" "$out" || ok "--tous ne liste pas 001-05"
verifier "sans argument = usage (64)" 64 "Usage" scripts/criteres-sans-test.sh
verifier "issue inconnue = 64" 64 "Aucune issue" scripts/criteres-sans-test.sh 999
rm -rf src/test; mkdir tests; printf 'def test_ca10_x():\n    pass\ndef test_cs07_y():\n    pass\n' > tests/t.py
verifier "dossier de tests détecté automatiquement (tests/)" 0 "OK .*2 critère" scripts/criteres-sans-test.sh 001-01
rm -rf tests; verifier "dossier de tests absent = 64" 64 "introuvable" scripts/criteres-sans-test.sh 001-01
fi

if section "criteres-sans-test.sh : seule une déclaration de test couvre un critère" \
  docs/prd/001-m.md factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  scripts/criteres-sans-test.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
issue_id "$p" 001-01 "En cours" docs/prd/001-m.md "[CA-10]" "[]"
# critere_fichier <description> <code attendu> <fichier de tests> : le contenu du fichier vient de l'entrée standard.
critere_fichier() {
  rm -rf src/test; mkdir -p "$(dirname "src/test/$3")"; cat > "src/test/$3"
  if [ "$2" -eq 0 ]; then verifier "$1" 0 "OK .*1 critère" scripts/criteres-sans-test.sh 001-01
  else verifier "$1" 1 "MANQUE .*1/1 sans test : CA-10" scripts/criteres-sans-test.sh 001-01; fi
}
critere_fichier "mention : commentaire //" 1 A.java <<'EOF'
// CA-10
@Test void autre() {}
EOF
critere_fichier "mention : Javadoc /** */" 1 A.java <<'EOF'
/** Couvre ca10_x, voir CA-10. */
class A {
  /**
   * CA-10
   * void ca10_x() {
   */
  @Test void autre() {}
}
EOF
critere_fichier "mention : commentaire #" 1 t.py <<'EOF'
# CA-10
def test_autre():
    pass
EOF
critere_fichier "mention : docstring Python sur plusieurs lignes" 1 t.py <<'EOF'
def test_autre():
    """Vérifie un cas.

    CA-10 : ca10_x
    """
EOF
critere_fichier "mention : message d'assertion Java" 1 A.java <<'EOF'
@Test void autre() { assertEquals(1, x, "CA-10"); }
EOF
critere_fichier "mention : message d'assertion Python" 1 t.py <<'EOF'
def test_autre():
    assert x == 1, "CA-10"
EOF
critere_fichier "mention : message d'assertion sur la ligne d'un test Node" 1 a.test.js <<'EOF'
it('autre', () => expect(x, 'CA-10').toBe(1));
EOF
critere_fichier "mention : chaîne de test ordinaire" 1 a.test.ts <<'EOF'
const id = "CA-10";
foo('ca10');
EOF
critere_fichier "mention : chaîne qui contient une déclaration" 1 A.java <<'EOF'
String s = "void ca10_x() {";
log("@DisplayName(\"CA-10\")");
EOF
critere_fichier "mention : commentaire en fin de déclaration" 1 A.java <<'EOF'
@Test void autre() {} // CA-10
EOF
critere_fichier "mention : fichier .md du dossier de tests" 1 notes.md <<'EOF'
void ca10_x() {
def test_ca10():
it('CA-10', x)
EOF
critere_fichier "mention : fichier .json du dossier de tests" 1 data.json <<'EOF'
{ "critere": "CA-10", "test": "void ca10_x(" }
EOF
critere_fichier "ligne commentée : // void ca10_x() {" 1 A.java <<'EOF'
// void ca10_x() {
EOF
critere_fichier "ligne commentée : /* class Ca10Test" 1 A.java <<'EOF'
/* class Ca10Test {
EOF
critere_fichier "ligne commentée : * @DisplayName" 1 A.java <<'EOF'
 * @DisplayName("CA-10")
EOF
critere_fichier "ligne commentée : # def test_ca10" 1 t.py <<'EOF'
    # def test_ca10():
EOF
critere_fichier "ligne commentée : // it('CA-10')" 1 a.test.js <<'EOF'
  // it('CA-10', () => {});
EOF
critere_fichier "non déclaration : méthode Java privée (auxiliaire, jamais un test)" 1 A.java <<'EOF'
private void ca10_x() {}
EOF
critere_fichier "non déclaration : fonction Python sans préfixe test" 1 t.py <<'EOF'
def ca10_aide():
    pass
EOF
critere_fichier "non déclaration : classe Python sans préfixe Test" 1 t.py <<'EOF'
class Ca10Aide:
    pass
EOF
critere_fichier "non déclaration : it.todo et it.skip" 1 a.test.js <<'EOF'
it.todo('CA-10');
it.skip('CA-10', () => {});
EOF
critere_fichier "déclaration : classe Java" 0 Ca10Test.java <<'EOF'
public final class Ca10Test {
EOF
critere_fichier "déclaration : méthode Java" 0 A.java <<'EOF'
    void ca10_x() {
EOF
critere_fichier "déclaration : méthode Java annotée, sur une ligne" 0 A.java <<'EOF'
    @Test @Timeout(value = 5) public void CA_10_x() throws Exception {
EOF
critere_fichier "déclaration : @DisplayName" 0 A.java <<'EOF'
    @DisplayName("CA-10 : la somme") 
EOF
critere_fichier "déclaration : @DisplayName devant la méthode" 0 A.java <<'EOF'
    @DisplayName("CA 10") @Test void autre() {}
EOF
critere_fichier "déclaration : méthode après un @DisplayName sur la même ligne" 0 A.java <<'EOF'
    @DisplayName("autre") @Test void ca10_x() {}
EOF
critere_fichier "déclaration : classe Kotlin" 0 A.kt <<'EOF'
internal class Ca10Test {
EOF
critere_fichier "déclaration : fonction Kotlin" 0 A.kt <<'EOF'
    @Test fun ca10_x() = runTest {
EOF
critere_fichier "déclaration : fonction Kotlin entre backticks" 0 A.kt <<'EOF'
    fun `CA-10 la somme est juste`() {
EOF
critere_fichier "déclaration : @DisplayName en Kotlin" 0 A.kt <<'EOF'
    @DisplayName("ca10 la somme")
EOF
critere_fichier "déclaration : def test_ Python" 0 t.py <<'EOF'
def test_ca10_x():
EOF
critere_fichier "déclaration : async def test_ Python indenté" 0 t.py <<'EOF'
    async def test_ca_10(self):
EOF
critere_fichier "déclaration : def testCa10 Python" 0 t.py <<'EOF'
    def testCa10(self):
EOF
critere_fichier "déclaration : class TestCa10 Python" 0 t.py <<'EOF'
class TestCa10:
EOF
critere_fichier "déclaration : class TestCa10 Python avec parent" 0 t.py <<'EOF'
class TestCa10Somme(unittest.TestCase):
EOF
critere_fichier "déclaration : it, guillemets simples" 0 a.test.js <<'EOF'
  it('CA-10 : la somme', () => {});
EOF
critere_fichier "déclaration : test, guillemets doubles" 0 a.test.ts <<'EOF'
test("ca10 la somme", async () => {});
EOF
critere_fichier "déclaration : describe, backticks" 0 a.spec.mjs <<'EOF'
describe(`CA 10`, () => {});
EOF
critere_fichier "déclaration : it.each sur une ligne" 0 a.test.tsx <<'EOF'
it.each([1, 2])('CA-10 %s', (n) => {});
EOF
critere_fichier "déclaration : test.each, table entre backticks" 0 a.test.js <<'EOF'
test.each`a${1}`("CA-10 $a", () => {});
EOF
critere_fichier "déclaration : it.each sur plusieurs lignes" 0 a.test.js <<'EOF'
it.each([
  [1],
])(`CA-10 %s`, (n) => {});
EOF
critere_fichier "déclaration : test.describe, await" 0 a.spec.ts <<'EOF'
await test.describe('CA-10', () => {});
EOF
critere_fichier "déclaration : méthode Java au nom accentué" 0 A.java <<'EOF'
    void ca10_leJsonDuReçuEstComplet() {
EOF
critere_fichier "déclaration : classe Java au nom accentué" 0 A.java <<'EOF'
class ReçuTest_ca10 extends Base {
EOF
critere_fichier "déclaration : fonction Python au nom accentué" 0 t.py <<'EOF'
def test_reçu_ca10():
EOF
critere_fichier "motif : zéros de tête ignorés (ca010)" 0 A.java <<'EOF'
void ca010_x() {
EOF
critere_fichier "motif : CA-1 n'est pas CA-10" 1 A.java <<'EOF'
void ca1_x() {
void ca100_x() {
void xca10_x() {
EOF
fi

if section "criteres-sans-test.sh : tests bash" \
  docs/prd/002-m.md factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  scripts/criteres-sans-test.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
issue_id "$p" 002-01 "En cours" docs/prd/002-m.md "[CA-10]" "[]"
issue_id "$p" 002-02 "En cours" docs/prd/002-m.md "[CA-10, CS-01]" "[]"
# verdict_cas <description> <code attendu> <fichier de tests> [issue] : le contenu du fichier vient de l'entrée standard.
# Attention : ce helper porte le nom d'une fonction de test reconnue par défaut (BASH_TEST_FUNCTIONS) ; ses appels ci-dessous sont donc des déclarations
# de test pour le contrôle lui-même. Voulu (le dépôt se contrôle avec ses propres cas) ; sa ligne de définition n'est pas reconnue (pas de guillemet après le nom).
verdict_cas() {
  local iss="${4:-002-01}"
  rm -rf src/test; mkdir -p "$(dirname "src/test/$3")"; cat > "src/test/$3"
  if [ "$2" -eq 0 ]; then verifier "$1" 0 "^OK " scripts/criteres-sans-test.sh "$iss"
  else verifier "$1" 1 "^MANQUE " scripts/criteres-sans-test.sh "$iss"; fi
}
verdict_cas "ca01_verifier avec identifiant entre guillemets couvre CA-10" 0 t.sh <<'XEOF'
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca01_verdict_cas couvre CS-01" 0 t.sh 002-02 <<'XEOF'
verifier "ca10_x" 0 "OK" cmd
verdict_cas "cs01_x" 0 "OK" cmd
XEOF
verdict_cas "ca02_autre fonction ok ignorée" 1 t.sh <<'XEOF'
ok "ca10_x"
XEOF
verdict_cas "ca02_echo ignoré" 1 t.sh <<'XEOF'
echo "ca10_x"
XEOF
verdict_cas "ca02_argument sans guillemets ignoré" 1 t.sh <<'XEOF'
verifier ca10_x 0 "OK" cmd
XEOF
verdict_cas "ca02_ligne de définition ignorée" 1 t.sh <<'XEOF'
verifier() {
  local ca10_x=1
}
XEOF
verdict_cas "ca04_commentaire non indenté ignoré" 1 t.sh <<'XEOF'
# verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca04_commentaire indenté ignoré" 1 t.sh <<'XEOF'
    # verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca05_identifiant dans un texte qui ne commence pas par lui" 1 t.sh <<'XEOF'
verifier "voir ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca05_identifiant dans un autre argument que le premier" 1 t.sh <<'XEOF'
verifier "autre" 0 "ca10_x"
XEOF
verdict_cas "ca05_identifiant seulement dans un commentaire final" 1 t.sh <<'XEOF'
verifier "autre" 0 "OK" cmd # ca10
XEOF
verdict_cas "ca05_appel en milieu de ligne" 1 t.sh <<'XEOF'
rm -rf d; verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_document ici <<'EOF' ignoré" 1 t.sh <<'XEOF'
cat > f <<'EOF'
verifier "ca10_x" 0 "OK" cmd
EOF
XEOF
verdict_cas "ca06_document ici <<EOF ignoré" 1 t.sh <<'XEOF'
cat > f <<EOF
verifier "ca10_x" 0 "OK" cmd
EOF
XEOF
verdict_cas "ca06_document ici <<\"EOF\" ignoré" 1 t.sh <<'XEOF'
cat > f <<"EOF"
verifier "ca10_x" 0 "OK" cmd
EOF
XEOF
verdict_cas "ca06_document ici <<-EOF à délimiteur indenté par tabulation ignoré" 1 t.sh < <(printf 'cat > f <<-EOF\n\tverifier "ca10_x" 0 "OK" cmd\n\tEOF\n')
verdict_cas "ca06_deux documents ici sur une ligne : le corps du second est ignoré" 1 t.sh <<'XEOF'
cat <<A <<B
x
A
verifier "ca10_x" 0 "OK" cmd
B
XEOF
verdict_cas "ca06_deux documents ici sur une ligne : l'appel après les deux est couvert" 0 t.sh <<'XEOF'
cat <<A <<B
x
A
y
B
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_document ici <<\EOF ignoré" 1 t.sh <<'XEOF'
cat <<\EOF
verifier "ca10_x" 0 "OK" cmd
EOF
XEOF
verdict_cas "ca06_document ici <<$'EOF' ignoré" 1 t.sh <<'XEOF'
cat <<$'EOF'
verifier "ca10_x" 0 "OK" cmd
EOF
XEOF
verdict_cas "ca06_fins de ligne CRLF : délimiteur reconnu, l'appel suivant est couvert" 0 t.sh < <(printf 'cat <<EOF\r\nverifier "cs01_y" 0\r\nEOF\r\nverifier "ca10_x" 0 "OK" cmd\r\n')
verdict_cas "ca06_chaîne ici <<< n'ouvre pas de document" 0 t.sh <<'XEOF'
cat <<< "x"
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_<< dans une chaîne entre guillemets n'ouvre pas de document" 0 t.sh <<'XEOF'
verifier "cs01_x <<\EOF y" 0 "OK" cmd
verifier 'cs01_z <<EOF' 0 "OK" cmd
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_document ici ouvert dans une substitution de commande entre guillemets ignoré" 1 t.sh <<'XEOF'
out="$(cat <<EOF
verifier "ca10_x" 0 "OK" cmd
EOF
)"
XEOF
verdict_cas "ca06_document ici ouvert dans des apostrophes inverses entre guillemets ignoré" 1 t.sh <<'XEOF'
out="`cat <<EOF
verifier "ca10_x" 0 "OK" cmd
EOF
`"
XEOF
verdict_cas "ca06_document ici ouvert dans une substitution de commande sans guillemets ignoré" 1 t.sh <<'XEOF'
out=$(cat <<EOF
verifier "ca10_x" 0 "OK" cmd
EOF
)
XEOF
verdict_cas "ca06_après une substitution de commande entre guillemets refermée, l'appel suivant est couvert" 0 t.sh <<'XEOF'
out="$(cat <<EOF
x
EOF
)"
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_limite assumée : substitution puis chevrons doubles dans la même chaîne ouvre un document (faux MANQUE, sens sûr)" 1 t.sh <<'XEOF'
verifier "cs01_x $(date) <<EOF" 0 "OK" cmd
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_le même appel après le délimiteur final est couvert" 0 t.sh <<'XEOF'
cat > f <<'EOF'
verifier "ca10_x" 0 "OK" cmd
EOF
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca06_après un <<-EOF à tabulation, l'appel suivant est couvert" 0 t.sh < <(printf 'cat > f <<-EOF\n\tverifier "cs01_y" 0\n\tEOF\nverifier "ca10_x" 0 "OK" cmd\n')
verdict_cas "ca06_ouverture sur la ligne d'un appel : l'appel compte, le corps non" 0 t.sh <<'XEOF'
verifier "ca10_x" 0 "OK" cmd <<EOF
verifier "cs01_y" 0
EOF
XEOF
verdict_cas "ca07_CA-10 couvert par « CA-10 x »" 0 t.sh <<'XEOF'
verifier "CA-10 x" 0 "OK" cmd
XEOF
verdict_cas "ca07_CA-10 couvert par ca_10" 0 t.sh <<'XEOF'
verifier "ca_10" 0 "OK" cmd
XEOF
verdict_cas "ca07_CA-10 couvert par « CA 10 »" 0 t.sh <<'XEOF'
verifier "CA 10" 0 "OK" cmd
XEOF
verdict_cas "ca07_CA-10 couvert par Ca010" 0 t.sh <<'XEOF'
verifier "Ca010" 0 "OK" cmd
XEOF
verdict_cas "ca07_ca1_x ne couvre pas CA-10" 1 t.sh <<'XEOF'
verifier "ca1_x" 0 "OK" cmd
XEOF
verdict_cas "ca07_ca100_x ne couvre pas CA-10" 1 t.sh <<'XEOF'
verifier "ca100_x" 0 "OK" cmd
XEOF
issue_id "$p" 002-07 "En cours" docs/prd/002-m.md "[CA-1]" "[]"
verdict_cas "ca07_ca10_x ne couvre pas CA-1" 1 t.sh 002-07 <<'XEOF'
verifier "ca10_x" 0 "OK" cmd
XEOF
verdict_cas "ca07_ca1_x couvre CA-1" 0 t.sh 002-07 <<'XEOF'
verifier "ca1_x" 0 "OK" cmd
XEOF
verdict_cas "ca08_dossier sans appel reconnu : MANQUE sans erreur" 1 t.sh <<'XEOF'
echo rien
XEOF
rm -rf src/test; mkdir -p src/test/sous/profond
printf 'verifier "ca10_x" 0 "OK" cmd\n' > src/test/a.sh
printf 'verdict_cas "cs01_y" 0 "OK" cmd\n' > src/test/sous/profond/b.sh
printf 'verifier "ca11_z" 0 "OK" cmd\n' > src/test/n.md; printf 'verifier "ca11_z" 0 "OK" cmd\n' > src/test/n.txt; printf 'verifier "ca11_z" 0 "OK" cmd\n' > src/test/n.bash
issue_id "$p" 002-03 "En cours" docs/prd/002-m.md "[CA-10, CS-01]" "[]"
issue_id "$p" 002-04 "En cours" docs/prd/002-m.md "[CA-11]" "[]"
verifier "ca09_union des .sh et sous-dossiers" 0 "^OK " scripts/criteres-sans-test.sh 002-03
verifier "ca09_.md .txt .bash ignorés" 1 "^MANQUE .*CA-11" scripts/criteres-sans-test.sh 002-04
rm -rf src/test; mkdir -p src/test
printf '@Test void ca10_x() {}\n' > src/test/A.java; printf 'verifier "cs01_y" 0 "OK" cmd\n' > src/test/t.sh
verifier "ca18_Java et .sh cohabitent" 0 "^OK " scripts/criteres-sans-test.sh 002-03
verdict_cas "ca01_guillemets simples : verifier 'ca10_x'" 0 t.sh <<'XEOF'
verifier 'ca10_x' 0 "OK" cmd
XEOF
verdict_cas "ca01_guillemets simples : verdict_cas 'cs01_x'" 0 t.sh 002-02 <<'XEOF'
verifier "ca10_x" 0 "OK" cmd
verdict_cas 'cs01_x' 0 "OK" cmd
XEOF
# Projet jetable NEUF : l'état « avant » est pris avant tout appel du contrôle (sinon un fichier qu'il aurait écrit y figurerait déjà).
p="$(nouveau_projet)"; cd "$p" || exit 1
issue_id "$p" 002-03 "En cours" docs/prd/002-m.md "[CA-10, CS-01]" "[]"
printf 'verifier "ca10_x" $(touch marque)\n$(touch marque)\n`touch marque`\n; touch marque\nverifier "cs01_y" `touch marque`\n' > src/test/t.sh
printf 'x: $(touch marque)\n' > .factory.conf
chmod -x src/test/t.sh
avant="$(find . -path ./.git -prune -o -print | LC_ALL=C sort | xargs cksum 2>&1)"
verifier "cs01_contenu hostile : critères couverts" 0 "^OK " scripts/criteres-sans-test.sh 002-03
[ ! -e marque ] && ok "cs01_aucune commande du contenu exécutée (pas de fichier marque)" || ko "cs01_fichier marque créé" "marque existe"
apres="$(find . -path ./.git -prune -o -print | LC_ALL=C sort | xargs cksum 2>&1)"
verifier "cs05_aucun fichier créé ni modifié par le contrôle" 0 "" test "$avant" = "$apres"
rm -rf src/test; mkdir -p src/test
printf '@Test void ca10_x() {}\n' > src/test/A.java; printf 'def test_ca11_x():\n    pass\n' > src/test/t.py
printf '@Test fun ca12_x() {}\n' > src/test/K.kt; printf "it('CA-13 x', () => {});\n" > src/test/a.test.js
issue_id "$p" 002-05 "En cours" docs/prd/002-m.md "[CA-10, CA-11, CA-12, CA-13]" "[]"
verifier "ca17_Java, Python, Kotlin, JS/TS : résultat inchangé" 0 "^OK +002-05-x.md: 4 critère\(s\), tous couverts$" scripts/criteres-sans-test.sh 002-05
rm -f .factory.conf
fi

if section "criteres-sans-test.sh : clé TESTS_BASH_FONCTIONS (liste des fonctions de test bash)" \
  docs/prd/002-m.md factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  scripts/criteres-sans-test.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
issue_id "$p" 002-01 "En cours" docs/prd/002-m.md "[CA-10]" "[]"
mkdir -p src/test
# Message attendu, écrit en littéral (source indépendante du code) ; la valeur refusée n'y est jamais recopiée.
invalide_f="BASH_TEST_FUNCTIONS invalide : 1 à 20 noms séparés par des espaces, chacun de 64 caractères au plus parmi A-Z a-z 0-9 _ et ne commençant pas par un chiffre (voir .factory.conf, .factory.local.conf, FACTORY_BASH_TEST_FUNCTIONS)."
printf 'cas "ca10_x" 0\n' > src/test/t.sh
verifier "ca03_BASH_TEST_FUNCTIONS=cas : la ligne cas couvre CA-10" 0 "^OK " env FACTORY_BASH_TEST_FUNCTIONS=cas scripts/criteres-sans-test.sh 002-01
printf 'verifier "ca10_x" 0\n' > src/test/t.sh
verifier "ca03_la liste remplace le défaut : verifier ne couvre plus (MANQUE)" 1 "^MANQUE " env FACTORY_BASH_TEST_FUNCTIONS=cas scripts/criteres-sans-test.sh 002-01
verifier "ca03_sans clé : défaut inchangé" 0 "^OK " scripts/criteres-sans-test.sh 002-01

# Valeur refusée : code 64, message exact, et l'erreur précède toute lecture des tests (le dossier de tests absent n'est pas signalé).
refuse_f() { # refuse_f <description> <valeur>
  verifier_exact "$1" 64 "$invalide_f" env FACTORY_BASH_TEST_FUNCTIONS="$2" TESTS_DIR=absent scripts/criteres-sans-test.sh 002-01
}
# Les cas ci-dessous passent par refuse_f (message exact) ; une déclaration `verifier` littérale par critère le rend visible du contrôle des critères.
verifier "ca14_liste vide : code 64 et message BASH_TEST_FUNCTIONS invalide" 64 "^BASH_TEST_FUNCTIONS invalide" env FACTORY_BASH_TEST_FUNCTIONS= TESTS_DIR=absent scripts/criteres-sans-test.sh 002-01
refuse_f "ca14_liste vide refusée" ""
refuse_f "ca14_espaces seuls refusés" "   "
for v in a-b a.b 1a -a 'a;b' '$(x)' 'a*' "$(printf 'a%.0s' $(seq 65))" "$(printf 'n%s ' $(seq 21))"; do refuse_f "ca14_valeur refusée : ${v:0:20}" "$v"; done
accepte_f() { printf 'cas "ca10_x" 0\n' > src/test/t.sh; verifier "$1" 0 "^OK " env FACTORY_BASH_TEST_FUNCTIONS="$2" scripts/criteres-sans-test.sh 002-01; }
printf 'cas "ca10_x" 0\n' > src/test/t.sh
accepte_f "ca14_borne : nom de 64 caractères accepté" "cas $(printf 'a%.0s' $(seq 64))"
accepte_f "ca14_borne : 20 noms acceptés" "cas $(printf 'n%s ' $(seq 19))"
accepte_f "ca14_espaces multiples et de bord tolérés" "  cas   verifier "

# Priorité : variable > .factory.local.conf > .factory.conf > défaut.
rm -f .factory.conf .factory.local.conf
printf 'BASH_TEST_FUNCTIONS=confv\n' > .factory.conf
printf 'confv "ca10_x" 0\n' > src/test/t.sh
verifier "ca15_.factory.conf lu" 0 "^OK " scripts/criteres-sans-test.sh 002-01
printf 'BASH_TEST_FUNCTIONS=conflocal\n' > .factory.local.conf
verifier "ca15_.factory.local.conf l'emporte sur .factory.conf" 1 "^MANQUE " scripts/criteres-sans-test.sh 002-01
printf 'conflocal "ca10_x" 0\n' > src/test/t.sh
verifier "ca15_.factory.local.conf lu" 0 "^OK " scripts/criteres-sans-test.sh 002-01
printf 'cvar "ca10_x" 0\n' > src/test/t.sh
verifier "ca15_la variable l'emporte sur les deux fichiers" 0 "^OK " env FACTORY_BASH_TEST_FUNCTIONS=cvar scripts/criteres-sans-test.sh 002-01
verifier_exact "ca15_variable vide : l'emporte aussi, donc refusée" 64 "$invalide_f" env FACTORY_BASH_TEST_FUNCTIONS= scripts/criteres-sans-test.sh 002-01
rm -f .factory.local.conf; printf 'BASH_TEST_FUNCTIONS=\n' > .factory.conf
verifier_exact "ca15_valeur vide dans .factory.conf : refusée" 64 "$invalide_f" scripts/criteres-sans-test.sh 002-01
rm -f .factory.conf

# Valeurs hostiles : jamais exécutées, jamais prises pour un motif.
printf 'verifier "ca10_x" 0\n' > src/test/t.sh
for v in 'verifier;touch marque' '$(touch marque)' '`touch marque`' '.*' 'a|b' 'a b;c' '-x' "$(printf 'verifier\ntouch marque')" "$(printf 'verifier\ttouch')" 'é'; do
  refuse_f "cs02_valeur hostile refusée : $(printf '%s' "$v" | tr '\n\t' '  ')" "$v"
done
verifier "cs02_valeur « verifier;touch marque » : code 64, message BASH_TEST_FUNCTIONS invalide" 64 "^BASH_TEST_FUNCTIONS invalide" env FACTORY_BASH_TEST_FUNCTIONS='verifier;touch marque' scripts/criteres-sans-test.sh 002-01
[ ! -e marque ] && ok "cs02_aucune commande de la valeur exécutée (pas de fichier marque)" || ko "cs02_fichier marque créé" "marque existe"
# Le motif .* est refusé comme les autres (liste ci-dessus) : code 64 et message seul, aucune ligne OK ni MANQUE, donc jamais un critère couvert.
verifier_exact "cs02_valeur avec saut de ligne final refusée (rien n'est rogné)" 64 "$invalide_f" env FACTORY_BASH_TEST_FUNCTIONS="$(printf 'verifier\n.')" scripts/criteres-sans-test.sh 002-01

# Fichier de configuration : jamais sourcé ni évalué, clés inconnues ignorées.
printf 'AUTRE=`touch marque`\nTESTS_DIR=\nBASH_TEST_FUNCTIONS=verifier\n' > .factory.conf
verifier "cs04_.factory.conf hostile : lu sans exécution, clés inconnues ignorées" 0 "^OK " scripts/criteres-sans-test.sh 002-01
printf 'TESTS_DIR=$(touch marque)\n' > .factory.conf
verifier_exact "cs04_TESTS_DIR=\$(touch marque) : lu comme un chemin introuvable (64), jamais évalué" 64 'Dossier de tests introuvable : $(touch marque)' scripts/criteres-sans-test.sh 002-01
[ ! -e marque ] && ok "cs04_aucune commande du fichier exécutée (pas de fichier marque)" || ko "cs04_fichier marque créé" "marque existe"
printf 'BASH_TEST_FUNCTIONS=$(touch marque)\n' > .factory.conf
verifier_exact "cs04_valeur de la clé elle-même : refusée, jamais évaluée" 64 "$invalide_f" scripts/criteres-sans-test.sh 002-01
printf 'BASH_TEST_FUNCTIONS=verifier;touch marque\n' > .factory.local.conf
verifier_exact "cs04_idem dans .factory.local.conf (point-virgule)" 64 "$invalide_f" scripts/criteres-sans-test.sh 002-01
[ ! -e marque ] && ok "cs04_toujours pas de fichier marque" || ko "cs04_fichier marque créé" "marque existe"
rm -f .factory.conf .factory.local.conf

# Caractères de contrôle : le message tient sur une seule ligne, sans séquence d'échappement ni retour chariot.
esc_f="$(printf 'ver\033[31mifier\r\rFAUX')"
sortie_f="$(env FACTORY_BASH_TEST_FUNCTIONS="$esc_f" scripts/criteres-sans-test.sh 002-01 2>&1 >/dev/null)"
[ "$sortie_f" = "$invalide_f" ] && [ "$(printf '%s\n' "$sortie_f" | wc -l | tr -d ' ')" = 1 ] && ok "cs06_séquence d'échappement et retours chariot : message exact sur une ligne" || ko "cs06_message" "$(printf '%s' "$sortie_f" | od -c | head -3)"
verifier "cs06_valeur avec séquence d'échappement : message sans caractère de contrôle, sur une ligne" 64 "^BASH_TEST_FUNCTIONS invalide[^[:cntrl:]]*$" env FACTORY_BASH_TEST_FUNCTIONS="$esc_f" scripts/criteres-sans-test.sh 002-01
printf '%s' "$sortie_f" | LC_ALL=C grep -q "[[:cntrl:]]" && ko "cs06_caractère de contrôle brut dans le message" "$(printf '%s' "$sortie_f" | od -c | head -3)" || ok "cs06_aucun caractère de contrôle brut dans le message"
sortie_f="$(printf 'BASH_TEST_FUNCTIONS=ab\033[31mc\r\n' > .factory.conf; scripts/criteres-sans-test.sh 002-01 2>&1 >/dev/null)"
[ "$sortie_f" = "$invalide_f" ] && ok "cs06_séquence d'échappement dans .factory.conf : message exact" || ko "cs06_fichier" "$(printf '%s' "$sortie_f" | od -c | head -3)"
rm -f .factory.conf
fi

if section "criteres-sans-test.sh : clé DOSSIER_TESTS (dossier des tests)" \
  docs/prd/002-m.md factory/scripts/config-factory.sh factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/tests factory/templates/.factory.conf scripts/config-factory.sh scripts/criteres-sans-test.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
# Cinq dossiers, chacun couvrant UN critère différent : la ligne MANQUE (littérale, source indépendante du code) dit lequel a été lu.
issue_id "$p" 002-11 "En cours" docs/prd/002-m.md "[CA-10, CA-11, CA-12, CA-13, CA-14]" "[]"
for d in da:ca10 db:ca11 dc:ca12 dd:ca13 src/test:ca14; do mkdir -p "${d%%:*}"; printf 'verifier "%s_x" 0 "OK" cmd\n' "${d##*:}" > "${d%%:*}/t.sh"; done
manque_f() { # manque_f <critère lu> : ligne attendue quand seul ce critère est couvert
  local c lus=""
  for c in CA-10 CA-11 CA-12 CA-13 CA-14; do [ "$c" = "$1" ] || lus="$lus $c"; done
  printf 'MANQUE 002-11-x.md: 4/5 sans test :%s' "$lus"
}
rm -f .factory.conf .factory.local.conf
printf 'TESTS_DIR=dd\n' > .factory.conf
verifier "ca10_TESTS_DIR dans .factory.conf : ce dossier est lu (pas src/test)" 1 "^$(manque_f CA-13)$" env scripts/criteres-sans-test.sh 002-11
# Les cinq sources sont toutes renseignées ; on retire la plus forte une à une.
printf 'TESTS_DIR=dc\n' > .factory.local.conf
verifier "ca11_cinq sources : la variable TESTS_DIR l'emporte" 1 "^$(manque_f CA-10)$" env TESTS_DIR=da FACTORY_TESTS_DIR=db scripts/criteres-sans-test.sh 002-11
verifier "ca11_sans la variable : FACTORY_TESTS_DIR l'emporte" 1 "^$(manque_f CA-11)$" env FACTORY_TESTS_DIR=db scripts/criteres-sans-test.sh 002-11
verifier "ca11_sans FACTORY_TESTS_DIR : .factory.local.conf l'emporte" 1 "^$(manque_f CA-12)$" env scripts/criteres-sans-test.sh 002-11
rm -f .factory.local.conf
verifier "ca11_sans .factory.local.conf : .factory.conf l'emporte" 1 "^$(manque_f CA-13)$" env scripts/criteres-sans-test.sh 002-11
rm -f .factory.conf
verifier "ca11_sans .factory.conf : détection automatique (src/test)" 1 "^$(manque_f CA-14)$" env scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=dd\n' > .factory.conf; printf 'TESTS_DIR=dc\n' > .factory.local.conf
verifier "ca11_variable TESTS_DIR vide = non définie : la source suivante s'applique" 1 "^$(manque_f CA-11)$" env TESTS_DIR= FACTORY_TESTS_DIR=db scripts/criteres-sans-test.sh 002-11
verifier "ca11_FACTORY_TESTS_DIR vide (définie) : détection, pas la valeur des fichiers" 1 "^$(manque_f CA-14)$" env FACTORY_TESTS_DIR= scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=\n' > .factory.local.conf
verifier "ca11_TESTS_DIR= vide dans .factory.local.conf : détection, pas .factory.conf" 1 "^$(manque_f CA-14)$" env scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=\n' > .factory.conf; rm -f .factory.local.conf
verifier "ca11_TESTS_DIR= vide dans .factory.conf : détection, pas d'erreur" 1 "^$(manque_f CA-14)$" env scripts/criteres-sans-test.sh 002-11
rm -f .factory.conf

# Détection automatique inchangée : src/test, puis tests, puis test.
rm -rf src; mkdir -p tests test
printf 'verifier "ca10_x" 0 "OK" cmd\n' > tests/t.sh; printf 'verifier "ca11_x" 0 "OK" cmd\n' > test/t.sh
verifier "ca12_sans configuration : tests avant test" 1 "^$(manque_f CA-10)$" env scripts/criteres-sans-test.sh 002-11
mkdir -p src/test; printf 'verifier "ca14_x" 0 "OK" cmd\n' > src/test/t.sh
verifier "ca12_sans configuration : src/test avant tests" 1 "^$(manque_f CA-14)$" env scripts/criteres-sans-test.sh 002-11
rm -rf src tests
verifier "ca12_sans configuration : test en dernier" 1 "^$(manque_f CA-11)$" env scripts/criteres-sans-test.sh 002-11

# Dossier configuré absent : introuvable, code 64, jamais de repli sur la détection (test existe ici).
absent_f="Dossier de tests introuvable : absent"
verifier "ca13_variable TESTS_DIR vers un dossier absent : 64, sans repli" 64 "^$absent_f$" env TESTS_DIR=absent scripts/criteres-sans-test.sh 002-11
verifier "ca13_FACTORY_TESTS_DIR vers un dossier absent : 64, sans repli" 64 "^$absent_f$" env FACTORY_TESTS_DIR=absent scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=absent\n' > .factory.local.conf
verifier "ca13_.factory.local.conf vers un dossier absent : 64, sans repli" 64 "^$absent_f$" scripts/criteres-sans-test.sh 002-11
rm -f .factory.local.conf; printf 'TESTS_DIR=absent\n' > .factory.conf
verifier "ca13_.factory.conf vers un dossier absent : 64, sans repli" 64 "^$absent_f$" scripts/criteres-sans-test.sh 002-11
rm -f .factory.conf

# La valeur est un chemin, jamais une option : absente, elle est introuvable (64) ; présente, elle est lue comme un dossier.
for v in -n --help -- 'a b' '-n x' '--version' '$(touch marque)'; do
  motif_v="^Dossier de tests introuvable : $(printf '%s' "$v" | sed 's/[][\.*^$(){}?+|/]/\\&/g')$"
  verifier "cs03_valeur « $v » absente : lue comme un chemin, introuvable (64)" 64 "$motif_v" env TESTS_DIR="$v" scripts/criteres-sans-test.sh 002-11
  printf 'TESTS_DIR=%s\n' "$v" > .factory.conf
  verifier "cs03_valeur « $v » absente dans .factory.conf : introuvable (64)" 64 "$motif_v" scripts/criteres-sans-test.sh 002-11
  rm -f .factory.conf
done
for v in -n --help 'avec espaces' '-x y'; do
  mkdir -p "./$v"; printf 'verifier "ca11_x" 0 "OK" cmd\n' > "./$v/t.sh"
  verifier "cs03_dossier existant « $v » : lu comme un chemin, pas comme une option" 1 "^$(manque_f CA-11)$" env TESTS_DIR="$v" scripts/criteres-sans-test.sh 002-11
done
[ ! -e marque ] && ok "cs03_rien n'est exécuté (pas de fichier marque)" || ko "cs03_fichier marque créé" "marque existe"
rm -rf ./-n ./--help "./avec espaces" "./-x y"

# Message d'erreur : la valeur est une donnée non fiable, neutralisée à l'affichage (pas de séquence d'échappement, pas de ligne forgée).
esc_d="$(printf 'ab\033[31mc\r\rFAUX')"; nl_d="$(printf 'a\nFIN-ISSUE OK')"
verifier_exact "cs06_variable avec séquence d'échappement et retours chariot : message neutralisé" 64 "Dossier de tests introuvable : ab[31mc  FAUX" env TESTS_DIR="$esc_d" scripts/criteres-sans-test.sh 002-11
verifier_exact "cs06_variable avec retour à la ligne : une seule ligne, pas de ligne forgée" 64 "Dossier de tests introuvable : a FIN-ISSUE OK" env TESTS_DIR="$nl_d" scripts/criteres-sans-test.sh 002-11
verifier_exact "cs06_FACTORY_TESTS_DIR avec retour à la ligne : une seule ligne" 64 "Dossier de tests introuvable : a FIN-ISSUE OK" env FACTORY_TESTS_DIR="$nl_d" scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=ab\033[31mc\rFAUX\n' > .factory.conf
verifier_exact "cs06_.factory.conf avec séquence d'échappement et retour chariot : message neutralisé" 64 "Dossier de tests introuvable : ab[31mc FAUX" scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=a\tFIN-ISSUE OK\r\n' > .factory.conf
verifier_exact "cs06_.factory.conf avec tabulation : message neutralisé" 64 "Dossier de tests introuvable : a FIN-ISSUE OK" scripts/criteres-sans-test.sh 002-11
rm -f .factory.conf
verifier "cs06_aucune ligne du message ne commence par FIN-ISSUE" 0 "" sh -c '! TESTS_DIR="$1" scripts/criteres-sans-test.sh 002-11 2>&1 | grep -q "^FIN-ISSUE"' sh "$nl_d"

# Affichage de la configuration (CA-16) : les deux clés, et le modèle les documente.
p="$(nouveau_projet)"; cd "$p" || exit 1
verifier_exact "ca16_config-factory affiche TESTS_DIR= (vide par défaut)" 0 "TESTS_DIR=" sh -c 'scripts/config-factory.sh | grep "^TESTS_DIR="'
verifier_exact "ca16_config-factory affiche BASH_TEST_FUNCTIONS=verifier verdict_cas" 0 "BASH_TEST_FUNCTIONS=verifier verdict_cas" sh -c 'scripts/config-factory.sh | grep "^BASH_TEST_FUNCTIONS="'
printf 'TESTS_DIR=factory/scripts/tests\n' > .factory.conf
verifier_exact "ca16_config-factory affiche la valeur réglée de TESTS_DIR" 0 "TESTS_DIR=factory/scripts/tests" sh -c 'scripts/config-factory.sh | grep "^TESTS_DIR="'
verifier_exact "ca16_FACTORY_TESTS_DIR vide l'emporte sur .factory.conf (affichage)" 0 "TESTS_DIR=" sh -c 'FACTORY_TESTS_DIR= scripts/config-factory.sh | grep "^TESTS_DIR="'
rm -f .factory.conf
verifier "ca16_le modèle .factory.conf documente TESTS_DIR" 0 "" grep -Eq '^TESTS_DIR=' "$factory/templates/.factory.conf"
verifier "ca16_le modèle .factory.conf documente BASH_TEST_FUNCTIONS" 0 "" grep -Eq '^BASH_TEST_FUNCTIONS=verifier verdict_cas$' "$factory/templates/.factory.conf"
# PRD 020, issue 020-02, CA-05 : le dossier et les fonctions de test sous leurs nouveaux noms
p="$(nouveau_projet)"; cd "$p" || exit 1; issue_id "$p" 002-11 "En cours" docs/prd/002-m.md "[CA-10, CA-11, CA-12, CA-13, CA-14]" "[]"; mkdir -p dd; printf 'cas "ca13_x" 0 "OK" cmd\n' > dd/t.sh
printf 'TESTS_DIR=dd\nBASH_TEST_FUNCTIONS=cas\n' > .factory.conf
verifier_exact "ca05_TESTS_DIR et BASH_TEST_FUNCTIONS sous leurs nouveaux noms : le test est cherché dans dd/, par la fonction cas, sans avertissement" 1 "$(manque_f CA-13)" scripts/criteres-sans-test.sh 002-11
printf 'TESTS_DIR=dd\n' > .factory.conf
verifier_exact "ca05_BASH_TEST_FUNCTIONS absent : la fonction cas n'est plus reconnue (le défaut verifier verdict_cas s'applique)" 1 "MANQUE 002-11-x.md: 5/5 sans test : CA-10 CA-11 CA-12 CA-13 CA-14" scripts/criteres-sans-test.sh 002-11
rm -f .factory.conf
fi

if section "ce dépôt : dossier de tests bash" \
  .factory.conf factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  factory/scripts/tests scripts/criteres-sans-test.sh; then
cd "$depot" || exit 1
lire_depot "$depot" .factory.conf | grep_entier -x 'TESTS_DIR=factory/scripts/tests' && ok "ca21_.factory.conf règle TESTS_DIR=factory/scripts/tests" || ko "ca21_.factory.conf ne règle pas TESTS_DIR=factory/scripts/tests"
verifier "ca21_criteres-sans-test.sh sur une issue de ce dépôt = OK" 0 "^OK " env -u TESTS_DIR -u FACTORY_TESTS_DIR -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh 002-05
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
