#!/usr/bin/env bash
# Bibliothèque partagée (à sourcer, pas à exécuter) : configuration de la factory pour le projet courant (répertoire courant = racine du projet).
# Trois niveaux, du moins au plus prioritaire :
#   1. .factory.conf        versionné, créé par init-projet.sh (valeurs communes à l'équipe) ;
#   2. .factory.local.conf  ignoré par git (valeurs personnelles : adresse de notification...) ;
#   3. variable d'environnement FACTORY_<CLÉ> (ex. FACTORY_MAX_REVIEW_ITERATIONS).
# Un niveau qui définit une clé l'emporte, même avec une valeur vide (une variable d'environnement compte dès qu'elle est définie).
# SÉCURITÉ : ces fichiers ne sont JAMAIS sourcés ni évalués. Ils sont lus comme des lignes « CLÉ=valeur » : seules les clés connues
# (CONFIG_CLES) sont prises, lignes vides et commentaires (#) ignorés. Indentation et espaces autour de « = » tolérés (« CLÉ = valeur ») :
# une ligne mal formatée ne doit pas être ignorée en silence. Valeur = ce qui suit le premier « = », sans ses espaces de bord ni le retour
# chariot final (fichier édité sous Windows), sinon telle quelle (pas de guillemets retirés, aucune expansion de $(...), `...` ni de variable).
# Si une clé apparaît plusieurs fois, la dernière gagne.
# Noms (PRD 020) : chaque clé a un nom anglais ; l'ancien nom français reste lu jusqu'à la prochaine version majeure (CONFIG_CORRESPONDANCE, une seule table).
# À chaque niveau, le nouveau nom est lu d'abord, puis l'ancien ; une valeur prise sous l'ancien nom écrit un avertissement d'une ligne (config_avertir).
# Compatible bash 3.2 (macOS).

# Table de correspondance « ANCIEN NOUVEAU », une ligne par clé livrée, définie une seule fois (PRD 020, RG-01) : l'ordre est celui de l'affichage de config-factory.sh.
# Les clés nées en anglais (WIP_LIMIT_*, MAX_AGE_*, HISTORY_*, REUSE_SUITE_RESULT, VERSION_FILE) n'ont pas d'ancien nom : elles ne figurent pas ici.
CONFIG_CORRESPONDANCE="AGENT_MODELE AGENT_MODEL
AGENT_EFFORT AGENT_EFFORT
AGENT_MODELE_CONFORMITE AGENT_MODEL_COMPLIANCE
AGENT_EFFORT_CONFORMITE AGENT_EFFORT_COMPLIANCE
AGENT_MODELE_QUALITE AGENT_MODEL_QUALITY
AGENT_EFFORT_QUALITE AGENT_EFFORT_QUALITY
AGENT_MODELE_SECURITE AGENT_MODEL_SECURITY
AGENT_EFFORT_SECURITE AGENT_EFFORT_SECURITY
MODE_REVUE REVIEW_MODE
MAX_ITERATIONS_REVUE MAX_REVIEW_ITERATIONS
MAX_CRITERES_ISSUE MAX_CRITERIA_PER_ISSUE
NETTOYAGE_APRES_FUSION CLEANUP_AFTER_MERGE
BESOIN_FAIT_AUTO AUTO_CLOSE_NEED
DEMARRAGE_AUTO AUTO_START
NOTIFICATION_COMMANDE NOTIFICATION_COMMAND
NOTIFICATION_DESTINATAIRE NOTIFICATION_RECIPIENT
NOTIFICATION_EXPEDITEUR NOTIFICATION_SENDER
FIN_ISSUE_ARGUMENTS END_ISSUE_BUILD_ARGUMENTS
FIN_ISSUE_IGNORES_AUTORISES END_ISSUE_ALLOWED_SKIPPED_TESTS
AGENTS_SILENCE_MINUTES AGENTS_SILENCE_MINUTES
AGENTS_RETRAIT_MINUTES AGENTS_REMOVAL_MINUTES
DASHBOARD_THEME DASHBOARD_THEME
TESTS_BASH_FONCTIONS BASH_TEST_FUNCTIONS
DOSSIER_TESTS TESTS_DIR"

# Clés connues (noms anglais), dans l'ordre d'affichage de config-factory.sh.
CONFIG_CLES="AGENT_MODEL AGENT_EFFORT AGENT_MODEL_COMPLIANCE AGENT_EFFORT_COMPLIANCE AGENT_MODEL_QUALITY AGENT_EFFORT_QUALITY AGENT_MODEL_SECURITY AGENT_EFFORT_SECURITY REVIEW_MODE MAX_REVIEW_ITERATIONS MAX_CRITERIA_PER_ISSUE CLEANUP_AFTER_MERGE AUTO_CLOSE_NEED AUTO_START NOTIFICATION_COMMAND NOTIFICATION_RECIPIENT NOTIFICATION_SENDER END_ISSUE_BUILD_ARGUMENTS END_ISSUE_ALLOWED_SKIPPED_TESTS AGENTS_SILENCE_MINUTES AGENTS_REMOVAL_MINUTES DASHBOARD_THEME WIP_LIMIT_ISSUES_IN_PROGRESS WIP_LIMIT_ISSUES_IN_REVIEW WIP_LIMIT_NEEDS_IN_PROGRESS MAX_AGE_ISSUES_IN_PROGRESS MAX_AGE_ISSUES_IN_REVIEW MAX_AGE_NEEDS_SPECIFIED HISTORY_DAYS HISTORY_COMMITS BASH_TEST_FUNCTIONS TESTS_DIR REUSE_SUITE_RESULT"

AGENT_MODEL_DEFAUT=sonnet
AGENT_EFFORT_DEFAUT=medium
REVIEW_MODE_DEFAUT=parallel       # single = un seul code-reviewer ; parallel = trois relecteurs (PRD 006)
CLEANUP_AFTER_MERGE_DEFAUT=no # règles de l'orchestrateur (PRD 009) : yes ou no ; no = la session propose l'action, sans la faire
AUTO_CLOSE_NEED_DEFAUT=no
AUTO_START_DEFAUT=no
AGENTS_SILENCE_MINUTES_DEFAUT=5   # bandeau « Agents actifs » de dashboard.sh
AGENTS_REMOVAL_MINUTES_DEFAUT=60
DASHBOARD_THEME_DEFAUT=light      # thème de dashboard.sh : light, dark ou auto
# Limites de travail en cours, seuils d'âge (jours) et historique lu (PRD 016, RG-01) : entiers décimaux, voir config_entier.
WIP_LIMIT_ISSUES_IN_PROGRESS_DEFAUT=3   # 0 = sans limite
WIP_LIMIT_ISSUES_IN_REVIEW_DEFAUT=3
WIP_LIMIT_NEEDS_IN_PROGRESS_DEFAUT=3
MAX_AGE_ISSUES_IN_PROGRESS_DEFAUT=2     # 0 = sans seuil
MAX_AGE_ISSUES_IN_REVIEW_DEFAUT=1
MAX_AGE_NEEDS_SPECIFIED_DEFAUT=14
HISTORY_DAYS_DEFAUT=90                  # 1 à 3650
HISTORY_COMMITS_DEFAUT=1000             # 1 à 100000
BASH_TEST_FUNCTIONS_DEFAUT="verifier verdict_cas"   # fonctions dont un appel déclare un test dans les .sh (criteres-sans-test.sh)
REUSE_SUITE_RESULT_DEFAUT=yes     # résultat gardé de verify-clean.sh (PRD 013) : yes ou no ; une autre valeur vaut no, avec un avertissement
TESTS_DIR_DEFAUT=             # dossier des tests (criteres-sans-test.sh) ; vide = détection automatique (src/test, tests, test)

# Valeurs fixes (PRD 020, RG-08 et RG-09), une seule table « CLÉ ancienne nouvelle » : la nouvelle valeur (anglaise) est acceptée telle quelle ; l'ancienne valeur exacte
# (casse comprise) est traduite avec un avertissement (config_fixe_traduire). Une ligne dont l'ancienne et la nouvelle valeur sont égales (auto) n'a rien à traduire.
# END_ISSUE_ALLOWED_SKIPPED_TESTS accepte aussi vide et un entier : ils ne sont pas des valeurs fixes et restent l'affaire de fin-issue.sh.
CONFIG_VALEURS="CLEANUP_AFTER_MERGE oui yes
CLEANUP_AFTER_MERGE non no
AUTO_CLOSE_NEED oui yes
AUTO_CLOSE_NEED non no
AUTO_START oui yes
AUTO_START non no
REVIEW_MODE unique single
REVIEW_MODE parallele parallel
DASHBOARD_THEME clair light
DASHBOARD_THEME sombre dark
DASHBOARD_THEME auto auto
END_ISSUE_ALLOWED_SKIPPED_TESTS inconnu unknown"

# Rappel de release (PRD 019) : fichier de version de develop (chemin relatif à la racine du dépôt, lu par release-en-attente.sh). Vide = pas de rappel.
CONFIG_CLES="$CONFIG_CLES VERSION_FILE"
VERSION_FILE_DEFAUT=

# Suite en conteneur (PRD 035) : clés nées en anglais, sans ancien nom.
CONFIG_CLES="$CONFIG_CLES CONTAINER_SUITE CONTAINER_SUITE_CPUS CONTAINER_SUITE_MEMORY CONTAINER_SUITE_TIMEOUT CONTAINER_SUITE_ENGINE CONTAINER_SUITE_MAX" # CONTAINER_SUITE_MAX (PRD 041) : en dernier
CONTAINER_SUITE_DEFAUT=no         # yes ou no : la suite complète dans un conteneur jetable
CONTAINER_SUITE_CPUS_DEFAUT=4     # processeurs du conteneur, 1 à 64
CONTAINER_SUITE_MEMORY_DEFAUT=3g  # mémoire du conteneur, de 512m à 256g
CONTAINER_SUITE_TIMEOUT_DEFAUT=60 # durée maximale d'une suite en minutes, 1 à 720
CONTAINER_SUITE_ENGINE_DEFAUT=auto # moteur : auto, docker ou podman
CONTAINER_SUITE_MAX_DEFAUT=2      # suites en conteneur en même temps, 1 à 3 (PRD 041)
# Découpage de la suite en parties (PRD 043) : deux clés de plus, affichées en dernier.
CONFIG_CLES="$CONFIG_CLES CONTAINER_SUITE_SPLIT CONTAINER_SUITE_PARTS"
CONTAINER_SUITE_SPLIT_DEFAUT=no   # yes ou no : la suite complète en plusieurs parties
CONTAINER_SUITE_PARTS_DEFAUT=2    # nombre de parties, 2 ou 3, au plus CONTAINER_SUITE_MAX si le découpage est allumé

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

# config_resoudre <nom> : range dans CONFIG_NOUVEAU le nom anglais et dans CONFIG_ANCIEN l'ancien nom français (vide si la clé n'en a pas, ou s'il est identique)
# d'une clé connue, désignée par l'un ou l'autre de ses noms (égalité exacte : ni préfixe, ni suffixe, ni autre casse). Code 1 si le nom n'est pas celui d'une clé connue.
config_resoudre() {
  local ancien nouveau
  CONFIG_NOUVEAU=""; CONFIG_ANCIEN=""
  while read -r ancien nouveau; do
    if [ "$1" = "$ancien" ] || [ "$1" = "$nouveau" ]; then
      CONFIG_NOUVEAU="$nouveau"; [ "$ancien" = "$nouveau" ] || CONFIG_ANCIEN="$ancien"
      return 0
    fi
  done <<< "$CONFIG_CORRESPONDANCE"
  case " $CONFIG_CLES " in *" $1 "*) CONFIG_NOUVEAU="$1"; return 0 ;; esac
  return 1
}

# Avertissements de transition (PRD 020, RG-05) : sur la sortie d'erreur, une ligne par ancien nom et par source au plus, par commande (CONFIG_AVERTIS les retient).
# Jamais une valeur : seulement des noms de la table.
CONFIG_AVERTIS=""
# config_avertir <ancien> <nouveau> <source> <obsolete|ignoree>
config_avertir() {
  local marque="|$1|$3|"
  case "$CONFIG_AVERTIS" in *"$marque"*) return 0 ;; esac
  CONFIG_AVERTIS="$CONFIG_AVERTIS$marque"
  case "$4" in
    obsolete) printf 'AVERTISSEMENT : clé %s obsolète (%s) : renommez-la %s (scripts/migrer-config.sh)\n' "$1" "$3" "$2" >&2 ;;
    ignoree) printf 'AVERTISSEMENT : clé %s ignorée (%s) : %s y est aussi définie, supprimez %s\n' "$1" "$3" "$2" "$1" >&2 ;;
  esac
}

# config_avertir_valeur <clé> <ancienne> <nouvelle> : ligne de RG-09, une fois par clé et par commande ; seules des valeurs de la table CONFIG_VALEURS y sont recopiées.
config_avertir_valeur() {
  local marque="|valeur|$1|"
  case "$CONFIG_AVERTIS" in *"$marque"*) return 0 ;; esac
  CONFIG_AVERTIS="$CONFIG_AVERTIS$marque"
  printf 'AVERTISSEMENT : valeur %s obsolète pour %s : écrivez %s\n' "$2" "$1" "$3" >&2
}

# config_fixe_traduire <clé> <valeur> : met dans CONFIG_FIXE la valeur anglaise de <valeur> (clé désignée par son nom anglais) ; code 0 si <valeur> est une valeur anglaise de la table
# ou, avec l'avertissement de RG-09, une ancienne valeur exacte ; code 1 sinon (CONFIG_FIXE vide). Égalité exacte, comme texte : vide, casse, espaces et saut de ligne sont refusés,
# la valeur n'est jamais évaluée. Ne s'appelle pas dans une substitution de commande : l'avertissement doit rester dédupliqué dans le shell appelant.
config_fixe_traduire() {
  local cle ancien nouveau trouve="" ancienne=""
  CONFIG_FIXE=""
  while read -r cle ancien nouveau; do
    [ "$cle" = "$1" ] || continue
    if [ "$2" = "$nouveau" ]; then CONFIG_FIXE="$nouveau"; return 0; fi
    if [ "$2" = "$ancien" ]; then trouve="$nouveau"; ancienne="$ancien"; fi
  done <<< "$CONFIG_VALEURS"
  [ -n "$trouve" ] || return 1
  config_avertir_valeur "$1" "$ancienne" "$trouve"
  CONFIG_FIXE="$trouve"
}

# config_lire <clé> <défaut> : range la valeur effective de la clé dans CONFIG_VALEUR (variable FACTORY_<clé>, sinon .factory.local.conf, sinon .factory.conf, sinon le défaut).
# La clé se désigne par son nom anglais ou son ancien nom. À chaque niveau, le nouveau nom est lu d'abord, puis l'ancien (une valeur vide présente compte) ; un niveau plus
# prioritaire l'emporte quel que soit le nom employé. Valeur prise sous l'ancien nom, ou ancien nom présent en même temps que le nouveau au même niveau : avertissement.
# Code 64 (message sur stderr) si la clé n'est pas une clé connue.
config_lire() {
  local nouveau ancien variable_n variable_o fichier v
  config_resoudre "$1" || { echo "Clé de configuration inconnue : $1" >&2; CONFIG_VALEUR=""; return 64; }
  nouveau="$CONFIG_NOUVEAU"; ancien="$CONFIG_ANCIEN"; variable_n="FACTORY_$nouveau"; variable_o="FACTORY_$ancien"
  if [ -n "${!variable_n+x}" ]; then
    CONFIG_VALEUR="${!variable_n}"
    [ -z "$ancien" ] || [ -z "${!variable_o+x}" ] || config_avertir "$ancien" "$nouveau" "variable $variable_o" ignoree
    return 0
  fi
  if [ -n "$ancien" ] && [ -n "${!variable_o+x}" ]; then
    CONFIG_VALEUR="${!variable_o}"; config_avertir "$ancien" "$nouveau" "variable $variable_o" obsolete; return 0
  fi
  for fichier in .factory.local.conf .factory.conf; do
    if v="$(config_fichier_valeur "$fichier" "$nouveau")"; then
      CONFIG_VALEUR="$v"
      [ -z "$ancien" ] || ! config_fichier_valeur "$fichier" "$ancien" >/dev/null || config_avertir "$ancien" "$nouveau" "$fichier" ignoree
      return 0
    fi
    if [ -n "$ancien" ] && v="$(config_fichier_valeur "$fichier" "$ancien")"; then
      CONFIG_VALEUR="$v"; config_avertir "$ancien" "$nouveau" "$fichier" obsolete; return 0
    fi
  done
  CONFIG_VALEUR="$2"
}

# config_valeur <clé> <défaut> : affiche la valeur effective de la clé (voir config_lire). Les sauts de ligne finaux d'une valeur sont perdus par la substitution de commande
# de l'appelant ; config_valeur_exacte les garde.
config_valeur() {
  config_lire "$1" "$2" || return $?
  printf '%s\n' "$CONFIG_VALEUR"
}

# config_valeur_exacte <clé> <défaut> : comme config_valeur, mais range la valeur dans la variable CONFIG_VALEUR (et non sur la sortie standard) : une
# substitution de commande retirerait les sauts de ligne finaux d'une valeur hostile (« unique » suivi d'un saut de ligne), qui doit rester invalide.
config_valeur_exacte() {
  config_lire "$1" "$2"
}

# config_mode_revue : affiche le mode de revue (REVIEW_MODE) : exactement « single » ou « parallel » (défaut), sinon code 64 ; les anciennes valeurs exactes « unique » et
# « parallele » valent leur traduction, avec l'avertissement de RG-09 (config_fixe_traduire). La valeur est une donnée non fiable : comparée comme texte, jamais évaluée ni
# recopiée dans le message (vide, casse, espaces et saut de ligne refusés).
config_mode_revue() {
  config_valeur_exacte REVIEW_MODE "$REVIEW_MODE_DEFAUT" || return $?
  config_fixe_traduire REVIEW_MODE "$CONFIG_VALEUR" || { echo "REVIEW_MODE invalide : single ou parallel attendu (voir .factory.conf, .factory.local.conf, FACTORY_REVIEW_MODE)." >&2; return 64; }
  printf '%s\n' "$CONFIG_FIXE"
}

# config_oui_non <clé> : affiche la valeur de CLEANUP_AFTER_MERGE, AUTO_CLOSE_NEED ou AUTO_START (désignées par leur nom anglais ou leur ancien nom) : exactement « yes » ou « no »
# (défaut : no, clé absente comprise), sinon code 64 ; les anciennes valeurs exactes « oui » et « non » valent leur traduction, avec l'avertissement de RG-09. Même règle que
# config_mode_revue : la valeur est une donnée non fiable, comparée comme texte, jamais évaluée ni recopiée dans le message (vide, casse, espaces, saut de ligne et valeur multi-mots
# refusés). Sûr par défaut : une valeur invalide n'est jamais « yes ».
config_oui_non() {
  local defaut cle
  config_resoudre "$1" || { echo "Clé yes/no inconnue : $1" >&2; return 64; }
  cle="$CONFIG_NOUVEAU"; defaut="${cle}_DEFAUT"
  case "$cle" in CLEANUP_AFTER_MERGE|AUTO_CLOSE_NEED|AUTO_START) ;; *) echo "Clé yes/no inconnue : $1" >&2; return 64 ;; esac
  config_valeur_exacte "$cle" "${!defaut}" || return $?
  config_fixe_traduire "$cle" "$CONFIG_VALEUR" || { echo "$cle invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_$cle)." >&2; return 64; }
  printf '%s\n' "$CONFIG_FIXE"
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

# config_tests_bash_fonctions : affiche les noms de fonctions de test bash (BASH_TEST_FUNCTIONS), un par ligne, validés.
# La valeur est une donnée non fiable : elle n'est ni évaluée ni recopiée dans le message. Elle est validée AVANT tout usage, au caractère près
# (aucune coupure sur les sauts de ligne ou tabulations) : 1 à 20 noms séparés par des espaces, chacun [A-Za-z_][A-Za-z0-9_]* de 64 caractères au plus.
# Code 64 (message sur stderr) sinon ; la valeur remplace le défaut, elle ne s'y ajoute pas.
config_tests_bash_fonctions() {
  local LC_ALL=C valeur nom noms n=0 refus
  refus="BASH_TEST_FUNCTIONS invalide : 1 à 20 noms séparés par des espaces, chacun de 64 caractères au plus parmi A-Z a-z 0-9 _ et ne commençant pas par un chiffre (voir .factory.conf, .factory.local.conf, FACTORY_BASH_TEST_FUNCTIONS)."
  # config_valeur_exacte garde les sauts de ligne finaux de la valeur (ils la rendent invalide).
  config_valeur_exacte BASH_TEST_FUNCTIONS "$BASH_TEST_FUNCTIONS_DEFAUT" || return 64
  valeur="$CONFIG_VALEUR"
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

# config_dossier_tests : affiche le dossier des tests (TESTS_DIR, ancien nom DOSSIER_TESTS), vide si rien n'est réglé (= détection automatique, faite par l'appelant).
# Ordre, du plus fort au plus faible : variable TESTS_DIR puis variable DOSSIER_TESTS (sans préfixe, historique ; vide = non définie), FACTORY_TESTS_DIR puis
# FACTORY_DOSSIER_TESTS, .factory.local.conf, .factory.conf, détection. Ailleurs qu'ici une valeur vide d'une source l'emporte (config_valeur) : les variables
# non préfixées font exception pour qu'un usage existant (DOSSIER_TESTS= vide) ne change pas. La valeur est un chemin, jamais évalué.
config_dossier_tests() {
  if [ -n "${TESTS_DIR:-}" ]; then
    [ -z "${DOSSIER_TESTS:-}" ] || config_avertir DOSSIER_TESTS TESTS_DIR "variable DOSSIER_TESTS" ignoree
    printf '%s\n' "$TESTS_DIR"; return 0
  fi
  if [ -n "${DOSSIER_TESTS:-}" ]; then
    config_avertir DOSSIER_TESTS TESTS_DIR "variable DOSSIER_TESTS" obsolete
    printf '%s\n' "$DOSSIER_TESTS"; return 0
  fi
  config_valeur TESTS_DIR "$TESTS_DIR_DEFAUT"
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

# config_conteneur_memoire : valide CONTAINER_SUITE_MEMORY : 1 à 4 chiffres sans zéro initial suivis de m (Mo) ou g (Go), de 512m à 256g. Sinon une ligne sans la valeur, code 64.
config_conteneur_memoire() {
  local LC_ALL=C forme='^([1-9][0-9]{0,3})([mg])$'
  config_valeur_exacte CONTAINER_SUITE_MEMORY "$CONTAINER_SUITE_MEMORY_DEFAUT" || return 64
  if [[ "$CONFIG_VALEUR" =~ $forme ]]; then
    case "${BASH_REMATCH[2]}" in
      m) [ "${BASH_REMATCH[1]}" -ge 512 ] && return 0 ;; # 4 chiffres au plus : toujours sous 256 Go
      g) [ "${BASH_REMATCH[1]}" -le 256 ] && return 0 ;; # 1g dépasse déjà 512 Mo
    esac
  fi
  echo "CONTAINER_SUITE_MEMORY invalide : 1 à 4 chiffres sans zéro initial suivis de m ou g, de 512m à 256g, attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MEMORY)." >&2
  return 64
}

# config_conteneur_max : valide CONTAINER_SUITE_MAX (PRD 041, RG-01, RG-02) : entier en chiffres, sans signe ni zéro initial, de 1 à 3 ; met la valeur dans CONFIG_MAX.
# Sinon une ligne sans la valeur, code 64. Même discipline de lecture que les autres clés (texte, jamais évalué). La limite haute est CONTAINER_SUITE_MAX_LIMITE.
CONTAINER_SUITE_MAX_LIMITE=3
config_conteneur_max() {
  local LC_ALL=C
  CONFIG_MAX=""
  config_valeur_exacte CONTAINER_SUITE_MAX "$CONTAINER_SUITE_MAX_DEFAUT" || return 64
  case "$CONFIG_VALEUR" in
    [1-9]) [ "$CONFIG_VALEUR" -le "$CONTAINER_SUITE_MAX_LIMITE" ] && { CONFIG_MAX="$CONFIG_VALEUR"; return 0; } ;;
  esac
  echo "CONTAINER_SUITE_MAX invalide : entier de 1 à $CONTAINER_SUITE_MAX_LIMITE attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_MAX)." >&2
  return 64
}

# config_conteneur_decoupage : après config_conteneur_max (CONFIG_MAX), valide CONTAINER_SUITE_SPLIT (yes ou no) et CONTAINER_SUITE_PARTS (2 ou 3), découpage coupé compris
# (PRD 043, RG-01 à RG-03), puis, découpage allumé seulement, que les parties tiennent dans le maximum (RG-11 : refusé, jamais ramené au maximum). Met les valeurs dans
# CONFIG_DECOUPAGE et CONFIG_PARTIES. Sinon une ligne sans la valeur, code 64. Même discipline de lecture que les autres clés (texte, jamais évalué).
config_conteneur_decoupage() {
  CONFIG_DECOUPAGE=""; CONFIG_PARTIES=""
  config_valeur_exacte CONTAINER_SUITE_SPLIT "$CONTAINER_SUITE_SPLIT_DEFAUT" || return 64
  case "$CONFIG_VALEUR" in
    yes|no) CONFIG_DECOUPAGE="$CONFIG_VALEUR" ;;
    *) echo "CONTAINER_SUITE_SPLIT invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_SPLIT)." >&2; return 64 ;;
  esac
  config_valeur_exacte CONTAINER_SUITE_PARTS "$CONTAINER_SUITE_PARTS_DEFAUT" || return 64
  case "$CONFIG_VALEUR" in
    2|3) CONFIG_PARTIES="$CONFIG_VALEUR" ;;
    *) echo "CONTAINER_SUITE_PARTS invalide : 2 ou 3 attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_PARTS)." >&2; return 64 ;;
  esac
  [ "$CONFIG_DECOUPAGE" = no ] || [ "$CONFIG_PARTIES" -le "$CONFIG_MAX" ] || { echo "CONTAINER_SUITE_PARTS invalide : au plus CONTAINER_SUITE_MAX (voir .factory.conf, .factory.local.conf)." >&2; return 64; }
}

# config_conteneur_lire : lit et valide les huit clés de la suite en conteneur (PRD 035, RG-06 à RG-08) ; met dans CONFIG_SUITE la valeur de CONTAINER_SUITE (yes ou no),
# dans CONFIG_MOTEUR celle de CONTAINER_SUITE_ENGINE (auto, docker ou podman), dans CONFIG_CPUS, CONFIG_MEMOIRE et CONFIG_DUREE (minutes) les trois autres, dans CONFIG_MAX celle de CONTAINER_SUITE_MAX (1 à 3), dans CONFIG_DECOUPAGE et CONFIG_PARTIES celles du découpage (config_conteneur_decoupage).
# Une seule valeur invalide suffit : une ligne sur la sortie d'erreur, qui ne la recopie pas, et code 64 (échec fermé : jamais lue comme le défaut, comme yes ni comme no).
# Valeurs exactes, sans ancienne valeur à traduire (« oui » est refusé) ; données non fiables, comparées comme texte, jamais évaluées.
# Dans le conteneur de suite (FACTORY_EN_CONTENEUR=1, RG-20), CONFIG_SUITE vaut « no », clés validées comme ailleurs : aucune suite n'y relance un conteneur.
config_conteneur_lire() {
  CONFIG_SUITE=""; CONFIG_MOTEUR=""; CONFIG_CPUS=""; CONFIG_MEMOIRE=""; CONFIG_DUREE=""; CONFIG_MAX=""
  config_valeur_exacte CONTAINER_SUITE "$CONTAINER_SUITE_DEFAUT" || return 64
  case "$CONFIG_VALEUR" in
    yes|no) CONFIG_SUITE="$CONFIG_VALEUR" ;;
    *) echo "CONTAINER_SUITE invalide : yes ou no attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE)." >&2; return 64 ;;
  esac
  config_entier CONTAINER_SUITE_CPUS 1 64 || return 64; CONFIG_CPUS="$CONFIG_ENTIER"
  config_conteneur_memoire || return 64; CONFIG_MEMOIRE="$CONFIG_VALEUR"
  config_entier CONTAINER_SUITE_TIMEOUT 1 720 || return 64; CONFIG_DUREE="$CONFIG_ENTIER"
  config_valeur_exacte CONTAINER_SUITE_ENGINE "$CONTAINER_SUITE_ENGINE_DEFAUT" || return 64
  case "$CONFIG_VALEUR" in
    auto|docker|podman) CONFIG_MOTEUR="$CONFIG_VALEUR" ;;
    *) echo "CONTAINER_SUITE_ENGINE invalide : auto, docker ou podman attendu (voir .factory.conf, .factory.local.conf, FACTORY_CONTAINER_SUITE_ENGINE)." >&2; return 64 ;;
  esac
  config_conteneur_max || return 64
  config_conteneur_decoupage || return 64
  ! config_en_conteneur || CONFIG_SUITE=no
}
config_en_conteneur() { [ "${FACTORY_EN_CONTENEUR:-}" = 1 ]; } # ce processus tourne-t-il dans le conteneur de suite ?

# config_borner <secondes> <commande> [arguments] : lance le programme (cherché sur le PATH : ni fonction ni alias), entrée vide ; sans réponse après <secondes>, il est tué
# (code non nul). Écrit en bash : « timeout » n'est pas livré partout.
CONFIG_DELAI_MOTEUR=20 # secondes laissées au moteur pour répondre (info, image inspect, ps, rm)
config_borner() {
  local duree="$1" cible garde code taches=""
  shift
  ( exec "$@" ) </dev/null &
  cible=$!
  case "$-" in *m*) taches=1 ;; esac
  set -m # la garde a son propre groupe de processus (config_arreter_groupe)
  ( set +m; trap - EXIT HUP INT TERM; sleep "$duree" && kill -KILL "$cible" ) </dev/null >/dev/null 2>&1 &
  garde=$!
  [ -n "$taches" ] || set +m
  wait "$cible" 2>/dev/null; code=$?
  config_arreter_groupe "$garde"
  return "$code"
}

# config_arreter_groupe <processus> : arrête un fils lancé sous « set -m » (chef de son groupe) et son attente, puis l'attend. KILL et non TERM : sous bash 5, un TERM reçu à la
# création d'un fils peut se perdre, et l'attente de ce fils durait alors jusqu'au bout (mesuré sous Linux : une suite finie, bloquée pour toute sa durée maximale).
config_arreter_groupe() { { kill -KILL -- "-$1" || kill -KILL "$1"; wait "$1" || true; } 2>/dev/null; }

# config_moteur_conteneur <auto|docker|podman> : affiche le moteur utilisable (PRD 035, RG-25), « docker » ou « podman », sinon « aucun » ; l'argument est CONFIG_MOTEUR, déjà validé.
# auto : le premier de docker puis podman présent sur le PATH et dont « info » réussit ; sinon seul le moteur nommé est essayé. Les noms lancés sont les littéraux d'ici,
# jamais une valeur lue ; « type -P » et config_borner écartent une fonction ou un alias de même nom. La sortie de « info » est jetée (elle décrit la machine) ; un moteur qui
# ne répond pas est écarté après CONFIG_DELAI_MOTEUR secondes.
config_moteur_conteneur() {
  local candidats moteur
  case "$1" in auto) candidats="docker podman" ;; docker) candidats="docker" ;; podman) candidats="podman" ;; *) return 64 ;; esac
  for moteur in $candidats; do
    if type -P "$moteur" >/dev/null && config_borner "$CONFIG_DELAI_MOTEUR" "$moteur" info >/dev/null 2>&1; then printf '%s\n' "$moteur"; return 0; fi
  done
  echo aucun
}

CONFIG_IMAGE=factory-suite:local # image de la suite, construite sur la machine par « suite-conteneur.sh construire »

# config_conteneur_utilisable : après config_conteneur_lire, dans le projet courant (suite-conteneur.sh, lancer-suite.sh). Code 0 : le conteneur de suite peut démarrer ;
# code 1 : la raison du repli est dans CONFIG_REPLI. CONFIG_MOTEUR_CHOISI reçoit le moteur qui répond (docker ou podman), vide s'il n'a pas été cherché ou trouvé.
config_conteneur_utilisable() {
  local moteur candidat candidats="$CONFIG_MOTEUR"
  CONFIG_REPLI="" CONFIG_MOTEUR_CHOISI=""
  config_depot_factory || { CONFIG_REPLI="projet autre que la factory"; return 1; }
  moteur="$(config_moteur_conteneur "$CONFIG_MOTEUR")"
  if [ "$moteur" = aucun ]; then # un moteur essayé est présent sur le PATH : son démon ne répond pas ; sinon aucun n'est installé
    CONFIG_REPLI="moteur absent (docker ou podman)"
    [ "$candidats" != auto ] || candidats="docker podman"
    for candidat in $candidats; do ! type -P "$candidat" >/dev/null || CONFIG_REPLI="démon arrêté"; done
    return 1
  fi
  CONFIG_MOTEUR_CHOISI="$moteur"
  config_borner "$CONFIG_DELAI_MOTEUR" "$moteur" image inspect "$CONFIG_IMAGE" >/dev/null 2>&1 || { CONFIG_REPLI="image absente (scripts/suite-conteneur.sh construire)"; return 1; }
}

# config_depot_factory : le projet courant est-il le dépôt de la factory (marqueur .factory-depot, jamais un lien) ?
config_depot_factory() { [ -f .factory-depot ] && [ ! -L .factory-depot ]; }

# config_commande_historique : écrit la commande de la suite complète avec l'historique du projet courant (lancer-suite.sh, repli de suite-conteneur.sh) : factory/scripts/tests/run.sh
# dans le dépôt de la factory, sinon la commande de build de verify-clean.sh (même ordre de recherche) ; code 1 s'il n'y en a pas.
config_commande_historique() {
  if config_depot_factory && [ -f factory/scripts/tests/run.sh ] && [ ! -L factory/scripts/tests/run.sh ]; then printf '%s' 'factory/scripts/tests/run.sh'; return 0; fi
  if [ -n "${COMMANDE_VERIFY:-}" ]; then printf '%s' "$COMMANDE_VERIFY"; return 0; fi
  if [ -f .factory-verify ] && [ ! -L .factory-verify ]; then head -n 1 .factory-verify; return 0; fi
  if [ -x mvnw ] && [ ! -L mvnw ]; then printf '%s' './mvnw -B clean verify'; return 0; fi
  if [ -x gradlew ] && [ ! -L gradlew ]; then printf '%s' './gradlew --no-daemon clean build'; return 0; fi
  return 1
}
