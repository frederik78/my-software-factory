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
# CA-01 : develop en 1.29.0, tags v1.20.1 et v1.9.0, 3 commits depuis v1.20.1 ; CS-05 : les deux lignes de commande
rappel_ca01="RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.20.1 (3 commit(s) sur develop depuis)
À lancer par l'utilisateur, dans un dossier de travail sur main (la session ne fusionne pas dans main et ne tague pas) :
  git merge --no-ff develop
  git tag v1.29.0"
rel_depot 1.0.0; rel_tag v1.9.0; rel_commits 1; rel_tag v1.20.1; rel_version 1.29.0; rel_commits 2
verifier_exact "ca01_rappel exact : 1.29.0, dernier tag 1.20.1, 3 commits, code 0" 0 "$rappel_ca01" rel_cmd
ligne_de() { rel_cmd | sed -n "${1}p"; }
verifier_exact "cs05_ligne de fusion exacte" 0 "  git merge --no-ff develop" ligne_de 4
verifier_exact "cs05_ligne de tag exacte, chiffres seulement" 0 "  git tag v1.29.0" ligne_de 5
nb_lignes() { rel_cmd | wc -l | tr -d ' '; }
verifier_exact "cs05_le rappel fait cinq lignes, rien après la commande de tag" 0 "5" nb_lignes
ligne_tag_stricte() { rel_cmd | sed -n 5p | LC_ALL=C grep -Ex '  git tag v[0-9]+\.[0-9]+\.[0-9]+'; }
verifier_exact "cs05_la ligne de tag ne contient que des chiffres et des points après v" 0 "  git tag v1.29.0" ligne_tag_stricte

# CA-02 : la version est taguée
rel_tag v1.29.0
verifier_exact "ca02_tag v1.29.0 présent : une seule ligne, code 0" 0 "AUCUNE RELEASE EN ATTENTE : v1.29.0 est taguée" rel_cmd

# CA-03 : dernier tag = plus grande version au sens numérique, noms hors motif ignorés
rel_depot 1.29.0; rel_tag v1.9.0; rel_tag v1.10.0; rel_tag v1.2; rel_tag v1.20.0-rc1; rel_tag release-1; rel_commits 2
lignes_1_et_2() { rel_cmd | sed -n 1,2p; }
verifier_exact "ca03_dernier tag v1.10.0 (numérique ; v1.9.0, v1.2, rc et release-1 écartés)" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.10.0 (2 commit(s) sur develop depuis)" lignes_1_et_2

# CA-04 : release faite selon le modèle (fusion --no-ff dans main, tag sur le commit de fusion, non ancêtre de develop), puis 2 commits sur develop
rel_depot 1.0.0; gd_ branch main; rel_version 1.28.0
gd_ checkout -q main; gd_ merge -q --no-ff develop -m "release 1.28.0"; rel_tag v1.28.0; gd_ checkout -q develop
rel_version 1.29.0; rel_commits 1
verifier_exact "ca04_tag sur le commit de fusion de main (hors develop) : 2 commits depuis" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0
Dernier tag local : v1.28.0 (2 commit(s) sur develop depuis)" lignes_1_et_2

# CA-05 : aucun tag de version, 7 commits sur develop
rel_depot 1.29.0; rel_commits 6; rel_tag v1.2; rel_tag release-1
verifier_exact "ca05_aucun tag de version : deuxième ligne avec 7 commits" 0 "Aucun tag local vX.Y.Z (7 commit(s) sur develop)" sh -c 'scripts/release-en-attente.sh | sed -n 2p'

# CA-06 : la version est celle du dernier commit de develop, pas celle du dossier de travail
rel_depot 1.29.0; rel_tag v1.0.0; gd_ checkout -q -b autre; rel_version 9.9.9; printf '8.8.8\n' > factory/VERSION
verifier_exact "ca06_dossier de travail sur une autre branche (9.9.9) et fichier modifié (8.8.8) : version de develop" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
gd_ checkout -q -f develop; printf '7.7.7\n' > factory/VERSION
verifier_exact "ca06_modification non commitée sur develop (7.7.7) : version du dernier commit" 0 "RELEASE EN ATTENTE : develop est en version 1.29.0, sans tag local v1.29.0" sh -c 'scripts/release-en-attente.sh | sed -n 1p'
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
