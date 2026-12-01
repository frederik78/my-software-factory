#!/usr/bin/env bash
# Tests de documentation : noms des fichiers *.md du dépôt (sections qui ne testent aucun script, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "noms de fichiers *.md en anglais" \
  '.github/*' 'docs/adr/*' 'docs/agents/*' 'factory/*' 'scripts/*' AGENTS.md CLAUDE.md GLOSSARY.md README.md docs/README.md docs/constats-recurrents.md \
  docs/issues docs/issues/_modele.md docs/issues/_template.md docs/lecons.md docs/lessons.md docs/prd/p.md; then
p="$(mktemp -d "$racine_tmp/n.XXXXXX")"; mkdir "$p/depot"; cp -R "$factory" "$p/depot/factory"; rm -rf "$p/depot/factory/scripts/tests"; cd "$p/depot" || exit 1
git init -q .; export HOME="$p/home"; mkdir -p "$HOME"
./factory/init-projet.sh >/dev/null 2>&1
[ -f docs/lessons.md ] && [ -f docs/issues/_template.md ] && ok "init : docs/lessons.md et docs/issues/_template.md créés" || ko "init : docs/lessons.md et docs/issues/_template.md créés"
[ ! -e docs/lecons.md ] && [ ! -e docs/issues/_modele.md ] && ok "init : aucun ancien nom créé" || ko "init : aucun ancien nom créé"
anciens='lecons|_modele|LECONS|DEMARRER-UN-PROJET|MISE-A-JOUR'
# Les anciens noms ne subsistent que dans l'historique (CHANGELOG), la migration (init-projet.sh) et ce test.
restes_anciens_noms() { chercher_depot "$1" "$anciens" factory/CHANGELOG.md factory/init-projet.sh "${suite_exclus[@]}"; }
restes="$(restes_anciens_noms "$depot" | head -5 | tr '\n' '|')"
[ -z "$restes" ] && ok "aucun ancien nom de fichier .md dans le dépôt (hors CHANGELOG, migration et test)" || ko "aucun ancien nom de fichier .md dans le dépôt" "$restes"
# Mutation : la vérification doit aussi mordre hors dépôt git (copie de verify-clean.sh, donc la CI), avec les mêmes exclusions.
copie_sans_git="$(mktemp -d "$racine_tmp/s.XXXXXX")"; mkdir -p "$copie_sans_git/factory/scripts/tests" "$copie_sans_git/docs"
for exclu in factory/CHANGELOG.md factory/init-projet.sh factory/scripts/tests/run.sh; do echo "docs/lecons.md" > "$copie_sans_git/$exclu"; done
[ -z "$(restes_anciens_noms "$copie_sans_git")" ] && ok "hors dépôt git : CHANGELOG, init-projet.sh et run.sh restent exclus" || ko "hors dépôt git : exclusions" "$(restes_anciens_noms "$copie_sans_git" | head -3 | tr '\n' '|')"
echo "voir docs/lecons.md" > "$copie_sans_git/docs/README.md"
restes_anciens_noms "$copie_sans_git" | grep_entier '^docs/README.md:1:voir docs/lecons.md$' && ok "hors dépôt git : un ancien nom est détecté (pas de vérification à vide)" || ko "hors dépôt git : un ancien nom est détecté" "$(restes_anciens_noms "$copie_sans_git" | head -3 | tr '\n' '|')"
git -C "$copie_sans_git" init -q && git -C "$copie_sans_git" add -A && git -C "$copie_sans_git" -c user.name=t -c user.email=t@example.com commit -qm "chore: copie"
restes_anciens_noms "$copie_sans_git" | grep_entier '^HEAD:docs/README.md:1:voir docs/lecons.md$' && ok "dépôt git : un ancien nom commité est détecté (lecture depuis HEAD)" || ko "dépôt git : un ancien nom commité est détecté" "$(restes_anciens_noms "$copie_sans_git" | head -3 | tr '\n' '|')"
# Renommage 1.8.0 (dashboard) : l'ancien nom ne subsiste que dans le CHANGELOG (historique et migration) et ce test.
restes="$(chercher_depot "$depot" -i "tableau.de.bord" factory/CHANGELOG.md "${suite_exclus[@]}" | head -5 | tr '\n' '|')"
[ -z "$restes" ] && ok "plus aucune mention de l'ancien nom du dashboard (hors CHANGELOG et ce test)" || ko "mentions de l'ancien nom du dashboard" "$restes"
[ -f "$factory/LESSONS.md" ] && [ -f "$factory/START-A-PROJECT.md" ] && [ -f "$factory/UPGRADE.md" ] && ok "factory/LESSONS.md, START-A-PROJECT.md et UPGRADE.md existent" || ko "fichiers de factory/ renommés"
p="$(mktemp -d "$racine_tmp/m.XXXXXX")"; mkdir "$p/depot"; cp -R "$factory" "$p/depot/factory"; rm -rf "$p/depot/factory/scripts/tests"; cd "$p/depot" || exit 1
git init -q .; mkdir -p docs/issues; echo "mes leçons" > docs/lecons.md; echo "mon modèle" > docs/issues/_modele.md
verifier "migration : l'ancien docs/lecons.md reçoit un message git mv" 0 "git mv docs/lecons.md docs/lessons.md" ./factory/init-projet.sh
verifier "migration : l'ancien _modele.md reçoit un message git mv" 0 "git mv docs/issues/_modele.md docs/issues/_template.md" ./factory/init-projet.sh
[ ! -e docs/lessons.md ] && [ ! -e docs/issues/_template.md ] && ok "migration : aucun doublon créé" || ko "migration : aucun doublon créé"
[ "$(cat docs/lecons.md)" = "mes leçons" ] && ok "migration : l'ancien fichier est intact" || ko "migration : l'ancien fichier est intact"
mv docs/lecons.md docs/lessons.md && mv docs/issues/_modele.md docs/issues/_template.md
out="$(./factory/init-projet.sh 2>&1)"; printf '%s' "$out" | grep_entier 'git mv' && ko "migration : plus de message après renommage" "$out" || ok "migration : plus de message après renommage"
p="$(nouveau_projet)"; cd "$p" || exit 1
cp "$factory/templates/docs/issues/_template.md" docs/issues/_template.md 2>/dev/null; issue_id "$p" 003-01 "À faire" docs/prd/p.md "[CA-01]" "[]"
out="$(scripts/etat-issues.sh 2>&1)"; printf '%s' "$out" | grep_entier '003-01' && ! printf '%s' "$out" | grep_entier '_template' && ok "etat-issues.sh ignore _template.md" || ko "etat-issues.sh ignore _template.md" "$out"
verifier "couverture-prd.sh et criteres-sans-test.sh lisent les issues avec _template.md présent" 1 "" scripts/criteres-sans-test.sh 003-01
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
