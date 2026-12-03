#!/usr/bin/env bash
# Tests de scripts/maj-skills.sh (comparaison de factory/skills/ à une source amont locale, sans réseau).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "maj-skills.sh (comparaison des skills à mattpocock/skills)" \
  factory/scripts/maj-skills.sh scripts/maj-skills.sh 'factory/skills/*'; then
p="$(nouveau_projet)"; cd "$p" || exit 1
mkdir -p src/skills/engineering/nouveau src/skills/engineering/ancien factory/skills/ancien
printf 'a\n' > src/skills/engineering/nouveau/SKILL.md; printf 'amont\n' > src/skills/engineering/ancien/SKILL.md; printf 'local\n' > factory/skills/ancien/SKILL.md
verifier "maj_skills_signale_skill_absent_et_ecart" 0 "ABSENT nouveau.*ECART ancien|ECART ancien.*ABSENT nouveau" bash -c "scripts/maj-skills.sh --source src | tr '\n' ' '"
verifier "maj_skills_refuse_option_inconnue" 64 "usage" scripts/maj-skills.sh --x
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
