#!/usr/bin/env bash
# Bibliothèque partagée (à sourcer, pas à exécuter) : configuration de la factory pour le projet courant (répertoire courant = racine du projet).
# Trois niveaux, du moins au plus prioritaire :
#   1. .factory.conf        versionné, créé par init-projet.sh (valeurs communes à l'équipe) ;
#   2. .factory.local.conf  ignoré par git (valeurs personnelles : adresse de notification...) ;
#   3. variable d'environnement FACTORY_<CLÉ> (ex. FACTORY_MAX_ITERATIONS_REVUE).
# Un niveau qui définit une clé l'emporte, même avec une valeur vide (une variable d'environnement compte dès qu'elle est définie).
# SÉCURITÉ : ces fichiers ne sont JAMAIS sourcés ni évalués. Ils sont lus comme des lignes « CLÉ=valeur » : seules les clés connues
# (CONFIG_CLES) sont prises, lignes vides et commentaires (#) ignorés. Indentation et espaces autour de « = » tolérés (« CLÉ = valeur ») :
# une ligne mal formatée ne doit pas être ignorée en silence. Valeur = ce qui suit le premier « = », sans ses espaces de bord ni le retour
# chariot final (fichier édité sous Windows), sinon telle quelle (pas de guillemets retirés, aucune expansion de $(...), `...` ni de variable).
# Si une clé apparaît plusieurs fois, la dernière gagne.
# Compatible bash 3.2 (macOS).

CONFIG_CLES="AGENT_MODELE AGENT_EFFORT AGENT_MODELE_CONFORMITE AGENT_EFFORT_CONFORMITE AGENT_MODELE_QUALITE AGENT_EFFORT_QUALITE AGENT_MODELE_SECURITE AGENT_EFFORT_SECURITE MODE_REVUE MAX_ITERATIONS_REVUE MAX_CRITERES_ISSUE NETTOYAGE_APRES_FUSION BESOIN_FAIT_AUTO DEMARRAGE_AUTO NOTIFICATION_COMMANDE NOTIFICATION_DESTINATAIRE NOTIFICATION_EXPEDITEUR FIN_ISSUE_ARGUMENTS FIN_ISSUE_IGNORES_AUTORISES AGENTS_SILENCE_MINUTES AGENTS_RETRAIT_MINUTES DASHBOARD_THEME WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS MAX_AGE_ISSUES_IN_PROGRESS MAX_AGE_ISSUES_IN_REVIEW MAX_AGE_NEEDS_SPECIFIED HISTORY_DAYS HISTORY_COMMITS TESTS_BASH_FONCTIONS DOSSIER_TESTS REUSE_SUITE_RESULT"

AGENT_MODELE_DEFAUT=sonnet
AGENT_EFFORT_DEFAUT=medium
MODE_REVUE_DEFAUT=parallele       # unique = un seul code-reviewer ; parallele = trois relecteurs (PRD 006)
NETTOYAGE_APRES_FUSION_DEFAUT=non # règles de l'orchestrateur (PRD 009) : oui ou non ; non = la session propose l'action, sans la faire
BESOIN_FAIT_AUTO_DEFAUT=non
DEMARRAGE_AUTO_DEFAUT=non
AGENTS_SILENCE_MINUTES_DEFAUT=5   # bandeau « Agents actifs » de dashboard.sh
AGENTS_RETRAIT_MINUTES_DEFAUT=60
DASHBOARD_THEME_DEFAUT=clair      # thème de dashboard.sh : clair, sombre ou auto
# Limites de travail en cours, seuils d'âge (jours) et historique lu (PRD 016, RG-01) : entiers décimaux, voir config_entier.
WIP_LIMIT_ISSUES_IN_PROGRESS_DEFAUT=3   # 0 = sans limite
WIP_LIMIT_ISSUES_IN_REVIEW_DEFAUT=3
WIP_LIMIT_NEEDS_IN_PROGRESS_DEFAUT=3
MAX_AGE_ISSUES_IN_PROGRESS_DEFAUT=2     # 0 = sans seuil
MAX_AGE_ISSUES_IN_REVIEW_DEFAUT=1
MAX_AGE_NEEDS_SPECIFIED_DEFAUT=14
HISTORY_DAYS_DEFAUT=90                  # 1 à 3650
HISTORY_COMMITS_DEFAUT=1000             # 1 à 100000
TESTS_BASH_FONCTIONS_DEFAUT="verifier verdict_cas"   # fonctions dont un appel déclare un test dans les .sh (criteres-sans-test.sh)
REUSE_SUITE_RESULT_DEFAUT=yes     # résultat gardé de verify-clean.sh (PRD 013) : yes ou no ; une autre valeur vaut no, avec un avertissement
DOSSIER_TESTS_DEFAUT=             # dossier des tests (criteres-sans-test.sh) ; vide = détection automatique (src/test, tests, test)

# Rappel de release (PRD 019) : fichier de version de develop (chemin relatif à la racine du dépôt, lu par release-en-attente.sh). Vide = pas de rappel.
CONFIG_CLES="$CONFIG_CLES VERSION_FILE"
VERSION_FILE_DEFAUT=

# config_fichier_valeur <fichier> <clé> : affiche la valeur de la clé dans le fichier ; code 1 si le fichier ou la clé est absent.
config_fichier_valeur() {
  [ -f "$1" ] || return 1
  awk -v k="$2" '
    { sub(/\r$/, "") }
    /^[[:space:]]*(#|$)/ { next }
    {
      l = $0; sub(/^[[:space:]]+/, "", l)
      if (index(l, k) != 1) next
      r = substr(l, length(k) + 1)
      if (r !~ /^[[:space:]]*=/) next
      sub(/^[[:space:]]*=[[:space:]]*/, "", r); sub(/[[:space:]]+$/, "", r)
      v = r; trouve = 1
    }
    END { if (trouve) print v; exit !trouve }
  ' "$1"
}

# config_valeur <clé> <défaut> : valeur effective de la clé (variable FACTORY_<clé>, sinon .factory.local.conf, sinon .factory.conf, sinon le défaut).
# Code 64 (message sur stderr) si la clé n'est pas une clé connue.
config_valeur() {
  local cle="$1" defaut="$2" variable="FACTORY_$1"
  case " $CONFIG_CLES " in
    *" $cle "*) ;;
    *) echo "Clé de configuration inconnue : $cle" >&2; return 64 ;;
  esac
  if [ -n "${!variable+x}" ]; then printf '%s\n' "${!variable}"; return 0; fi
  config_fichier_valeur .factory.local.conf "$cle" && return 0
  config_fichier_valeur .factory.conf "$cle" && return 0
  printf '%s\n' "$defaut"
}

# config_valeur_exacte <clé> <défaut> : comme config_valeur, mais range la valeur dans la variable CONFIG_VALEUR (et non sur la sortie standard) : une
# substitution de commande retirerait les sauts de ligne finaux d'une valeur hostile (« unique » suivi d'un saut de ligne), qui doit rester invalide.
config_valeur_exacte() {
  local brut
  brut="$(config_valeur "$1" "$2"; printf x)"
  CONFIG_VALEUR="${brut%x}"; CONFIG_VALEUR="${CONFIG_VALEUR%$'\n'}" # le retour à la ligne ajouté par config_valeur
}

# config_mode_revue : affiche le mode de revue (MODE_REVUE) : exactement « unique » ou « parallele » (défaut), sinon code 64.
# La valeur est une donnée non fiable : comparée comme texte, jamais évaluée ni recopiée dans le message (vide, casse et espaces refusés).
config_mode_revue() {
  config_valeur_exacte MODE_REVUE "$MODE_REVUE_DEFAUT"
  case "$CONFIG_VALEUR" in
    unique|parallele) printf '%s\n' "$CONFIG_VALEUR" ;;
    *) echo "MODE_REVUE invalide : unique ou parallele attendu (voir .factory.conf, .factory.local.conf, FACTORY_MODE_REVUE)." >&2; return 64 ;;
  esac
}

# config_oui_non <clé> : affiche la valeur de NETTOYAGE_APRES_FUSION, BESOIN_FAIT_AUTO ou DEMARRAGE_AUTO : exactement « oui » ou « non » (défaut : non,
# clé absente comprise), sinon code 64. Même règle que config_mode_revue : la valeur est une donnée non fiable, comparée comme texte, jamais évaluée
# ni recopiée dans le message (vide, casse, espaces, saut de ligne et valeur multi-mots refusés). Sûr par défaut : une valeur invalide n'est jamais « oui ».
config_oui_non() {
  local defaut="${1}_DEFAUT"
  case "$1" in NETTOYAGE_APRES_FUSION|BESOIN_FAIT_AUTO|DEMARRAGE_AUTO) ;; *) echo "Clé oui/non inconnue : $1" >&2; return 64 ;; esac
  config_valeur_exacte "$1" "${!defaut}"
  case "$CONFIG_VALEUR" in
    oui|non) printf '%s\n' "$CONFIG_VALEUR" ;;
    *) echo "$1 invalide : oui ou non attendu (voir .factory.conf, .factory.local.conf, FACTORY_$1)." >&2; return 64 ;;
  esac
}

# config_entier <clé> <min> <max> : met dans CONFIG_ENTIER la valeur de la clé (défaut : <clé>_DEFAUT), un entier décimal entre <min> et <max> ; sinon écrit sur la sortie
# d'erreur « <clé> invalide : entier entre <min> et <max> attendu (voir .factory.conf, .factory.local.conf, FACTORY_<clé>). » et rend 64 (échec fermé : jamais lue comme 0
# ni comme le défaut). La valeur est une donnée non fiable : jamais évaluée ni recopiée dans le message, vérifiée comme texte AVANT tout calcul (chiffres ASCII seuls,
# sans zéro initial sauf « 0 », longueur au plus celle de <max> : aucun dépassement arithmétique). Vide, signe, espace, saut de ligne, retour chariot, chiffre non ASCII refusés.
config_entier() {
  local LC_ALL=C cle="$1" min="$2" max="$3" defaut="${1}_DEFAUT" valeur
  CONFIG_ENTIER=""
  config_valeur_exacte "$cle" "${!defaut}" || return 64
  valeur="$CONFIG_VALEUR"
  case "$valeur" in
    ''|*[!0-9]*) ;;
    0?*) ;;
    *) if [ "${#valeur}" -le "${#max}" ] && [ "$valeur" -ge "$min" ] && [ "$valeur" -le "$max" ]; then CONFIG_ENTIER="$valeur"; return 0; fi ;;
  esac
  echo "$cle invalide : entier entre $min et $max attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." >&2
  return 64
}

# config_tests_bash_fonctions : affiche les noms de fonctions de test bash (TESTS_BASH_FONCTIONS), un par ligne, validés.
# La valeur est une donnée non fiable : elle n'est ni évaluée ni recopiée dans le message. Elle est validée AVANT tout usage, au caractère près
# (aucune coupure sur les sauts de ligne ou tabulations) : 1 à 20 noms séparés par des espaces, chacun [A-Za-z_][A-Za-z0-9_]* de 64 caractères au plus.
# Code 64 (message sur stderr) sinon ; la valeur remplace le défaut, elle ne s'y ajoute pas.
config_tests_bash_fonctions() {
  local LC_ALL=C brut valeur nom noms n=0 refus
  refus="TESTS_BASH_FONCTIONS invalide : 1 à 20 noms séparés par des espaces, chacun de 64 caractères au plus parmi A-Z a-z 0-9 _ et ne commençant pas par un chiffre (voir .factory.conf, .factory.local.conf, FACTORY_TESTS_BASH_FONCTIONS)."
  # Sentinelle « x » : la substitution de commande ne retire pas les sauts de ligne finaux de la valeur (ils la rendent invalide).
  brut="$(config_valeur TESTS_BASH_FONCTIONS "$TESTS_BASH_FONCTIONS_DEFAUT"; printf x)" || return 64
  valeur="${brut%x}"; valeur="${valeur%$'\n'}"
  case "$valeur" in *[!A-Za-z0-9_\ ]*) echo "$refus" >&2; return 64 ;; esac
  noms=()
  IFS=' ' read -r -a noms <<< "$valeur"
  for nom in ${noms[@]+"${noms[@]}"}; do
    n=$((n + 1))
    case "$nom" in [0-9]*) echo "$refus" >&2; return 64 ;; esac
    [ "${#nom}" -le 64 ] || { echo "$refus" >&2; return 64; }
  done
  { [ "$n" -ge 1 ] && [ "$n" -le 20 ]; } || { echo "$refus" >&2; return 64; }
  printf '%s\n' "${noms[@]}"
}

# config_dossier_tests : affiche le dossier des tests (DOSSIER_TESTS), vide si rien n'est réglé (= détection automatique, faite par l'appelant).
# Ordre, du plus fort au plus faible : variable DOSSIER_TESTS (sans préfixe, historique ; vide = non définie), FACTORY_DOSSIER_TESTS,
# .factory.local.conf, .factory.conf, détection. Ailleurs qu'ici une valeur vide d'une source l'emporte (config_valeur) : la variable
# non préfixée fait exception pour qu'un usage existant (DOSSIER_TESTS= vide) ne change pas. La valeur est un chemin, jamais évalué.
config_dossier_tests() {
  if [ -n "${DOSSIER_TESTS:-}" ]; then printf '%s\n' "$DOSSIER_TESTS"; return 0; fi
  config_valeur DOSSIER_TESTS "$DOSSIER_TESTS_DEFAUT"
}

# Limites de travail en cours (PRD 016, RG-01 à RG-04), partagées par statuts.sh (avis A19) et dashboard.sh (titres des colonnes).
# colonne_limite <issue|besoin> <statut> : met dans $limite la limite de travail en cours de cette colonne (RG-04) ; code 1 si la colonne n'est pas limitée. Une clé désigne
# la colonne par le nom de statut qu'elle porte (RG-01) : appelée avec les noms de la table, une colonne renommée ou retirée n'a plus de limite (aucun effet, aucune erreur).
colonne_limite() {
  case "$1 $2" in
    "issue En cours") limite="$limite_issues_en_cours" ;;
    "issue En revue") limite="$limite_issues_en_revue" ;;
    "besoin En cours") limite="$limite_besoins_en_cours" ;;
    *) return 1 ;;
  esac
}

# limites_lire : les trois limites de travail en cours (RG-01), validées avant toute lecture ; une valeur refusée arrête la commande (code 64, RG-02).
limites_lire() {
  config_entier WIP_LIMIT_ISSUES_IN_PROGRESS 0 999 || exit 64; limite_issues_en_cours="$CONFIG_ENTIER"
  config_entier WIP_LIMIT_ISSUES_IN_REVIEW 0 999 || exit 64; limite_issues_en_revue="$CONFIG_ENTIER"
  config_entier WIP_LIMIT_NEEDS_IN_PROGRESS 0 999 || exit 64; limite_besoins_en_cours="$CONFIG_ENTIER"
}

# Seuils d'âge des cartes et historique lu (PRD 016, RG-01, RG-02, RG-19, RG-20), lus par dashboard.sh seul (statuts.sh et etat-issues.sh ne les lisent pas, RG-03).
# colonne_seuil <issue|besoin> <statut> : met dans $seuil le seuil d'âge, en jours, de cette colonne (issues En cours, issues En revue, besoins Spécifié) ; code 1 si la colonne n'a pas
# de seuil (les besoins En cours et En revue n'en ont pas, Q-02). Comme colonne_limite, une clé désigne la colonne par le nom de statut qu'elle porte.
colonne_seuil() {
  case "$1 $2" in
    "issue En cours") seuil="$age_max_issues_en_cours" ;;
    "issue En revue") seuil="$age_max_issues_en_revue" ;;
    "besoin Spécifié") seuil="$age_max_besoins_specifie" ;;
    *) return 1 ;;
  esac
}

# ages_lire : les trois seuils d'âge (0 à 999, 0 = sans seuil) et les deux bornes de l'historique (HISTORY_DAYS 1 à 3650, HISTORY_COMMITS 1 à 100000), validés avant toute lecture
# de Git : une valeur refusée arrête la commande (code 64, RG-02) ; les bornes ne sont transmises à Git qu'après cette validation.
ages_lire() {
  config_entier MAX_AGE_ISSUES_IN_PROGRESS 0 999 || exit 64; age_max_issues_en_cours="$CONFIG_ENTIER"
  config_entier MAX_AGE_ISSUES_IN_REVIEW 0 999 || exit 64; age_max_issues_en_revue="$CONFIG_ENTIER"
  config_entier MAX_AGE_NEEDS_SPECIFIED 0 999 || exit 64; age_max_besoins_specifie="$CONFIG_ENTIER"
  config_entier HISTORY_DAYS 1 3650 || exit 64; historique_jours="$CONFIG_ENTIER"
  config_entier HISTORY_COMMITS 1 100000 || exit 64; historique_commits="$CONFIG_ENTIER"
}
