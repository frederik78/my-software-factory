#!/usr/bin/env bash
# Tests de factory/scripts/release-en-attente.sh (un fichier de tests par script testé, PRD 022 ; PRD 019, issue 019-01).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "release-en-attente.sh (rappel de la release à faire quand develop change de version)" \
  factory/scripts/release-en-attente.sh factory/scripts/lib-config.sh factory/scripts/config-factory.sh factory/templates/.factory.conf .factory.conf scripts/release-en-attente.sh; then

# rel_* : dépôts jetables (branche develop, fichier de version factory/VERSION, clé VERSION_FILE réglée par .factory.conf) ; on s'y place.
rel_depot() { # rel_depot <version initiale> : un commit qui porte factory/VERSION
  garde_git rel_depot || return $?
  p="$(nouveau_projet)"; cd "$p" || exit 1
  git init -q -b develop .; rm -f docs/issues/[0-9]*.md
  printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf
  rel_version "$1"
}
rel_version() { # rel_version <contenu> : écrit factory/VERSION (une ligne) et commite
  garde_ecriture rel_version || return $?
  printf '%s\n' "$1" > factory/VERSION; gd_ add factory/VERSION; gd_ commit -q -m "version $1"
}
rel_commits() { # rel_commits <n> : n commits vides sur la branche courante
  garde_ecriture rel_commits || return $?
  local i; for i in $(seq 1 "$1"); do gd_ commit -q --allow-empty -m "c$i"; done
}
rel_tag() { garde_ecriture rel_tag || return $?; gd_ tag "$@"; } # rel_tag <nom> [commit]
rel_cmd() { scripts/release-en-attente.sh "$@"; }
aucun_fichier="RELEASE : aucun fichier de version configuré"

# CA-08 : la clé VERSION_FILE (vide ou absente = aucun rappel ; ordre de priorité habituel)
rel_depot 1.29.0; rm -f .factory.conf
verifier_exact "ca08_clé absente : aucun fichier de version configuré, code 0" 0 "$aucun_fichier" rel_cmd
printf 'VERSION_FILE=\n' > .factory.conf
verifier_exact "ca08_clé vide : aucun fichier de version configuré, code 0" 0 "$aucun_fichier" rel_cmd
verifier_exact "ca08_config-factory.sh affiche VERSION_FILE vide" 0 "VERSION_FILE=" sh -c 'scripts/config-factory.sh | grep "^VERSION_FILE="'
printf 'VERSION_FILE=factory/VERSION\n' > .factory.conf
verifier_exact "ca08_config-factory.sh affiche la valeur effective du .factory.conf" 0 "VERSION_FILE=factory/VERSION" sh -c 'scripts/config-factory.sh | grep "^VERSION_FILE="'
verifier_exact "ca08_FACTORY_VERSION_FILE l'emporte sur .factory.conf" 0 "VERSION_FILE=autre/V" sh -c 'FACTORY_VERSION_FILE=autre/V scripts/config-factory.sh | grep "^VERSION_FILE="'
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
