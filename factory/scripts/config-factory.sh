#!/usr/bin/env bash
# Configuration effective de la factory pour ce projet (lue par lib-config.sh : .factory.conf, .factory.local.conf, variables FACTORY_*).
#
# Usage : scripts/config-factory.sh                    (affiche « CLÉ=valeur » pour chaque clé connue, rien d'autre)
#         scripts/config-factory.sh --max-iterations   (nombre maximal d'itérations développeur <-> relecteur ; 3 par défaut)
#         scripts/config-factory.sh --mode-revue       (mode de revue : unique ou parallele, parallele par défaut)
#         scripts/config-factory.sh --max-criteres     (nombre de critères au-delà duquel couverture-prd.sh signale une issue ; 10 par défaut)
#         scripts/config-factory.sh --nettoyage-apres-fusion   (règle 4 de l'orchestrateur : oui ou non, non par défaut)
#         scripts/config-factory.sh --besoin-fait-auto         (règle 3 : oui ou non, non par défaut)
#         scripts/config-factory.sh --demarrage-auto           (règle 5 : oui ou non, non par défaut)
#         La liste sans option comprend les huit clés du kanban de pilotage (PRD 016) : WIP_LIMIT_ISSUES_IN_PROGRESS, WIP_LIMIT_ISSUES_IN_REVIEW, WIP_LIMIT_NEEDS_IN_PROGRESS (défaut 3, 0 à 999, 0 = sans limite),
#         MAX_AGE_ISSUES_IN_PROGRESS (2), MAX_AGE_ISSUES_IN_REVIEW (1), MAX_AGE_NEEDS_SPECIFIED (14) (0 à 999, 0 = sans seuil), HISTORY_DAYS (90, 1 à 3650) et HISTORY_COMMITS (1000, 1 à 100000) ;
#         la valeur est affichée telle qu'elle est lue : le refus d'une valeur hors bornes (code 64) est le fait de la commande qui lit la clé (statuts.sh, etat-issues.sh --prochaine, dashboard.sh).
# Code de sortie : 0 ; 64 si l'option est inconnue (ou suivie d'un autre argument), si la limite demandée n'est pas un entier >= 1, si le mode de revue
# n'est pas unique/parallele ou si une clé oui/non n'est pas exactement oui ou non (vide compris).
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
    MAX_ITERATIONS_REVUE) echo "$MAX_ITERATIONS_DEFAUT" ;;
    MAX_CRITERES_ISSUE) echo "$MAX_CRITERES_DEFAUT" ;;
    AGENT_MODELE) echo "$AGENT_MODELE_DEFAUT" ;;
    AGENT_EFFORT) echo "$AGENT_EFFORT_DEFAUT" ;;
    MODE_REVUE) echo "$MODE_REVUE_DEFAUT" ;;
    NETTOYAGE_APRES_FUSION) echo "$NETTOYAGE_APRES_FUSION_DEFAUT" ;;
    BESOIN_FAIT_AUTO) echo "$BESOIN_FAIT_AUTO_DEFAUT" ;;
    DEMARRAGE_AUTO) echo "$DEMARRAGE_AUTO_DEFAUT" ;;
    AGENTS_SILENCE_MINUTES) echo "$AGENTS_SILENCE_MINUTES_DEFAUT" ;;
    AGENTS_RETRAIT_MINUTES) echo "$AGENTS_RETRAIT_MINUTES_DEFAUT" ;;
    DASHBOARD_THEME) echo "$DASHBOARD_THEME_DEFAUT" ;;
    WIP_LIMIT_ISSUES_IN_PROGRESS) echo "$WIP_LIMIT_ISSUES_IN_PROGRESS_DEFAUT" ;;
    WIP_LIMIT_ISSUES_IN_REVIEW) echo "$WIP_LIMIT_ISSUES_IN_REVIEW_DEFAUT" ;;
    WIP_LIMIT_NEEDS_IN_PROGRESS) echo "$WIP_LIMIT_NEEDS_IN_PROGRESS_DEFAUT" ;;
    MAX_AGE_ISSUES_IN_PROGRESS) echo "$MAX_AGE_ISSUES_IN_PROGRESS_DEFAUT" ;;
    MAX_AGE_ISSUES_IN_REVIEW) echo "$MAX_AGE_ISSUES_IN_REVIEW_DEFAUT" ;;
    MAX_AGE_NEEDS_SPECIFIED) echo "$MAX_AGE_NEEDS_SPECIFIED_DEFAUT" ;;
    HISTORY_DAYS) echo "$HISTORY_DAYS_DEFAUT" ;;
    HISTORY_COMMITS) echo "$HISTORY_COMMITS_DEFAUT" ;;
    TESTS_BASH_FONCTIONS) echo "$TESTS_BASH_FONCTIONS_DEFAUT" ;;
    REUSE_SUITE_RESULT) echo "$REUSE_SUITE_RESULT_DEFAUT" ;;
    *) echo "" ;;
  esac
}

usage() { echo "Usage : $0 [--max-iterations | --max-criteres | --mode-revue | --nettoyage-apres-fusion | --besoin-fait-auto | --demarrage-auto]" >&2; exit 64; }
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
    for cle in $CONFIG_CLES; do
      if [ "$cle" = DOSSIER_TESTS ]; then valeur="$(config_dossier_tests)"; else valeur="$(config_valeur "$cle" "$(defaut "$cle")")"; fi
      printf '%s=%s\n' "$cle" "$valeur"
    done ;;
  --max-iterations) [ $# -eq 1 ] || usage; limite MAX_ITERATIONS_REVUE ;;
  --max-criteres) [ $# -eq 1 ] || usage; limite MAX_CRITERES_ISSUE ;;
  --mode-revue) [ $# -eq 1 ] || usage; config_mode_revue ;;
  --nettoyage-apres-fusion) [ $# -eq 1 ] || usage; config_oui_non NETTOYAGE_APRES_FUSION ;;
  --besoin-fait-auto) [ $# -eq 1 ] || usage; config_oui_non BESOIN_FAIT_AUTO ;;
  --demarrage-auto) [ $# -eq 1 ] || usage; config_oui_non DEMARRAGE_AUTO ;;
  *) usage ;;
esac
