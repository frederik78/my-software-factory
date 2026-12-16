#!/usr/bin/env bash
# Tests de factory/scripts/verify-clean.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "verify-clean.sh : copie temporaire impossible" \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q .; printf 'echo "[INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0"\n' > .factory-verify; git add -A >/dev/null
verifier_exact "verify-clean : dossier temporaire absent, échec net (1) sans rien lancer" 1 "Copie temporaire impossible : dossier temporaire inutilisable ($p/absent)" env TMPDIR="$p/absent" scripts/verify-clean.sh
verifier "verify-clean : sans dossier temporaire, aucun résumé ni VERIFY OK" 1 "^Copie temporaire impossible" env TMPDIR="$p/absent" scripts/verify-clean.sh
verifier_exact "run.sh : relancé depuis lui-même, échec immédiat et clair" 1 "run.sh : déjà en cours dans ce processus ou un ancêtre (relance récursive refusée, voir COMMANDE_VERIFY et .factory-verify)" env FACTORY_TESTS_EN_COURS=1 "$ici/run.sh"
fi

if section "verify-clean.sh" \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
[ -z "${COMMANDE_VERIFY+x}" ] && [ -z "${STUB_CODE+x}" ] && ok "suite isolée de l'environnement appelant : ni COMMANDE_VERIFY ni STUB_CODE hérités" || ko "suite isolée de l'environnement appelant" "COMMANDE_VERIFY=${COMMANDE_VERIFY-<absent>} STUB_CODE=${STUB_CODE-<absent>}"
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT # ces cas relancent le build sur le même commit : sans réutilisation (013-02)
p="$(nouveau_projet)"; cd "$p" || exit 1
git init -q . && printf '.env\ntarget/\n' > .gitignore && echo "SECRET" > .env && echo "x" > fichier.txt
cat > mvnw <<'EOF'
#!/bin/sh
[ -e .env ] && { echo "FUITE: .env copié"; exit 3; }
[ -e fichier.txt ] || { echo "fichier suivi absent"; exit 4; }
echo "[INFO] Tests run: 3, Failures: 0, Errors: 0, Skipped: 0"
echo "BugInstance size is 0"
exit "${STUB_CODE:-0}"
EOF
chmod +x mvnw
export TMPDIR="$racine_tmp/tmp"; mkdir -p "$TMPDIR"
verifier "build vert : résumé chiffré et VERIFY OK" 0 "Tests : Tests run: 3.*" scripts/verify-clean.sh
verifier "un fichier ignoré (.env) n'est pas recopié" 0 "VERIFY OK" scripts/verify-clean.sh
[ -z "$(ls "$TMPDIR")" ] && ok "la copie est supprimée" || ko "la copie est supprimée" "$(ls "$TMPDIR")"
STUB_CODE=1 verifier "build rouge : code propagé et VERIFY ECHEC" 1 "VERIFY ECHEC \(code 1\)" scripts/verify-clean.sh
verifier "argument inconnu = 64" 64 "inconnu" scripts/verify-clean.sh --bad
verifier "--keep conserve la copie" 0 "Copie conservée" scripts/verify-clean.sh --keep
printf 'echo "Ran 7 tests in 0.01s"; exit "${STUB_CODE:-0}"\n' > .factory-verify-stub.sh; echo "sh .factory-verify-stub.sh" > .factory-verify; rm mvnw
git add -A >/dev/null 2>&1
verifier "commande de build lue dans .factory-verify + résumé unittest" 0 "Tests : Ran 7 tests" scripts/verify-clean.sh
# Détection du build, syntaxe shell et arguments supplémentaires
q="$(nouveau_projet)"; cd "$q" || exit 1
git init -q . && echo x > fichier.txt
verifier "aucune commande ni wrapper = 64 avec message" 64 "créez .factory-verify" scripts/verify-clean.sh
printf '#!/bin/sh\necho "gradlew: $*"; echo "Ran 2 tests in 0.1s"\n' > gradlew; chmod +x gradlew
verifier "wrapper ./gradlew détecté" 0 "Tests : Ran 2 tests" scripts/verify-clean.sh
rm gradlew
echo 'echo "$#" > args.txt && cat args.txt && echo "Ran 5 tests in 0s" && : "$@"' > .factory-verify
verifier "syntaxe shell (&&) acceptée, arguments transmis" 0 "Ran 5 tests" scripts/verify-clean.sh -- -a -b
echo 'echo "  ok   un cas"; echo "TESTS OK : 142 vérifications"' > .factory-verify
verifier "résumé de la suite de la factory reconnu (succès)" 0 "^Tests : TESTS OK : 142 vérifications$" scripts/verify-clean.sh
echo 'echo "TESTS EN ECHEC : 2 sur 145"; exit 1' > .factory-verify
verifier "résumé de la suite de la factory reconnu (échec)" 1 "^Tests : TESTS EN ECHEC : 2 sur 145$" scripts/verify-clean.sh
git add -A >/dev/null 2>&1
unset TMPDIR FACTORY_REUSE_SUITE_RESULT
fi
if section "verify-clean.sh : copie propre sans rsync (PRD 035, issue 035-01)" \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
FACTORY_REUSE_SUITE_RESULT=no; export FACTORY_REUSE_SUITE_RESULT
# Un faux rsync en tête de PATH tient lieu de machine sans rsync (conteneur, Git Bash) : il marque son appel et rend 127.
vc35_path="$PATH"; vc35_bin="$(mktemp -d "$racine_tmp/vc35bin.XXXXXX")"; vc35_marque_rsync="$vc35_bin/appele"
printf '#!/bin/sh\n: > "%s"\necho "rsync: command not found" >&2\nexit 127\n' "$vc35_marque_rsync" > "$vc35_bin/rsync"; chmod +x "$vc35_bin/rsync"
PATH="$vc35_bin:$PATH"
vc35_projet() { # vc35_projet <git|sans-git> : projet jetable (on s'y place), build vert
  garde_git vc35_projet || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  [ "$1" = sans-git ] || git init -q .
  printf "echo 'TESTS OK : 1 vérifications'\n" > .factory-verify
}
vc35_copier() { # vc35_copier : verify-clean.sh --keep ; $vc35_sortie, $vc35_code, $vc35_src (la copie)
  mkdir -p "$p.tmp"; vc35_sortie="$(TMPDIR="$p.tmp" scripts/verify-clean.sh --keep 2>&1)"; vc35_code=$?
  vc35_src="$(printf '%s\n' "$vc35_sortie" | sed -n 's/^Copie conservée : //p')/src"
}
vc35_liste() { (cd "$vc35_src" 2>/dev/null && find . -mindepth 1 \( -path ./factory -o -path ./scripts \) -prune -o -print | LC_ALL=C sort | tr '\n' ' '); } # hors factory/ et scripts/ du projet jetable
vc35_lien() { [ -L "$vc35_src/$1" ] && readlink "$vc35_src/$1" || echo "pas un lien"; }
vc35_fuites() { find "$vc35_src" -type f -exec grep -l SECRET_ESSAI {} + 2>/dev/null; } # fichiers ordinaires de la copie contenant le secret (aucun lien suivi)

# CA-01 : dépôt Git.
vc35_projet git; echo SECRET > "$p.dehors"
printf 'secret.txt\n.env\n' > .gitignore; echo suivi > suivi.txt; echo avant > modifie.txt; echo efface > efface.txt
mkdir dossier; printf 'a\000b\r\nsans fin' > dossier/binaire; printf '#!/bin/sh\n' > outil.sh; chmod +x outil.sh
ln -s suivi.txt lien-relatif; ln -s "$p.dehors" lien-dehors; commit_tout
echo apres > modifie.txt; rm efface.txt; echo nouveau > nouveau.txt; echo ignore > secret.txt; echo CLE=1 > .env
vc35_copier
gr_egal "ca01_copie faite sans rsync : VERIFY OK" "0 oui" "$vc35_code $(printf '%s\n' "$vc35_sortie" | grep -qx 'VERIFY OK' && echo oui)"
gr_egal "ca01_la copie contient les suivis et les non suivis non ignorés, rien d'autre" "./.factory-verify ./.gitignore ./dossier ./dossier/binaire ./lien-dehors ./lien-relatif ./modifie.txt ./nouveau.txt ./outil.sh ./suivi.txt " "$(vc35_liste)"
gr_egal "ca01_les deux liens restent des liens, cible inchangée" "suivi.txt $p.dehors" "$(vc35_lien lien-relatif) $(vc35_lien lien-dehors)"
verifier "ca01_le script garde son droit d'exécution" 0 "" test -x "$vc35_src/outil.sh"
verifier "ca01_contenu binaire identique octet pour octet" 0 "" cmp dossier/binaire "$vc35_src/dossier/binaire"
verifier "ca01_contenu modifié non commité identique" 0 "" cmp modifie.txt "$vc35_src/modifie.txt"

# CA-02 : hors dépôt Git, la liste d'exclusions.
vc35_projet sans-git
mkdir -p target .git data .vscode .idea sous/target sous/.git sous/data
for f in target/x .git/x data/x .vscode/x .idea/x sous/target/x sous/.git/x sous/data/x .env .env.local a.pem b.key .DS_Store sous/.env sous/c.pem sous/d.key sous/.DS_Store; do echo exclu > "$f"; done
mkdir ordinaires; echo o > ordinaires/target; echo o > ordinaires/data; echo o > sous/f.txt; echo o > .envrc; ln -s sous/f.txt lien
vc35_copier
gr_egal "ca02_hors dépôt Git : VERIFY OK" "0" "$vc35_code"
gr_egal "ca02_seuls les fichiers ordinaires sont copiés (un fichier nommé target ou data en est un)" "./.envrc ./.factory-verify ./docs ./docs/issues ./lien ./ordinaires ./ordinaires/data ./ordinaires/target ./sous ./sous/f.txt ./src ./src/test " "$(vc35_liste)"
gr_egal "ca02_le lien reste un lien" "sous/f.txt" "$(vc35_lien lien)"

# CA-05 : noms hostiles, avec et sans Git.
vc35_noms=('a b' '-x' '-C' '$(touch marque)' '`touch marque`' 'x\y' 'x\ny' $'deux\nlignes' ' espaces autour ' '*' '@a')
for vc35_mode in git sans-git; do
  vc35_projet "$vc35_mode"; mkdir -- -d
  for n in "${vc35_noms[@]}"; do printf '%s' "$n" > "./$n"; printf '%s' "$n" > "./-d/$n"; done
  vc35_copier; vc35_absents=""
  for n in "${vc35_noms[@]}"; do cmp -s "./$n" "$vc35_src/$n" && cmp -s "./-d/$n" "$vc35_src/-d/$n" || vc35_absents="$vc35_absents[$n]"; done
  gr_egal "ca05_noms hostiles copiés sous leur nom exact ($vc35_mode)" "0 " "$vc35_code $vc35_absents"
  gr_egal "ca05_aucun nom n'est évalué : pas de fichier marque ($vc35_mode)" "" "$(find "$p" "$p.tmp" -name marque)"
done

# CS-01 : aucun secret dans la copie, aucun lien suivi.
for vc35_mode in git sans-git; do
  vc35_projet "$vc35_mode"; mkdir -p "$p.dehors"; echo SECRET_ESSAI > "$p.dehors/secret"; echo SECRET_ESSAI > "$p.dehors/f"
  echo SECRET_ESSAI > .env; echo SECRET_ESSAI > cle.key; ln -s "$p.dehors/secret" lien-secret
  if [ "$vc35_mode" = git ]; then printf 'secret.txt\n.env\ncle.key\n' > .gitignore; echo SECRET_ESSAI > secret.txt; fi
  chmod 000 "$p.dehors/secret" # une lecture de la cible ferait échouer la copie (sauf sous root : la recherche du secret reste)
  vc35_copier; chmod 600 "$p.dehors/secret"
  gr_egal "cs01_aucun SECRET_ESSAI dans la copie ($vc35_mode)" "0 " "$vc35_code $(vc35_fuites)"
  gr_egal "cs01_le lien est copié comme lien, cible textuelle inchangée ($vc35_mode)" "$p.dehors/secret" "$(vc35_lien lien-secret)"
done
# Un dossier suivi remplacé par un lien : ses anciens fichiers ne sont pas lus à travers lui.
vc35_projet git; mkdir -p "$p.dehors"; echo SECRET_ESSAI > "$p.dehors/f"; mkdir -p d/e; echo x > d/f; echo x > d/e/g; commit_tout
mkdir "$p.dehors/e"; echo SECRET_ESSAI > "$p.dehors/e/g"; rm -rf d; ln -s "$p.dehors" d
vc35_copier
gr_egal "cs01_dossier suivi remplacé par un lien : le lien seul, aucun fichier extérieur" "0 $p.dehors " "$vc35_code $(vc35_lien d) $(vc35_fuites)"
gr_egal "cs01_dossier suivi remplacé par un lien : rien écrit hors de la copie" "SECRET_ESSAI SECRET_ESSAI" "$(cat "$p.dehors/f") $(cat "$p.dehors/e/g")"

# CA-04 : copie en échec = échec fermé (avec la réutilisation active : rien n'est gardé).
unset FACTORY_REUSE_SUITE_RESULT
vc35_echec() { # vc35_echec <description> [VAR=valeur...] : message exact, code 1, build non lancé, aucun résultat gardé, copie supprimée
  local sortie code; mkdir -p "$p.tmp"
  sortie="$(env TMPDIR="$p.tmp" "${@:2}" scripts/verify-clean.sh 2>&1)"; code=$?
  gr_egal "ca04_$1 : « Copie temporaire impossible » seul, code 1" "1 Copie temporaire impossible : la copie des fichiers a échoué" "$code $sortie"
  gr_egal "ca04_$1 : build non lancé, aucun résultat gardé, copie supprimée" "0  " "$(gr_builds) $(find "$p/.git" -name '*.result' 2>/dev/null) $(ls "$p.tmp")"
}
vc35_faux() { # vc35_faux <outil> <script sh> : un dossier à placer en tête de PATH, dans $vc35_d
  vc35_d="$(mktemp -d "$racine_tmp/vc35faux.XXXXXX")"; printf '#!/bin/sh\n%s\n' "$2" > "$vc35_d/$1"; chmod +x "$vc35_d/$1"
}
gr_projet; vc35_faux tar 'exit 1'; vc35_echec "outil de copie en échec" "PATH=$vc35_d:$PATH"
vc35_faux tar 'exit 127'; vc35_echec "outil de copie absent (127)" "PATH=$vc35_d:$PATH"
vc35_faux tar "for a; do case \"\$a\" in -x*) cat >/dev/null; echo 'No space left on device' >&2; exit 2 ;; esac; done; exec $(command -v tar) \"\$@\""
vc35_echec "dossier temporaire plein à l'extraction" "PATH=$vc35_d:$PATH"
vc35_faux git "for a; do [ \"\$a\" != -z ] || exit 128; done; exec $(command -v git) \"\$@\""
vc35_echec "liste des fichiers impossible (git en échec)" "PATH=$vc35_d:$PATH"
# Disque plein pendant l'écriture de la liste (fichiers limités à 4096 octets) : 200 noms de 64 octets avec le NUL, la coupure tombe entre deux noms ; le dernier chemin lu
# est un fichier suivi puis supprimé, la boucle finirait donc à 0 et la liste tronquée passerait pour complète.
gr_projet; for n in $(seq 1 200); do : > "n$(printf '%062d' "$n")"; done; : > zzz; git add zzz; rm zzz
vc35_echec "disque plein pendant l'écriture de la liste" bash -c 'trap "" XFSZ; ulimit -f 4; exec "$@"' limite
gr_projet
if [ "$(id -u)" -ne 0 ]; then # sous root, aucun fichier n'est illisible
  chmod 000 fichier.txt; vc35_echec "fichier suivi illisible"; chmod 644 fichier.txt
  mkdir ferme; echo x > ferme/f; commit_tout; chmod 000 ferme; vc35_echec "dossier suivi illisible"; chmod 755 ferme
  mkdir ignore; echo x > ignore/suivi; echo 'ignore/' > .gitignore; git add -f ignore/suivi; commit_tout; chmod 000 ignore; vc35_echec "fichier suivi dans un dossier ignoré et fermé (git ne dit rien)"; chmod 755 ignore
  mkdir cache; echo x > cache/nouveau; chmod 000 cache; vc35_echec "dossier non suivi illisible"; chmod 755 cache
  vc35_projet sans-git; gr_cpt="$p.compteur"; : > "$gr_cpt"; mkdir cache; echo x > cache/f; chmod 000 cache; vc35_echec "hors dépôt Git, dossier illisible"; chmod 755 cache
fi

# CA-03 : les cas existants, sans rsync : sorties et codes d'avant.
gr_projet; gr_commande "echo 'TESTS OK : 5 vérifications'"
verifier_exact "ca03_build vert sans rsync" 0 "Tests : TESTS OK : 5 vérifications
VERIFY OK" scripts/verify-clean.sh
verifier "ca03_résultat gardé réutilisé" 0 "^Résultat réutilisé : commit " scripts/verify-clean.sh
verifier "ca03_--keep conserve la copie" 0 "^Copie conservée : " env TMPDIR="$racine_tmp" scripts/verify-clean.sh --keep
gr_commande "echo 'TESTS EN ECHEC : 1 sur 2'; exit 1"
verifier_exact "ca03_build rouge sans rsync : journal, bloc des tests en échec, code propagé" 1 "$b12_fin
TESTS EN ECHEC : 1 sur 2
$b12_entete_illisible
Tests : TESTS EN ECHEC : 1 sur 2
VERIFY ECHEC (code 1)" scripts/verify-clean.sh
rm .factory-verify; printf '#!/bin/sh\necho "Ran 2 tests in 0.1s"\n' > gradlew; chmod +x gradlew
verifier_exact "ca03_wrapper ./gradlew sans rsync" 0 "Tests : Ran 2 tests
VERIFY OK" scripts/verify-clean.sh
verifier "ca03_rsync n'est jamais appelé" 0 "" test ! -e "$vc35_marque_rsync"
PATH="$vc35_path"; unset FACTORY_REUSE_SUITE_RESULT
fi

if section "verify-clean.sh : résultat gardé" \
  factory/scripts/verify-clean.sh factory/scripts/lib-config.sh scripts/verify-clean.sh; then
unset FACTORY_REUSE_SUITE_RESULT
DATE_ISO='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z'
gr_projet; court="$(git rev-parse --short HEAD)"
s1="$(scripts/verify-clean.sh 2>&1)"; c1=$?; s2="$(scripts/verify-clean.sh 2>&1)"; c2=$?; s3="$(scripts/verify-clean.sh 2>&1)"; c3=$?
gr_egal "ca08_trois lancements sur le même commit : le build tourne une fois" "1" "$(gr_builds)"
gr_egal "ca08_première sortie : résumé, puis VERIFY OK, code 0" "0 Tests : TESTS OK : 5 vérifications
VERIFY OK" "$c1 $s1"
gr_reutilise() { # gr_reutilise <numéro> <sortie> <code> : la sortie reprend la première, précédée de la ligne de réutilisation
  printf '%s\n' "$2" | head -1 | grep -Eq "^Résultat réutilisé : commit $court, vérifié le $DATE_ISO\$" && ok "ca08_sortie $1 : « Résultat réutilisé : commit <court>, vérifié le <date> » en tête" || ko "ca08_sortie $1 : ligne de réutilisation" "$2"
  gr_egal "ca08_sortie $1 : mêmes lignes Tests et VERIFY OK que la première, code 0" "0 $s1" "$3 $(printf '%s\n' "$2" | sed 1d)"
}
gr_reutilise 2 "$s2" "$c2"; gr_reutilise 3 "$s3" "$c3"
# CA-10 : tout ce qui change le contexte relance le build.
gr_rebuild() { # gr_rebuild <description> <commande...> : le build tourne une fois de plus, code 0
  local avant sortie code; avant="$(gr_builds)"; sortie="$("${@:2}" 2>&1)"; code=$?
  if [ "$code" -eq 0 ] && [ "$(gr_builds)" -eq $((avant + 1)) ]; then ok "$1"; else ko "$1" "code $code, builds $avant -> $(gr_builds) ; sortie : $(printf '%s' "$sortie" | head -3 | tr '\n' '|')"; fi
}
gr_projet; gr_amorcer
avant="$(gr_builds)"; scripts/verify-clean.sh >/dev/null 2>&1; gr_egal "ca10_référence : un résultat gardé valide est réutilisé" "$avant" "$(gr_builds)"
mkdir -p "$p.tmp"
gr_rebuild "ca10_--keep" env TMPDIR="$p.tmp" scripts/verify-clean.sh --keep; /bin/rm -rf "$p.tmp"; mkdir -p "$p.tmp"; gr_amorcer
gr_rebuild "ca10_--sans-reutilisation" scripts/verify-clean.sh --sans-reutilisation
gr_rebuild "ca10_REUSE_SUITE_RESULT=no" env FACTORY_REUSE_SUITE_RESULT=no scripts/verify-clean.sh
gr_rebuild "ca10_REUSE_SUITE_RESULT invalide" env FACTORY_REUSE_SUITE_RESULT=jeton-hostile scripts/verify-clean.sh
av_err="$(env FACTORY_REUSE_SUITE_RESULT=jeton-hostile scripts/verify-clean.sh 2>&1 >/dev/null)"
gr_egal "ca10_valeur invalide : avertissement sur la sortie d'erreur, sans la valeur" "REUSE_SUITE_RESULT invalide : yes ou no attendu, réutilisation désactivée." "$av_err"
gr_amorcer; gr_rebuild "ca10_arguments après -- différents" scripts/verify-clean.sh -- -Dx=1
gr_amorcer; gr_rebuild "ca10_COMMANDE_VERIFY différente" env COMMANDE_VERIFY="echo x >> '$gr_cpt'; echo 'TESTS OK : 7 vérifications'" scripts/verify-clean.sh
gr_amorcer; printf 'y\n' >> fichier.txt; gr_rebuild "ca10_fichier suivi modifié" scripts/verify-clean.sh; printf 'x\n' > fichier.txt
touch nouveau.txt; gr_rebuild "ca10_fichier non suivi non ignoré" scripts/verify-clean.sh; /bin/rm -f nouveau.txt
git update-index --skip-worktree fichier.txt; gr_rebuild "ca10_fichier marqué skip-worktree" scripts/verify-clean.sh; git update-index --no-skip-worktree fichier.txt
commit_tout; gr_rebuild "ca10_autre commit" scripts/verify-clean.sh
commit_tout; printf 'y\n' >> fichier.txt; gr_rebuild "ca10_arbre sale au départ : build" scripts/verify-clean.sh
[ ! -e "$(gr_fichier)" ] && ok "ca10_arbre sale au départ : aucun résultat écrit" || ko "ca10_arbre sale au départ : aucun résultat écrit" "$(gr_fichier) existe"
printf 'x\n' > fichier.txt
# CA-11 : seul un succès sur un arbre propre est gardé.
gr_projet; gr_commande "echo x >> '$gr_cpt'; exit 3"
scripts/verify-clean.sh >/dev/null 2>&1; scripts/verify-clean.sh >/dev/null 2>&1
gr_egal "ca11_build en échec : relancé à chaque fois, rien gardé" "2 absent" "$(gr_builds) $([ -e "$(gr_fichier)" ] && echo présent || echo absent)"
gr_commande "echo x >> '$gr_cpt'; echo y >> '$p/fichier.txt'; echo 'TESTS OK : 5 vérifications'"
: > "$gr_cpt"; scripts/verify-clean.sh >/dev/null 2>&1; printf 'x\n' > fichier.txt
gr_egal "ca11_build qui modifie un fichier suivi : rien gardé" "absent" "$([ -e "$(gr_fichier)" ] && echo présent || echo absent)"
scripts/verify-clean.sh >/dev/null 2>&1; printf 'x\n' > fichier.txt; gr_egal "ca11_relancé : le build retourne" "2" "$(gr_builds)"; : > "$gr_cpt"
gr_commande "echo x >> '$gr_cpt'; [ -e '$p.marque' ] || { : > '$p.marque'; git -C '$p' -c user.name=t -c user.email=t@t commit -q --allow-empty -m pendant; }; echo 'TESTS OK : 5 vérifications'"
ancien="$(git rev-parse HEAD)"; : > "$gr_cpt"; scripts/verify-clean.sh >/dev/null 2>&1
gr_egal "ca11_build qui crée un commit : rien gardé pour l'ancien commit" "absent" "$([ -e "$p/.git/factory-verify-results/$ancien.result" ] && echo présent || echo absent)"
scripts/verify-clean.sh >/dev/null 2>&1; scripts/verify-clean.sh >/dev/null 2>&1
gr_egal "ca11_succès ensuite sur arbre propre : gardé, puis réutilisé (2 builds en tout)" "2 présent" "$(gr_builds) $([ -e "$(gr_fichier)" ] && echo présent || echo absent)"
gr_commande "echo x >> '$gr_cpt'; echo 'Ran 3 tests in 0.1s'; echo OK"; : > "$gr_cpt"
scripts/verify-clean.sh >/dev/null 2>&1; s="$(scripts/verify-clean.sh 2>&1)"
gr_egal "ca11_une autre commande que la suite de la factory est gardée aussi" "1 Résultat réutilisé" "$(gr_builds) $(printf '%s' "$s" | head -1 | sed -n '1s/^\(Résultat réutilisé\) :.*/\1/p')"
# CA-12 : deux worktrees du même dépôt.
gr_projet; gr_commande "echo x >> '$gr_cpt'; find . -name '*.result' | grep -q . && exit 9; echo 'TESTS OK : 5 vérifications'"
gd_ worktree add -q --detach "$p.wt" HEAD
scripts/verify-clean.sh >/dev/null 2>&1; premier="$(gr_builds)"
second="$(cd "$p.wt" && scripts/verify-clean.sh 2>&1)"; code=$?
gr_egal "ca12_le second worktree réutilise le résultat du premier" "1 $premier 0 Résultat réutilisé" "1 $(gr_builds) $code $(printf '%s' "$second" | head -1 | sed -n '1s/^\(Résultat réutilisé\) :.*/\1/p')"
gr_egal "ca12_arbre propre dans le premier worktree" "" "$(git status --porcelain --untracked-files=normal)"
gr_egal "ca12_arbre propre dans le second worktree" "" "$(cd "$p.wt" && git status --porcelain --untracked-files=normal)"
gr_egal "ca12_aucun fichier de résultat dans l'arbre ni dans la copie (le build échoue s'il en voit un)" "" "$(find "$p" "$p.wt" -path "$p/.git" -prune -o -name '*.result' -print)"
# CS-03 : un résultat gardé altéré est ignoré, pour une raison du catalogue.
gr_projet; gr_amorcer; gr_f="$(gr_fichier)"
if [ -f "$gr_f" ]; then cp -p "$gr_f" "$p.orig"
gr_variante() { # gr_variante <description> <raison attendue> <fonction qui altère $gr_f>
  local avant sortie code
  /bin/rm -f "$gr_f"; cp -p "$p.orig" "$gr_f"; "$3"; avant="$(gr_builds)"; sortie="$(scripts/verify-clean.sh 2>&1)"; code=$?
  gr_egal "$1" "0 $((avant + 1)) Résultat gardé ignoré : $2" "$code $(gr_builds) $(printf '%s\n' "$sortie" | head -1)"
}
alterer_tests() { sed 's/^Tests : .*/Tests : TESTS OK : 999 vérifications/' "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_sha() { sed "s/^commit .*/commit $(printf 'a%.0s' $(seq 1 40))/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_arbre() { sed "s/^tree .*/tree $(printf 'b%.0s' $(seq 1 40))/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_controle() { sed "s/^controle .*/controle $(printf 'c%.0s' $(seq 1 64))/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_arbre_recalcule() { alterer_arbre; gr_recontrole "$gr_f"; }
alterer_sha_recalcule() { alterer_sha; gr_recontrole "$gr_f"; }
alterer_commande_recalculee() { sed "s/^commande .*/commande $(printf 'd%.0s' $(seq 1 64))/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f"; gr_recontrole "$gr_f"; }
alterer_lien() { /bin/rm -f "$gr_f"; ln -s "$p.orig" "$gr_f"; }
alterer_groupe() { chmod 660 "$gr_f"; }
alterer_taille() { head -c $((4097 - $(wc -c < "$gr_f" | tr -d ' '))) /dev/zero | tr '\0' 'x' >> "$gr_f"; }
alterer_limite() { head -c $((4096 - $(wc -c < "$gr_f" | tr -d ' '))) /dev/zero | tr '\0' 'x' >> "$gr_f"; }
alterer_esc() { sed "s/^Tests : /Tests : $(printf '\033')/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_c1() { sed "s/^Tests : /Tests : $(printf '\302\205')/" "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
alterer_double() { awk '{ print } /^VERIFY OK$/ { print }' "$gr_f" > "$gr_f.n" && mv "$gr_f.n" "$gr_f" && chmod 600 "$gr_f"; }
gr_variante "cs03_ligne Tests modifiée" "empreinte invalide" alterer_tests
gr_variante "cs03_SHA modifié" "empreinte invalide" alterer_sha
gr_variante "cs03_empreinte d'arbre modifiée" "empreinte invalide" alterer_arbre
gr_variante "cs03_empreinte de contrôle modifiée" "empreinte invalide" alterer_controle
gr_variante "cs03_empreinte d'arbre modifiée, contrôle recalculé" "arbre modifié" alterer_arbre_recalcule
gr_variante "cs03_SHA modifié, contrôle recalculé" "autre commit" alterer_sha_recalcule
gr_variante "cs03_empreinte de commande modifiée, contrôle recalculé" "commande ou arguments différents" alterer_commande_recalculee
gr_variante "cs03_lien symbolique" "fichier non sûr" alterer_lien
gr_variante "cs03_inscriptible par le groupe" "fichier non sûr" alterer_groupe
gr_variante "cs03_4 Kio + 1 octet" "fichier non sûr" alterer_taille
gr_variante "cs03_4 Kio pile : la taille n'est pas en cause, le format l'est" "format invalide" alterer_limite
gr_variante "cs03_caractère ESC" "format invalide" alterer_esc
gr_variante "cs03_caractère C1" "format invalide" alterer_c1
gr_variante "cs03_seconde ligne VERIFY OK" "format invalide" alterer_double
cp -p "$gr_f" "$p.autre"; commit_tout; gr_f="$(gr_fichier)"; cp -p "$p.autre" "$gr_f"; avant="$(gr_builds)"; sortie="$(scripts/verify-clean.sh 2>&1)"
gr_egal "cs03_résultat d'un autre commit renommé" "$((avant + 1)) Résultat gardé ignoré : autre commit" "$(gr_builds) $(printf '%s\n' "$sortie" | head -1)"
else ko "cs03_préalable : un résultat gardé valide existe pour le commit" "$gr_f absent"; fi
# CS-06 : le résultat gardé ne contient ni texte de commande, ni argument.
gr_projet; env COMMANDE_VERIFY="echo x >> '$gr_cpt'; echo 'TESTS OK : 5 vérifications'; : jeton-factice-123" scripts/verify-clean.sh -- --token=jeton-factice-123 >/dev/null 2>&1
gr_f="$(gr_fichier)"
[ -f "$gr_f" ] && ! grep -qF -e jeton-factice-123 -e "$p" -e "echo x" "$gr_f" && ok "cs06_le résultat existe et ne contient ni jeton, ni commande, ni chemin du poste" || ko "cs06_contenu du résultat" "$(cat "$gr_f" 2>&1)"
[ -n "$(find "$gr_f" -maxdepth 0 -perm 600 -type f 2>/dev/null)" ] && ok "cs06_fichier en 600" || ko "cs06_fichier en 600" "$(ls -ld "$gr_f")"
[ -n "$(find "$(dirname "$gr_f")" -maxdepth 0 -perm 700 -type d 2>/dev/null)" ] && ok "cs06_dossier en 700" || ko "cs06_dossier en 700" "$(ls -ld "$(dirname "$gr_f")")"
gr_egal "cs06_hors de l'arbre de travail : arbre propre" "" "$(git status --porcelain --untracked-files=normal)"
# Commande de build : jamais lue dans un fichier que la copie n'a pas (ignoré par Git), comme avant 013-02.
gr_projet; printf '.factory-verify\n' > .gitignore; git rm -q --cached .factory-verify; commit_tout
sortie="$(scripts/verify-clean.sh 2>&1)"; code=$?
gr_egal "ca08_.factory-verify ignoré par Git : aucune commande (64), rien exécuté ni gardé" "64 0 absent" "$code $(gr_builds) $([ -e "$(gr_fichier)" ] && echo présent || echo absent)"
printf '%s' "$sortie" | grep -q '^Aucune commande de vérification' && ok "ca08_.factory-verify ignoré : message « Aucune commande de vérification »" || ko "ca08_.factory-verify ignoré : message" "$sortie"
# Un résumé trop long pour le résultat gardé n'est pas gardé en silence.
gr_projet; long="$(printf 'a%.0s' $(seq 1 60))"
gr_commande "echo x >> '$gr_cpt'; echo 'Tests: 1 ${long}b, 1 ${long}c, 1 ${long}d, 1 ${long}e, 2 total'"
sortie="$(scripts/verify-clean.sh 2>&1)"; code=$?
gr_egal "ca11_résumé Tests de plus de 200 octets : build vert, rien gardé, dit pourquoi" "0 absent Résultat non gardé : ligne Tests trop longue" "$code $([ -e "$(gr_fichier)" ] && echo présent || echo absent) $(printf '%s\n' "$sortie" | grep '^Résultat non gardé')"
unset TMPDIR
fi
if section "verify-clean.sh : bloc des tests en échec de la suite de la factory (PRD 012, issue 012-02)" \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
# CA-04 : journal avec récapitulatif de 3 échecs puis résumé, code 1 : fin du journal, bloc, « Tests : », « VERIFY ECHEC (code 1) », dans cet ordre
b12_j1='compilation faite
  ok   a
  ECHEC t1
        raison un
  ECHEC t2
        raison deux
  ECHEC t3
        raison trois

Récapitulatif des échecs (3) :
  - t1 : raison un
  - t2 : raison deux
  - t3 : raison trois
TESTS EN ECHEC : 3 sur 10'
b12_projet 1; printf '%s\n' "$b12_j1" | b12_journal
verifier_exact "ca04_bloc_apres_la_fin_du_journal_et_avant_Tests : en-tête (3), 3 lignes ECHEC dans l'ordre, Tests : et VERIFY ECHEC (code 1) en dernière ligne, code 1" 1 "$b12_fin
$b12_j1
--- Tests en échec de la suite de la factory (3) ---
ECHEC t1 : raison un
ECHEC t2 : raison deux
ECHEC t3 : raison trois
Tests : TESTS EN ECHEC : 3 sur 10
VERIFY ECHEC (code 1)" b12_lancer
b12_projet 0; printf '%s\n' "$b12_j1" | b12_journal
verifier_exact "ca04_code_du_build_hors_condition : le même journal avec un build en code 0 : bloc écrit, sans fin du journal, VERIFY OK, code 0" 0 "--- Tests en échec de la suite de la factory (3) ---
ECHEC t1 : raison un
ECHEC t2 : raison deux
ECHEC t3 : raison trois
Tests : TESTS EN ECHEC : 3 sur 10
VERIFY OK" b12_lancer

# CA-05 : 25 échecs : les 20 premiers dans l'ordre, puis le reste compté ; 20 pile : rien en plus ; 21 : un test non recopié
b12_recap() { # b12_recap <n> : le récapitulatif de n échecs (e01 : r01, e02 : r02…) et le résumé qui le suit
  printf 'Récapitulatif des échecs (%s) :\n' "$1"; awk -v n="$1" 'BEGIN { for (i = 1; i <= n; i++) printf "  - e%02d : r%02d\n", i, i }'; printf 'TESTS EN ECHEC : %s sur %s\n' "$1" "$(($1 + 5))"
}
b12_vingt() { awk 'BEGIN { for (i = 1; i <= 20; i++) printf "ECHEC e%02d : r%02d\n", i, i }'; } # les lignes ECHEC attendues des 20 premiers échecs
b12_projet 1; b12_recap 25 | b12_journal
verifier_exact "ca05_vingt_cinq_echecs : en-tête (25), les 20 premiers dans l'ordre, puis « … et 5 autre(s) test(s) en échec non recopié(s) »" 0 "--- Tests en échec de la suite de la factory (25) ---
$(b12_vingt)
… et 5 autre(s) test(s) en échec non recopié(s)" b12_bloc
b12_projet 1; b12_recap 20 | b12_journal
verifier_exact "ca05_borne_a_vingt : 20 échecs exactement, tous recopiés, aucune ligne « … et »" 0 "--- Tests en échec de la suite de la factory (20) ---
$(b12_vingt)" b12_bloc
b12_projet 1; b12_recap 21 | b12_journal
verifier_exact "ca05_borne_a_vingt_et_un : 21 échecs, les 20 premiers, puis « … et 1 autre(s) test(s) en échec non recopié(s) »" 0 "--- Tests en échec de la suite de la factory (21) ---
$(b12_vingt)
… et 1 autre(s) test(s) en échec non recopié(s)" b12_bloc

# CA-06 : récapitulatif absent, de nombre différent du résumé, séparé du résumé ou interrompu : l'en-tête « illisible » seul, « Tests : » et code du build inchangés
b12_illisible() { # b12_illisible <description> <journal> : le journal finit par « TESTS EN ECHEC : 2 sur 145 » ; le bloc est l'en-tête illisible seul
  b12_projet 1; printf '%s' "$2" | b12_journal
  verifier_exact "ca06_$1" 0 "$b12_entete_illisible
Tests : TESTS EN ECHEC : 2 sur 145" b12_bloc_et_resume
}
b12_illisible "journal sans récapitulatif (cas existant) : en-tête illisible seul" $'TESTS EN ECHEC : 2 sur 145\n'
b12_illisible "récapitulatif annonçant 3 échecs pour un résumé de 2 : illisible" $'Récapitulatif des échecs (3) :\n  - a : 1\n  - b : 2\n  - c : 3\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "récapitulatif annoncé 2 avec 3 lignes : illisible" $'Récapitulatif des échecs (2) :\n  - a : 1\n  - b : 2\n  - c : 3\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "récapitulatif annoncé 2 avec 1 seule ligne : illisible" $'Récapitulatif des échecs (2) :\n  - a : 1\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "récapitulatif séparé du résumé par une autre ligne : illisible" $'Récapitulatif des échecs (2) :\n  - a : 1\n  - b : 2\nune ligne intercalée\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "ligne intercalée dans le récapitulatif : illisible" $'Récapitulatif des échecs (2) :\n  - a : 1\nune ligne intercalée\n  - b : 2\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "ligne vide entre le récapitulatif et le résumé : illisible" $'Récapitulatif des échecs (2) :\n  - a : 1\n  - b : 2\n\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "nombre écrit 02 pour un résumé de 2 : illisible (comparaison stricte)" $'Récapitulatif des échecs (02) :\n  - a : 1\n  - b : 2\nTESTS EN ECHEC : 2 sur 145\n'
b12_illisible "lignes « - » sans en-tête : illisible" $'  - a : 1\n  - b : 2\nTESTS EN ECHEC : 2 sur 145\n'
b12_projet 1; printf 'TESTS EN ECHEC : 2 sur 145\n' | b12_journal
verifier_exact "ca06_lignes_inchangees : fin du journal brute, bloc illisible, « Tests : » et « VERIFY ECHEC (code 1) » en dernière ligne, code 1" 1 "$b12_fin
TESTS EN ECHEC : 2 sur 145
$b12_entete_illisible
Tests : TESTS EN ECHEC : 2 sur 145
VERIFY ECHEC (code 1)" b12_lancer

# CA-07 : deux exécutions de la suite dans le journal : seul le récapitulatif du dernier résumé compte
b12_projet 1; printf 'Récapitulatif des échecs (2) :\n  - a1 : x1\n  - a2 : x2\nTESTS EN ECHEC : 2 sur 5\nRécapitulatif des échecs (1) :\n  - b1 : y1\nTESTS EN ECHEC : 1 sur 4\n' | b12_journal
verifier_exact "ca07_deux_executions : le bloc ne reprend que le récapitulatif du dernier résumé (1 échec, b1)" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC b1 : y1" b12_bloc
b12_projet 1; printf 'Récapitulatif des échecs (2) :\n  - a1 : x1\n  - a2 : x2\nTESTS EN ECHEC : 2 sur 5\nTESTS EN ECHEC : 1 sur 4\n' | b12_journal
verifier_exact "ca07_dernier_resume_sans_recapitulatif : le premier récapitulatif ne sert pas au dernier résumé : illisible" 0 "$b12_entete_illisible
Tests : TESTS EN ECHEC : 1 sur 4" b12_bloc_et_resume
b12_projet 1; printf 'Récapitulatif des échecs (2) :\n  - a1 : x1\n  - a2 : x2\nTESTS EN ECHEC : 2 sur 5\nTESTS OK : 4 vérifications\n' | b12_journal
verifier_exact "ca07_dernier_resume_en_succes : pas de bloc, « Tests : TESTS OK : 4 vérifications »" 1 "$b12_fin
Récapitulatif des échecs (2) :
  - a1 : x1
  - a2 : x2
TESTS EN ECHEC : 2 sur 5
TESTS OK : 4 vérifications
Tests : TESTS OK : 4 vérifications
VERIFY ECHEC (code 1)" b12_lancer

# CA-08 : les autres outils de test et la suite sans échec : sortie et code inchangés, aucun bloc
b12_inchange() { # b12_inchange <description> <code du build> <ligne « Tests : » attendue> <journal> : sortie exacte = fin du journal (code non nul), Tests, VERIFY
  local d="$1" c="$2" t="$3" j="${4%$'\n'}" attendu
  b12_projet "$c"; printf '%s\n' "$j" | b12_journal
  if [ "$c" -eq 0 ]; then attendu="Tests : $t
VERIFY OK"; else attendu="$b12_fin
$j
Tests : $t
VERIFY ECHEC (code $c)"; fi
  verifier_exact "ca08_$d" "$c" "$attendu" b12_lancer
}
b12_inchange "suite de la factory sans échec : sortie inchangée, aucun bloc" 0 "TESTS OK : 3 vérifications" $'  ok   a\n\nTESTS OK : 3 vérifications\n'
b12_inchange "Maven en succès" 0 "Tests run: 5, Failures: 0, Errors: 0, Skipped: 0" $'[INFO] Tests run: 5, Failures: 0, Errors: 0, Skipped: 0\n'
b12_inchange "Maven en échec" 1 "Tests run: 5, Failures: 2, Errors: 0, Skipped: 1" $'[ERROR] Tests run: 5, Failures: 2, Errors: 0, Skipped: 1\n'
b12_inchange "unittest en succès" 0 "Ran 7 tests ; OK" $'Ran 7 tests in 0.01s\n\nOK\n'
b12_inchange "unittest en échec" 1 "Ran 7 tests ; FAILED (failures=2, errors=0, skipped=0)" $'Ran 7 tests in 0.01s\n\nFAILED (failures=2)\n'
b12_inchange "pytest en échec" 1 "=== 1 failed, 2 passed in 0.12s ===" $'=== 1 failed, 2 passed in 0.12s ===\n'
b12_inchange "jest en échec" 1 "Tests: 1 failed, 2 passed, 3 total" $'Tests:       1 failed, 2 passed, 3 total\n'
b12_inchange "node:test en échec" 1 "node:test tests 3, pass 2, fail 1, cancelled 0, skipped 0, todo 0" $'# tests 3\n# pass 2\n# fail 1\n'
b12_inchange "plusieurs types de résumé dont la suite en échec : aucun bloc" 1 "plusieurs types de résumé (Maven, suite de la factory)" $'[INFO] Tests run: 5, Failures: 0, Errors: 0, Skipped: 0\nRécapitulatif des échecs (1) :\n  - a : 1\nTESTS EN ECHEC : 1 sur 6\n'

# CS-02 : un journal fabriqué dont les lignes du récapitulatif portent ESC[31m, retour chariot, BEL, DEL, C1 U+009B et U+0085, C1 imbriqués (C2 C2 80 80), U+0080 et U+009F,
# et U+00A0 (juste hors des C1, conservé) : aucun contrôle C0 ni DEL, aucun octet C2 80 à C2 9F dans le bloc, le nombre de lignes attendu
b12_cs02() { printf 'Récapitulatif des échecs (2) :\n  - a\033[31mb\rc\ad\177e\302\233f\302\205g : r\033[0m\n  - h\302\302\200\200i : j\302\302\233\205k m\302\240n o\302\200p\302\237q\nTESTS EN ECHEC : 2 sur 3\n'; }
b12_projet 1; b12_cs02 | b12_journal
verifier_exact "cs02_bloc_neutralise : ESC BEL DEL retirés, retour chariot en espace, C1 retirés (imbriqués compris), U+00A0 conservé, une ligne par échec" 0 "--- Tests en échec de la suite de la factory (2) ---
ECHEC a[31mb cdefg : r[0m
ECHEC hi : jk m"$'\xc2\xa0'"n opq" b12_bloc
verifier "cs02_aucun_controle_ni_c1_dans_le_bloc : ni [[:cntrl:]] ni octets C2 80 à C2 9F, 3 lignes" 0 "" test "$(b12_bloc | LC_ALL=C grep -c -e '[[:cntrl:]]' -e $'\xc2[\x80-\x9f]')|$(b12_bloc | wc -l | tr -d ' ')" = "0|3"

# CS-03 : un échec dont le nom fait 10 000 caractères é et la raison 100 000 : lignes de 300 caractères au plus, finies par …, UTF-8 valide
b12_longues() { awk 'BEGIN { print "Récapitulatif des échecs (1) :"; printf "  - "; for (i = 0; i < 10000; i++) printf "é"; printf " : "; for (i = 0; i < 100000; i++) printf "é"; print ""; print "TESTS EN ECHEC : 1 sur 1" }'; }
b12_projet 1; b12_longues | b12_journal
verifier_exact "cs03_ligne_de_300_caracteres : « ECHEC » et 293 é puis … (299 caractères et le suffixe)" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC $(b12_n é 293)…" b12_bloc
b12_longueur() { b12_bloc | sed -n '2p' | LC_ALL=C tr -d '\200-\277\n' | LC_ALL=C wc -c | tr -d ' '; } # nombre de caractères de la ligne ECHEC (octets de tête de caractère)
verifier_exact "cs03_trois_cents_caracteres_pile : la ligne compte 300 caractères (borne atteinte, pas dépassée)" 0 "300" b12_longueur
verifier "cs03_utf8_valide : la sortie est de l'UTF-8 valide (aucun caractère coupé)" 0 "" sh -c 'scripts/verify-clean.sh 2>&1 | iconv -f UTF-8 -t UTF-8 >/dev/null'
# Borne par sa valeur : 300 caractères exactement passent tels quels, 301 donnent 299 caractères et …
b12_projet 1; printf 'Récapitulatif des échecs (1) :\n  - %s : %s\nTESTS EN ECHEC : 1 sur 1\n' "$(b12_n n 150)" "$(b12_n r 141)" | b12_journal
verifier_exact "cs03_borne_300_acceptee : une ligne de 300 caractères est recopiée entière" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC $(b12_n n 150) : $(b12_n r 141)" b12_bloc
b12_projet 1; printf 'Récapitulatif des échecs (1) :\n  - %s : %s\nTESTS EN ECHEC : 1 sur 1\n' "$(b12_n n 150)" "$(b12_n r 142)" | b12_journal
verifier_exact "cs03_borne_301_coupee : une ligne de 301 caractères donne 299 caractères et …" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC $(b12_n n 150) : $(b12_n r 140)…" b12_bloc
b12_projet 1; printf 'Récapitulatif des échecs (1) :\n  - %s : %s\nTESTS EN ECHEC : 1 sur 1\n' "$(b12_n n 150)" "$(b12_n é 141)" | b12_journal
verifier_exact "cs03_borne_300_multioctet : 300 caractères dont 141 é (octets > 300) : recopiée entière" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC $(b12_n n 150) : $(b12_n é 141)" b12_bloc
b12_projet 1; printf 'Récapitulatif des échecs (1) :\n  - %s : %s\nTESTS EN ECHEC : 1 sur 1\n' "$(b12_n n 150)" "$(b12_n é 142)" | b12_journal
verifier_exact "cs03_borne_301_multioctet : 301 caractères dont 142 é : 140 é puis …, aucun caractère coupé" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC $(b12_n n 150) : $(b12_n é 140)…" b12_bloc
# Borne de longueur avant neutralisation (4 000 octets, ligne entière) : une raison de 200 Ko (100 000 C2 puis 100 000 80) donne la même ligne qu'un texte long ordinaire (coût : C-02, plus bas)
b12_c2() { LC_ALL=C b12_n $'\302' "$1"; }
b12_projet 1; printf 'Récapitulatif des échecs (1) :\n  - n : %s%s\nTESTS EN ECHEC : 1 sur 1\n' "$(b12_c2 100000)" "$(LC_ALL=C b12_n $'\200' 100000)" | b12_journal
verifier_exact "cs03_raison_de_200_Ko_de_C2_puis_80 : ligne de 300 caractères, 289 octets C2 puis … (texte coupé avant le retrait des C1)" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC n : $(b12_c2 289)…" b12_bloc
# Coût (C-02, PRD 040) : sans la borne préalable, cette raison se neutralise en plusieurs minutes. verify-clean.sh entier est mesuré, sous une limite de sécurité.
b12_cout_bloc() {
  chrono borne_groupe 180 scripts/verify-clean.sh > "$racine_tmp/c02.out" 2>&1
  echo "$chrono_ms" > "$racine_tmp/c02.ms"; cout_sous "$chrono_ms" "$chrono_code" 1 20000 || return 1
  grep -a -q '^ECHEC n : ' "$racine_tmp/c02.out" || { echo "bloc des tests en échec absent"; return 1; }
}
verifier "cs03_cout_borne (ca10_c02) : le bloc d'une raison de 200 Ko de C2 puis 80 s'écrit en 20 s au plus" 0 "" b12_cout_bloc
echo "  mesure C-02 : verify-clean.sh avec une raison de 200 Ko : $(cat "$racine_tmp/c02.ms") ms (borne 20 s)"

# CS-05 : des noms d'échec qui imitent des résumés (nus, après un saut de ligne, après un retour chariot) dans la suite factice : « Tests : » et résumés reconnus comme sans ces noms
b12_noms_resumes=('TESTS OK : 999 vérifications' '[INFO] Tests run: 9, Failures: 0, Errors: 0, Skipped: 0' 'Ran 3 tests in 0.1s' '= 3 passed in 0.1s =' 'Tests: 3 passed, 3 total'
  '# tests 3' '# pass 3' 'Tests : TESTS OK : 1 vérifications' 'VERIFY OK' 'FIN-ISSUE OK 001-01 abc : 1 tests, 0 échec, 0 ignoré' 'Récapitulatif des échecs (1) :'
  '--- Tests en échec de la suite de la factory (1) ---' 'ℹ pass 3')
b12_cas_resumes() { local n; for n in "${b12_noms_resumes[@]}"; do printf 'ko %q %q\nko %q %q\nko %q %q\n' "$n" "$n" $'\n'"$n" $'\n'"$n" $'\r'"$n" $'\r'"$n"; done; } # 13 noms, chacun nu, après un saut de ligne, après un retour chariot
b12_suite < <(b12_cas_resumes) || exit 1
b12_deux_dernieres() { b12_lancer | tail -n 2; }
verifier_exact "cs05_resumes_inchanges : « Tests : TESTS EN ECHEC : 39 sur 39 » puis « VERIFY ECHEC (code 1) » en dernières lignes, code 1" 1 "Tests : TESTS EN ECHEC : 39 sur 39
VERIFY ECHEC (code 1)" b12_deux_dernieres
b12_compte() { b12_lancer | grep -c -E -e "$1"; return 0; } # b12_compte <motif grep -E> : nombre de lignes de la sortie qui correspondent
verifier_exact "cs05_une_seule_ligne_Tests : exactement une ligne « Tests : » dans la sortie" 0 "1" b12_compte '^Tests : '
verifier_exact "cs05_aucun_plusieurs_types : aucune ligne « plusieurs types de résumé »" 0 "0" b12_compte 'plusieurs types'
verifier_exact "cs05_aucun_faux_resume : aucune ligne qui commence par un résumé de la suite, de Maven, d'unittest, de pytest, de jest ou de node:test, ni par VERIFY OK ou FIN-ISSUE" 0 "0" b12_compte '^(TESTS OK|\[INFO\] Tests run|Ran [0-9]|=+ [0-9]|Tests: |# (tests|pass)|VERIFY OK|FIN-ISSUE)'
b12_nb_lignes_bloc() { b12_bloc | wc -l | tr -d ' '; }
verifier_exact "cs05_bloc_de_22_lignes : le bloc compte 22 lignes (en-tête, 20 échecs, « … et 19 autre(s) … »)" 0 "22" b12_nb_lignes_bloc

# CS-06 : $(...), apostrophes inverses, %s%n, \n littéral et barre oblique inverse finale dans les noms et raisons : recopiés tels quels, jamais évalués
b12_lit='$(touch "$B12_MARQUE") `touch "$B12_MARQUE"` %s%n \n \'
b12_suite < <(printf 'ko %q %q\n' "a $b12_lit" "r $b12_lit") || exit 1
B12_MARQUE="$p/marque"; export B12_MARQUE
verifier_exact "cs06_litteral_dans_le_bloc : le nom et la raison apparaissent tels quels dans le bloc" 0 "--- Tests en échec de la suite de la factory (1) ---
ECHEC a $b12_lit : r $b12_lit" b12_bloc
b12_ligne_recapitulatif() { b12_lancer | grep -F -x -e "  - a $b12_lit : r $b12_lit"; return 0; }
verifier_exact "cs06_litteral_dans_le_recapitulatif : la ligne du récapitulatif de la suite est littérale" 0 "  - a $b12_lit : r $b12_lit" b12_ligne_recapitulatif
[ ! -e "$B12_MARQUE" ] && ok "cs06_aucune_evaluation : le fichier marque n'existe pas" || ko "cs06_aucune_evaluation : le fichier marque n'existe pas" "créé : $B12_MARQUE"
unset B12_MARQUE FACTORY_REUSE_SUITE_RESULT
fi

if section "verify-clean.sh : bloc pour 10 000 échecs (PRD 012, issue 012-02, volume)" \
  factory/scripts/verify-clean.sh scripts/verify-clean.sh; then
# CS-04 : 10 000 échecs dans le récapitulatif : le bloc fait 22 lignes (en-tête, 20 échecs, « … et 9980 autre(s) … »), les dernières lignes et le code sont ceux de la version précédente
b12_dix_mille() { awk 'BEGIN { print "Récapitulatif des échecs (10000) :"; for (i = 1; i <= 10000; i++) printf "  - e%05d : r%05d\n", i, i; print "TESTS EN ECHEC : 10000 sur 10005" }'; }
b12_projet 1; b12_dix_mille | b12_journal
b12_dix_mille_bloc() { perl -e 'alarm 120; exec @ARGV' scripts/verify-clean.sh 2>&1 | LC_ALL=C sed -n '/^--- Tests en échec de la suite de la factory/,/^Tests : /p' | sed '$d'; return 0; } # le bloc, limite de sécurité de 120 s : code 142, le cas échoue
b12_dix_mille_fin() { perl -e 'alarm 120; exec @ARGV' scripts/verify-clean.sh 2>&1 | tail -n 2; } # les deux dernières lignes et le code de verify-clean.sh
verifier_exact "cs04_bloc_de_22_lignes : en-tête (10000), les 20 premiers échecs, « … et 9980 autre(s) test(s) en échec non recopié(s) »" 0 "--- Tests en échec de la suite de la factory (10000) ---
$(awk 'BEGIN { for (i = 1; i <= 20; i++) printf "ECHEC e%05d : r%05d\n", i, i }')
… et 9980 autre(s) test(s) en échec non recopié(s)" b12_dix_mille_bloc
verifier_exact "cs04_dernieres_lignes_et_code : « Tests : TESTS EN ECHEC : 10000 sur 10005 » puis « VERIFY ECHEC (code 1) », code 1" 1 "Tests : TESTS EN ECHEC : 10000 sur 10005
VERIFY ECHEC (code 1)" b12_dix_mille_fin
unset FACTORY_REUSE_SUITE_RESULT
fi

suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
