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
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
