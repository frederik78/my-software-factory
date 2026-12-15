#!/usr/bin/env bash
# Tests de factory/scripts/couverture-prd.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "couverture-prd.sh" factory/scripts/config-factory.sh factory/scripts/lib-config.sh \
  docs/prd docs/prd/001-m.md docs/prd/002-v.md factory/scripts/couverture-prd.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  scripts/couverture-prd.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
mkdir -p docs/prd
printf '# PRD\n- **CA-01** Given x\n- **CA-02** Given y\n- **CS-03** Given z\n' > docs/prd/001-m.md
issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[CA-01, CA-2]" "[]"
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CA-02, CS-03]" "[]"
verifier "CA-2 (001-01) et CA-02 (001-02) sont le même critère : en double" 1 "EN DOUBLE +CA-2" scripts/couverture-prd.sh docs/prd/001-m.md
issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[CA-01]" "[]"
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CS-03]" "[]"
verifier "CA-02 sans issue" 1 "SANS ISSUE +CA-2" scripts/couverture-prd.sh docs/prd/001-m.md
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CA-02, CS-03, CA-77]" "[]"
verifier "critère d'issue inconnu du PRD" 1 "INCONNU DU PRD +CA-77" scripts/couverture-prd.sh docs/prd/001-m.md
issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[CA-02, CS-03]" "[]"
verifier "couverture exacte" 0 "OK .*3 critère" scripts/couverture-prd.sh docs/prd/001-m.md
printf '# PRD sans critère\n' > docs/prd/002-v.md
verifier "PRD sans critère défini = erreur" 1 "aucun critère défini" scripts/couverture-prd.sh docs/prd/002-v.md
verifier "sans argument = usage (64)" 64 "Usage" scripts/couverture-prd.sh
# Régression SIGPIPE : la liste des critères définis (~300 Ko) dépasse le tampon du tube et CA-1, cherché, en est la première ligne :
# un `printf … | grep -q` sous pipefail échoue alors à coup sûr et déclare CA-1 inconnu.
p="$(nouveau_projet)"; cd "$p" || exit 1
mkdir -p docs/prd
long="$(printf '%03000d' 0)"; liste="CA-1"
printf -- '- **CA-1** Given x\n' > docs/prd/001-m.md
for n in $(seq 100 199); do
  printf -- '- **CA-2%s%s** Given x\n' "$long" "$n" >> docs/prd/001-m.md; liste="$liste, CA-2$long$n"
done
issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[$liste]" "[]"
verifier "SIGPIPE : liste plus grande que le tampon du tube, critère en tête reconnu" 0 "OK .*101 critère" scripts/couverture-prd.sh docs/prd/001-m.md
fi

if section "couverture-prd.sh : taille maximale d'une issue" \
  docs/issues/ docs/issues/001-01-x.md docs/prd docs/prd/001-m.md factory/UPGRADE.md factory/prompts/spec-writer.md factory/scripts/config-factory.sh \
  factory/scripts/couverture-prd.sh factory/scripts/lib-config.sh factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  factory/skills/to-tickets/SKILL.md scripts/config-factory.sh scripts/couverture-prd.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
mkdir -p docs/prd
for n in 1 2 3 4 5 6 7 8 9 10 11 12; do printf -- '- **CA-%s** Given x\n' "$n"; done > docs/prd/001-m.md
grosse() { # grosse <n> : l'issue 001-01 porte CA-1..n, l'issue 001-02 le reste
  local i liste1="" liste2=""
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do if [ "$i" -le "$1" ]; then liste1="$liste1, CA-$i"; else liste2="$liste2, CA-$i"; fi; done
  issue_id "$p" 001-01 "À faire" docs/prd/001-m.md "[${liste1#, }]" "[]"
  issue_id "$p" 001-02 "À faire" docs/prd/001-m.md "[${liste2#, }]" "[]"
}
justifie() { garde_ecriture justifie || return $?; sed -i.bak "2a\\
criteres_justification: $1
" docs/issues/001-01-x.md; rm -f docs/issues/*.bak; }
AVERT='ATTENTION  001-01 : 11 critères, limite 10'
OK_12="OK  docs/prd/001-m.md : 12 critère(s), chacun couvert par une seule issue"
grosse 10
verifier_exact "taille : au seuil (10), aucun avertissement" 0 "$OK_12" scripts/couverture-prd.sh docs/prd/001-m.md
grosse 11
verifier "taille : au-dessus (11), avertissement visible" 0 "$AVERT" scripts/couverture-prd.sh docs/prd/001-m.md
verifier "taille : au-dessus, couverture encore annoncée OK" 0 "OK  docs/prd/001-m.md : 12 critère" scripts/couverture-prd.sh docs/prd/001-m.md
grosse 11; justifie "Un seul écran, indivisible"
verifier_exact "taille : justification présente, aucun avertissement" 0 "$OK_12" scripts/couverture-prd.sh docs/prd/001-m.md
grosse 11; justifie '""'
verifier "taille : justification vide entre guillemets, avertissement" 0 "$AVERT" scripts/couverture-prd.sh docs/prd/001-m.md
grosse 11; justifie ''
verifier "taille : justification vide, avertissement" 0 "$AVERT" scripts/couverture-prd.sh docs/prd/001-m.md
grosse 11
verifier "taille : limite configurée par variable" 0 "ATTENTION  001-01 : 11 critères, limite 2" env FACTORY_MAX_CRITERIA_PER_ISSUE=2 scripts/couverture-prd.sh docs/prd/001-m.md
verifier_exact "taille : limite relevée, aucun avertissement" 0 "$OK_12" env FACTORY_MAX_CRITERIA_PER_ISSUE=11 scripts/couverture-prd.sh docs/prd/001-m.md
printf 'MAX_CRITERIA_PER_ISSUE=11\n' > .factory.conf
verifier_exact "taille : limite lue dans .factory.conf" 0 "$OK_12" scripts/couverture-prd.sh docs/prd/001-m.md
printf 'MAX_CRITERIA_PER_ISSUE=20\n' > .factory.local.conf; printf 'MAX_CRITERIA_PER_ISSUE=1\n' > .factory.conf
verifier_exact "taille : .factory.local.conf l'emporte" 0 "$OK_12" scripts/couverture-prd.sh docs/prd/001-m.md
rm -f .factory.local.conf .factory.conf
invalide_c="MAX_CRITERIA_PER_ISSUE invalide : entier >= 1 attendu (voir .factory.conf, .factory.local.conf, FACTORY_MAX_CRITERIA_PER_ISSUE)."
verifier_exact "taille : limite 0 refusée (64)" 64 "$invalide_c" env FACTORY_MAX_CRITERIA_PER_ISSUE=0 scripts/couverture-prd.sh docs/prd/001-m.md
verifier_exact "taille : limite non numérique refusée (64)" 64 "$invalide_c" env FACTORY_MAX_CRITERIA_PER_ISSUE='$(touch pwn)' scripts/couverture-prd.sh docs/prd/001-m.md
[ ! -e pwn ] && ok "cs_ limite hostile : rien n'est exécuté" || ko "cs_ limite exécutée"
verifier_exact "config-factory --max-criteres : 10 par défaut" 0 "10" scripts/config-factory.sh --max-criteres
verifier_exact "config-factory --max-criteres : invalide = 64" 64 "$invalide_c" env FACTORY_MAX_CRITERIA_PER_ISSUE=abc scripts/config-factory.sh --max-criteres
verifier "config-factory : clé listée" 0 "MAX_CRITERIA_PER_ISSUE=10" scripts/config-factory.sh
for f in factory/skills/to-tickets/SKILL.md factory/prompts/spec-writer.md factory/UPGRADE.md; do
  lire_depot "$depot" "$f" | grep_entier "environ 10 critères au plus par issue" && lire_depot "$depot" "$f" | grep_entier "ordre de grandeur, pas une mesure" && ok "$f : taille d'une issue écrite" || ko "$f : taille d'une issue absente"
done
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
