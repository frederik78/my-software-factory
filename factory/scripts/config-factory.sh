#!/usr/bin/env bash
# Configuration effective de la factory pour ce projet (lue par lib-config.sh : .factory.conf, .factory.local.conf, variables FACTORY_*).
#
# Usage : scripts/config-factory.sh                    (affiche « CLÉ=valeur » pour chaque clé connue, sous son nom anglais, dans l'ordre de la table de correspondance, rien d'autre)
#         scripts/config-factory.sh --correspondance   (une ligne « ANCIEN NOUVEAU » par clé renommée, dans l'ordre de la table : PRD 020, RG-01 et RG-06)
#         scripts/config-factory.sh --max-iterations   (MAX_REVIEW_ITERATIONS : nombre maximal d'itérations développeur <-> relecteur ; 3 par défaut)
#         scripts/config-factory.sh --mode-revue       (REVIEW_MODE : mode de revue, single ou parallel, parallel par défaut)
#         scripts/config-factory.sh --max-criteres     (MAX_CRITERIA_PER_ISSUE : nombre de critères au-delà duquel couverture-prd.sh signale une issue ; 10 par défaut)
#         scripts/config-factory.sh --nettoyage-apres-fusion   (CLEANUP_AFTER_MERGE, règle 4 de l'orchestrateur : yes ou no, no par défaut)
#         scripts/config-factory.sh --besoin-fait-auto         (AUTO_CLOSE_NEED, règle 3 : yes ou no, no par défaut)
#         scripts/config-factory.sh --demarrage-auto           (AUTO_START, règle 5 : yes ou no, no par défaut)
#         scripts/config-factory.sh --suite-conteneur          (CONTAINER_SUITE, PRD 035 : yes ou no, no par défaut)
#         scripts/config-factory.sh --moteur-conteneur         (moteur de conteneur utilisable : docker, podman ou aucun ; CONTAINER_SUITE_ENGINE, docker puis podman si auto)
#         Ces deux options valident les huit clés CONTAINER_SUITE* : une seule valeur invalide donne le code 64, sans appel au moteur. La liste sans option les affiche telles qu'elles sont lues,
#         après validation de CONTAINER_SUITE_MAX, CONTAINER_SUITE_SPLIT et CONTAINER_SUITE_PARTS (code 64, rien d'affiché).
#         Un ancien nom de clé (colonne de gauche de --correspondance) est encore lu, avec un avertissement d'une ligne sur la sortie d'erreur (lib-config.sh) ; de même une ancienne valeur
#         exacte (oui, non, unique, parallele), traduite en yes, no, single, parallel avec l'avertissement « valeur … obsolète pour … : écrivez … ». La liste sans option affiche la valeur telle qu'elle est lue.
#         La liste sans option comprend les huit clés du kanban de pilotage (PRD 016) : WIP_LIMIT_ISSUES_IN_PROGRESS, WIP_LIMIT_ISSUES_IN_REVIEW, WIP_LIMIT_NEEDS_IN_PROGRESS (défaut 3, 0 à 999, 0 = sans limite),
#         MAX_AGE_ISSUES_IN_PROGRESS (2), MAX_AGE_ISSUES_IN_REVIEW (1), MAX_AGE_NEEDS_SPECIFIED (14) (0 à 999, 0 = sans seuil), HISTORY_DAYS (90, 1 à 3650) et HISTORY_COMMITS (1000, 1 à 100000) ;
#         la valeur est affichée telle qu'elle est lue : le refus d'une valeur hors bornes (code 64) est le fait de la commande qui lit la clé (statuts.sh, etat-issues.sh --prochaine, dashboard.sh).
# Code de sortie : 0 ; 64 si l'option est inconnue (ou suivie d'un autre argument), si la limite demandée n'est pas un entier >= 1, si le mode de revue
# n'est pas single/parallel, si une clé CONTAINER_SUITE* est invalide (--suite-conteneur, --moteur-conteneur) ou si une clé yes/no n'est pas exactement yes ou no (vide compris) ; les anciennes valeurs exactes sont acceptées, avec avertissement.
set -uo pipefail

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"

MAX_ITERATIONS_DEFAUT=3
MAX_CRITERES_DEFAUT=10
defaut() { # defaut <clé> : valeur par défaut d'une clé connue
  case "$1" in
    MAX_REVIEW_ITERATIONS) echo "$MAX_ITERATIONS_DEFAUT" ;;
    MAX_CRITERIA_PER_ISSUE) echo "$MAX_CRITERES_DEFAUT" ;;
    AGENT_MODEL) echo "$AGENT_MODEL_DEFAUT" ;;
    AGENT_EFFORT) echo "$AGENT_EFFORT_DEFAUT" ;;
    REVIEW_MODE) echo "$REVIEW_MODE_DEFAUT" ;;
    CLEANUP_AFTER_MERGE) echo "$CLEANUP_AFTER_MERGE_DEFAUT" ;;
    AUTO_CLOSE_NEED) echo "$AUTO_CLOSE_NEED_DEFAUT" ;;
    AUTO_START) echo "$AUTO_START_DEFAUT" ;;
    AGENTS_SILENCE_MINUTES) echo "$AGENTS_SILENCE_MINUTES_DEFAUT" ;;
    AGENTS_REMOVAL_MINUTES) echo "$AGENTS_REMOVAL_MINUTES_DEFAUT" ;;
    DASHBOARD_THEME) echo "$DASHBOARD_THEME_DEFAUT" ;;
    WIP_LIMIT_ISSUES_IN_PROGRESS) echo "$WIP_LIMIT_ISSUES_IN_PROGRESS_DEFAUT" ;;
    WIP_LIMIT_ISSUES_IN_REVIEW) echo "$WIP_LIMIT_ISSUES_IN_REVIEW_DEFAUT" ;;
    WIP_LIMIT_NEEDS_IN_PROGRESS) echo "$WIP_LIMIT_NEEDS_IN_PROGRESS_DEFAUT" ;;
    MAX_AGE_ISSUES_IN_PROGRESS) echo "$MAX_AGE_ISSUES_IN_PROGRESS_DEFAUT" ;;
    MAX_AGE_ISSUES_IN_REVIEW) echo "$MAX_AGE_ISSUES_IN_REVIEW_DEFAUT" ;;
    MAX_AGE_NEEDS_SPECIFIED) echo "$MAX_AGE_NEEDS_SPECIFIED_DEFAUT" ;;
    HISTORY_DAYS) echo "$HISTORY_DAYS_DEFAUT" ;;
    HISTORY_COMMITS) echo "$HISTORY_COMMITS_DEFAUT" ;;
    BASH_TEST_FUNCTIONS) echo "$BASH_TEST_FUNCTIONS_DEFAUT" ;;
    REUSE_SUITE_RESULT) echo "$REUSE_SUITE_RESULT_DEFAUT" ;;
    CONTAINER_SUITE) echo "$CONTAINER_SUITE_DEFAUT" ;;
    CONTAINER_SUITE_CPUS) echo "$CONTAINER_SUITE_CPUS_DEFAUT" ;;
    CONTAINER_SUITE_MEMORY) echo "$CONTAINER_SUITE_MEMORY_DEFAUT" ;;
    CONTAINER_SUITE_TIMEOUT) echo "$CONTAINER_SUITE_TIMEOUT_DEFAUT" ;;
    CONTAINER_SUITE_ENGINE) echo "$CONTAINER_SUITE_ENGINE_DEFAUT" ;;
    CONTAINER_SUITE_MAX) echo "$CONTAINER_SUITE_MAX_DEFAUT" ;;
    CONTAINER_SUITE_SPLIT) echo "$CONTAINER_SUITE_SPLIT_DEFAUT" ;;
    CONTAINER_SUITE_PARTS) echo "$CONTAINER_SUITE_PARTS_DEFAUT" ;;
    *) echo "" ;;
  esac
}

usage() { echo "Usage : $0 [--correspondance | --max-iterations | --max-criteres | --mode-revue | --nettoyage-apres-fusion | --besoin-fait-auto | --demarrage-auto | --suite-conteneur | --moteur-conteneur]" >&2; exit 64; }
limite() { # limite <clé> : valeur de la clé, entier >= 1, sinon code 64
  local valeur
  valeur="$(config_valeur "$1" "$(defaut "$1")")"
  case "$valeur" in
    ''|0*|*[!0-9]*) echo "$1 invalide : entier >= 1 attendu (voir .factory.conf, .factory.local.conf, FACTORY_$1)." >&2; exit 64 ;;
  esac
  printf '%s\n' "$valeur"
}

case "${1:-}" in
  "")
    # PRD 041, CA-03 et PRD 043, RG-03 : CONTAINER_SUITE_MAX et les deux clés du découpage sont validées aussi sans option, avant tout affichage
    config_conteneur_max && config_conteneur_decoupage || exit 64
    for cle in $CONFIG_CLES; do
      if [ "$cle" = TESTS_DIR ]; then valeur="$(config_dossier_tests)"; else valeur="$(config_valeur "$cle" "$(defaut "$cle")")"; fi
      printf '%s=%s\n' "$cle" "$valeur"
    done ;;
  --correspondance) [ $# -eq 1 ] || usage; printf '%s\n' "$CONFIG_CORRESPONDANCE" | awk '$1 != $2' ;;
  --max-iterations) [ $# -eq 1 ] || usage; limite MAX_REVIEW_ITERATIONS ;;
  --max-criteres) [ $# -eq 1 ] || usage; limite MAX_CRITERIA_PER_ISSUE ;;
  --mode-revue) [ $# -eq 1 ] || usage; config_mode_revue ;;
  --nettoyage-apres-fusion) [ $# -eq 1 ] || usage; config_oui_non CLEANUP_AFTER_MERGE ;;
  --besoin-fait-auto) [ $# -eq 1 ] || usage; config_oui_non AUTO_CLOSE_NEED ;;
  --demarrage-auto) [ $# -eq 1 ] || usage; config_oui_non AUTO_START ;;
  --suite-conteneur) [ $# -eq 1 ] || usage; config_conteneur_lire || exit 64; printf '%s\n' "$CONFIG_SUITE" ;;
  --moteur-conteneur) [ $# -eq 1 ] || usage; config_conteneur_lire || exit 64; config_moteur_conteneur "$CONFIG_MOTEUR" ;;
  *) usage ;;
esac
