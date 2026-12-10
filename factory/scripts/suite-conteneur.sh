#!/usr/bin/env bash
# Suite de la factory dans un conteneur jetable (PRD 035, issue 035-04), lancée depuis le dossier du commit à tester.
#
# Usage : scripts/suite-conteneur.sh construire   fabrique l'image locale « factory-suite:local » à partir de factory/docker/Dockerfile (réseau nécessaire, une fois)
#         scripts/suite-conteneur.sh verifier [-- <arguments de build>]   le contenu de scripts/verify-clean.sh, dans le conteneur
#         scripts/suite-conteneur.sh historique   la suite avec l'historique (factory/scripts/tests/run.sh), dans le conteneur
# Image absente ou aucun moteur : avis « AVIS CONTAINER_SUITE : … », ligne « SUITE SUR LA MACHINE : … », puis la même suite sur la machine ; jamais de construction implicite.
# Moteur : docker ou podman (CONTAINER_SUITE_ENGINE, voir config_moteur_conteneur) ; les deux reçoivent les mêmes sous-commandes et les mêmes arguments.
# Code de sortie : celui de la suite ; 1 (échec, refus) ; 64 (usage, configuration invalide).
set -uo pipefail
export LC_ALL=C

dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"

IMAGE=factory-suite:local

usage() { echo "Usage : scripts/suite-conteneur.sh construire | verifier [-- <arguments de build>] | historique" >&2; exit 64; }
refus() { printf 'SUITE REFUSÉE : %s\n' "$1" >&2; exit 1; }

# choisir_moteur : met dans $moteur « docker », « podman » ou « aucun » (valeur de la liste blanche de config_moteur_conteneur, jamais une valeur lue ailleurs).
choisir_moteur() {
  config_conteneur_lire || exit 64
  moteur="$(config_moteur_conteneur "$CONFIG_MOTEUR")"
}

commande_construire() {
  [ ! -L factory ] && [ ! -L factory/docker ] && [ ! -L factory/docker/Dockerfile ] && [ -f factory/docker/Dockerfile ] || refus "factory/docker/Dockerfile absent ou non sûr"
  choisir_moteur
  [ "$moteur" != aucun ] || refus "aucun moteur utilisable (docker ou podman)"
  # Le contexte est le seul factory/docker/ : aucun autre fichier du projet n'est envoyé au moteur, et aucun chemin de la machine n'est dans les arguments.
  cd factory/docker || exit 1
  "$moteur" build -t "$IMAGE" -f Dockerfile . || exit 1
}

# repli <raison> : la suite tourne sur la machine, comme avec CONTAINER_SUITE=no (RG-14).
repli() {
  printf 'AVIS CONTAINER_SUITE : %s ; la suite tourne sur la machine (une seule suite à la fois).\n' "$1" >&2
  printf 'SUITE SUR LA MACHINE : %s\n' "$1"
  exec "${suite_machine[@]}"
}

commande_suite() { # commande_suite : la suite à lancer sur la machine est dans $suite_machine
  choisir_moteur
  [ "$moteur" != aucun ] || repli "moteur absent (docker ou podman)"
  "$moteur" image inspect "$IMAGE" </dev/null >/dev/null 2>&1 || repli "image absente (scripts/suite-conteneur.sh construire)"
}

racine="$(git rev-parse --show-toplevel 2>/dev/null)" || refus "le dossier courant n'est pas dans un dépôt Git"
cd "$racine" || exit 1
case "${1:-}" in
  construire) [ $# -eq 1 ] || usage; commande_construire ;;
  verifier)
    shift
    suite_machine=(scripts/verify-clean.sh)
    if [ $# -gt 0 ]; then [ "$1" = -- ] || usage; suite_machine+=("$@"); fi
    commande_suite ;;
  historique)
    [ $# -eq 1 ] || usage
    suite_machine=(factory/scripts/tests/run.sh)
    commande_suite ;;
  *) usage ;;
esac
