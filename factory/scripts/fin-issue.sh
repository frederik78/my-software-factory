#!/usr/bin/env bash
# Contrôle de fin d'issue : une seule commande, une seule ligne de résultat, à lancer après le dernier commit de code.
# Enchaîne : arbre Git propre, verify-clean.sh (build complet dans une copie propre), criteres-sans-test.sh, contrôle des tests ignorés.
#
# Usage : scripts/fin-issue.sh <issue> [-- <arguments pour la commande de build>]
#         <issue> = chemin du fichier, ou id (ex. 001-03)
# Configuration (lib-config.sh, jamais exécutée) :
#   END_ISSUE_BUILD_ARGUMENTS        arguments de build propres au poste, séparés par « | », espaces gardés ; placés avant ceux de la ligne de commande
#   CONTAINER_SUITE et réglages CONTAINER_SUITE_*  validés avant toute suite (code 64). Avec « yes », le build passe par « suite-conteneur.sh verifier » (PRD 035, RG-16) :
#     arbre propre, critères et tests ignorés restent contrôlés ici ; la ligne OK finit par « ; suite en conteneur » si le build y a tourné (jamais en repli sur la machine) ;
#     le résultat gardé n'est alors ni lu ni écrit sur la machine, et COMMANDE_VERIFY n'est pas transmise au conteneur.
#   END_ISSUE_ALLOWED_SKIPPED_TESTS  vide : aucun test ignoré admis ; n : au plus n ; unknown : tolère un résumé sans nombre lisible d'un autre outil de test, jamais « TESTS EN ECHEC » ni « TESTS PARTIELS » (ancienne valeur « inconnu » : encore lue, avec un avertissement)
# Anciens noms (FIN_ISSUE_ARGUMENTS, FIN_ISSUE_IGNORES_AUTORISES, DOSSIER_TESTS) : encore lus, avec un avertissement (lib-config.sh, PRD 020).
# Arbre propre exigé, fichiers non suivis non ignorés compris : verify-clean.sh les copie, ils seraient testés sans être dans le commit annoncé.
# Tests ignorés lus dans la ligne « Tests : … » de verify-clean.sh : Maven, pytest (deselected et xfailed comptés), unittest, jest, node:test, suite de la factory. Autre résumé, ou plusieurs types de résumé dans le même journal (Maven puis jest) : illisible, donc échec.
# Suite de la factory (PRD 025) : « TESTS EN ECHEC : x sur n » donne la raison « x test(s) en échec » ; « TESTS PARTIELS … » (suite lancée sur quelques sections) donne « suite de tests partielle » ; un « TESTS EN ECHEC » illisible donne « résumé de la suite de la factory illisible ».
#   Ces deux familles sont toujours refusées, quel que soit le code de sortie du build et l'autorisation d'ignorés (« unknown » comprise, quelle qu'en soit la source) ; le résumé lu n'est jamais recopié dans ces messages.
# Critères lus dans le commit (git archive), pas dans l'arbre : un test dans un fichier ignoré ne couvre rien. Fichiers marqués skip-worktree ou assume-unchanged : refusés.
# La ligne OK signale les arguments de build et une autorisation venue de l'environnement : ils peuvent réduire ce qui a été vérifié.
# Résultat gardé (PRD 013) : verify-clean.sh peut réutiliser le résultat d'un build réussi pour le même commit (arbre propre, même commande et mêmes arguments) ; tous les contrôles de ce script restent faits,
# et la ligne OK finit alors par « ; suite réutilisée (vérifiée le <date>) », après les autres notes. La date est lue sur la première ligne de verify-clean.sh, au format strict, jamais ailleurs.
# Limite : TESTS_DIR doit rester dans le dépôt, mais seul le chemin est contrôlé, et « lien/ » avec une barre finale passe par un lien versionné vers l'extérieur (OK) alors que « lien » donne ECHEC.
# Limite : un préfixe d'identifiant qui ne vise qu'une issue, ou un chemin absolu, est accepté ; l'id affiché reste celui de l'issue.
# Bit exécutable (PRD 021, RG-33, RG-34) : sur la plage <base de l'issue>..HEAD (base par défaut de worktree-issue.sh : develop, origin/develop, origin/HEAD, main, master ; aucune : échec), un fichier suivi qui a perdu ou gagné
# le bit (100644 <=> 100755, la plage entière : un aller-retour ne compte pas ; un fichier créé, supprimé, un lien, un sous-module ne comptent pas) fait échouer, sauf ligne exacte `- Mode autorisé : <chemin> <ancien> => <nouveau>`
# dans la section « ## Notes » du fichier de l'issue lu dans HEAD (chemin comparé octet pour octet, jamais un motif ; la ligne OK finit alors par « ; mode autorisé : <n> fichier(s) »).
# Le relevé lit `git diff --raw -z` (modes et chemins séparés par NUL, jamais de guillemets) : c'est la même information que les lignes « mode change » de `git diff --summary`, sans avoir à dé-échapper un nom.
# Dernière ligne : « FIN-ISSUE OK <id> <commit> : … » ou « FIN-ISSUE ECHEC : <raisons> ».
# Code de sortie : 0 succès, 1 échec, 64 erreur d'usage ou de configuration.
set -uo pipefail

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
cd "$racine" || exit 1
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh"
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"
# shellcheck source=lib-constats.sh
. "$dossier_scripts/lib-constats.sh" # constat_neutraliser : noms de fichiers recopiés dans la ligne de résultat

usage() { echo "Usage : $0 <issue> [-- <arguments de build>]" >&2; exit 64; }
echec() { echo "FIN-ISSUE ECHEC : $1"; exit 1; }

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
issue_arg="$1"; shift
args=()
if [ $# -gt 0 ]; then
  [ "$1" = "--" ] || usage
  shift; args=("$@")
fi

if [ -f "$issue_arg" ]; then
  fichier="$issue_arg"
else
  trouves=()
  while IFS= read -r f; do trouves+=("$f"); done < <(issue_fichiers "$issue_arg")
  if [ "${#trouves[@]}" -ne 1 ]; then echo "Aucune issue trouvée pour : $issue_arg (${#trouves[@]} fichier(s))" >&2; exit 64; fi
  fichier="${trouves[0]}"
fi
id="$(issue_champ "$fichier" id)"; id="${id:-$issue_arg}"

# Les critères sont lus dans le commit : un dossier de tests qui en sort contournerait ce contrôle.
# Les sources sont contrôlées sous le nouveau comme sous l'ancien nom, même celle qu'une plus prioritaire masque ou que l'extraction ignorerait (.factory.local.conf) :
# les valeurs sont des données non fiables, lues comme du texte (jamais évaluées) et jamais recopiées dans le message. Lecture directe des fichiers (config_fichier_valeur) :
# aucun avertissement de nom ici, c'est la lecture de la valeur effective (criteres-sans-test.sh) qui l'écrit.
for source_dossier in "${TESTS_DIR:-}" "${DOSSIER_TESTS:-}" "${FACTORY_TESTS_DIR:-}" "${FACTORY_DOSSIER_TESTS:-}" \
  "$(config_fichier_valeur .factory.local.conf TESTS_DIR)" "$(config_fichier_valeur .factory.local.conf DOSSIER_TESTS)" \
  "$(config_fichier_valeur .factory.conf TESTS_DIR)" "$(config_fichier_valeur .factory.conf DOSSIER_TESTS)"; do
  case "$source_dossier" in
    /*|..|../*|*/..|*/../*) echo "FIN-ISSUE ECHEC : TESTS_DIR doit être un chemin relatif à l'intérieur du dépôt"; exit 64 ;;
  esac
done

# Lue sans perdre un saut de ligne final (config_valeur_exacte, sans sous-shell : l'avertissement de nom reste dédupliqué) : « unknown » suivi d'un saut de ligne reste invalide.
config_valeur_exacte END_ISSUE_ALLOWED_SKIPPED_TESTS "" || exit 64
autorises="$CONFIG_VALEUR"
case "$autorises" in
  '') ;;
  *[!0-9]*)
    config_fixe_traduire END_ISSUE_ALLOWED_SKIPPED_TESTS "$autorises" || { echo "END_ISSUE_ALLOWED_SKIPPED_TESTS invalide : vide, entier >= 0 ou « unknown » attendu." >&2; exit 64; }
    autorises="$CONFIG_FIXE" ;;
esac
config_valeur_exacte END_ISSUE_BUILD_ARGUMENTS "" || exit 64
conf="$CONFIG_VALEUR"
conf_args=()
[ -z "$conf" ] || IFS='|' read -r -a conf_args <<< "$conf"

# Suite en conteneur (PRD 035, RG-07) : une clé CONTAINER_SUITE* invalide arrête tout avant la suite (message de lib-config.sh, sans la valeur).
config_conteneur_lire || exit 64

git rev-parse --verify -q HEAD >/dev/null 2>&1 || echec "pas de commit à vérifier (dépôt Git requis)"
# La configuration locale de git ne doit pas cacher un fichier que verify-clean.sh copierait.
sale="$(git status --porcelain --untracked-files=normal)"
if [ -n "$sale" ]; then
  printf '%s\n' "$sale"
  echec "arbre Git non propre : commitez ou ignorez ces fichiers (verify-clean.sh testerait ce qui n'est pas dans le commit)"
fi
marques="$(git ls-files -v | grep -E '^(S|[a-z]) ' | cut -c3-)"
if [ -n "$marques" ]; then
  printf '%s\n' "$marques"
  echec "fichiers marqués skip-worktree ou assume-unchanged : leur contenu copié peut différer du commit"
fi
commit="$(git rev-parse HEAD)"; court="$(git rev-parse --short HEAD)"
echo "Commit vérifié : $commit"

# Bit exécutable (RG-33, RG-34) : relevé avant le build, raisons ajoutées plus bas avec les autres.
base_ref="$(base_par_defaut)" && base_issue="$(git merge-base HEAD "$base_ref" 2>/dev/null)" || echec "base de l'issue introuvable (contrôle du bit exécutable)"
notes_issue="$(git show "HEAD:./$fichier" 2>/dev/null | awk '/^## / { dans = ($0 == "## Notes"); next } dans')"
modes_raisons=(); modes_autorises=0; modes_en_trop=0
# Dans un fichier : le code de sortie d'une substitution de processus serait ignoré, et un diff en échec lu comme « aucun changement ».
releve_modes="$(mktemp "${TMPDIR:-/tmp}/fin-issue-modes.XXXXXX")" || echec "relevé du bit exécutable impossible"
trap 'rm -f "$releve_modes"' EXIT
git diff --raw -z --no-renames --no-ext-diff "$base_issue" HEAD -- > "$releve_modes" 2>/dev/null || echec "relevé du bit exécutable impossible"
while IFS= read -r -d '' meta && IFS= read -r -d '' chemin_mode; do
  # meta = « :<ancien mode> <nouveau mode> <ancien objet> <nouvel objet> <statut> » ; seul le statut M entre 100644 et 100755 compte.
  read -r ancien nouveau _ _ statut_mode <<< "$meta"; ancien="${ancien#:}"
  [ "$statut_mode" = "M" ] || continue
  case "$ancien => $nouveau" in "100644 => 100755"|"100755 => 100644") ;; *) continue ;; esac
  case "$chemin_mode" in *$'\n'*) ligne_autorisee="" ;; *) ligne_autorisee="- Mode autorisé : $chemin_mode $ancien => $nouveau" ;; esac
  if [ -n "$ligne_autorisee" ] && printf '%s\n' "$notes_issue" | grep -Fxq -e "$ligne_autorisee"; then modes_autorises=$((modes_autorises + 1)); continue; fi
  if [ "${#modes_raisons[@]}" -lt 20 ]; then
    CONSTAT_VALEUR_MAX=200 constat_neutraliser "$chemin_mode"; modes_raisons+=("bit exécutable changé : $neutre ($ancien => $nouveau)")
  else modes_en_trop=$((modes_en_trop + 1)); fi
done < "$releve_modes"
rm -f "$releve_modes"

build=("$dossier_scripts/verify-clean.sh")
[ "$CONFIG_SUITE" = no ] || build=("$dossier_scripts/suite-conteneur.sh" verifier)
sortie="$("${build[@]}" -- ${conf_args[@]+"${conf_args[@]}"} ${args[@]+"${args[@]}"} 2>&1)"; code=$?
printf '%s\n' "$sortie"
[ "$code" -ne 64 ] || { echo "FIN-ISSUE ECHEC : vérification impossible à lancer"; exit 64; }

# Critères lus dans le commit : le script travaille dans une extraction de HEAD, supprimée à la sortie.
extrait="$(mktemp -d "${TMPDIR:-/tmp}/fin-issue.XXXXXX")" || echec "extraction du commit impossible (mktemp)"
trap 'rm -rf "$extrait"' EXIT
git archive HEAD | tar -x -C "$extrait" || echec "extraction du commit impossible"
mkdir -p "$extrait/.fin-issue"; cp "$dossier_scripts/criteres-sans-test.sh" "$dossier_scripts/lib-issues.sh" "$dossier_scripts/lib-config.sh" "$extrait/.fin-issue/"
"$extrait/.fin-issue/criteres-sans-test.sh" "$fichier"; code_criteres=$?

raisons=""
ajoute() { raisons="${raisons:+$raisons ; }$1"; }
[ "$code" -eq 0 ] || ajoute "build en échec (code $code)"
[ "$code_criteres" -eq 0 ] || ajoute "critère sans test"
if [ "${#modes_raisons[@]}" -gt 0 ]; then
  for i_mode in "${!modes_raisons[@]}"; do ajoute "${modes_raisons[$i_mode]}"; done
  [ "$modes_en_trop" -eq 0 ] || ajoute "… et $modes_en_trop autre(s)"
  ajoute "à corriger, ou à lister dans les Notes de l'issue (« Mode autorisé : <chemin> <ancien> => <nouveau> »)"
fi

# Résumé de verify-clean.sh -> total, echecs, ignores (vides si illisibles).
resume="$(printf '%s\n' "$sortie" | sed -n 's/^Tests : //p' | tail -1)"
total=""; echecs=""; ignores=""; famille_suite=""
nombre_avant() { printf '%s\n' "$resume" | sed -nE "s/.*[^0-9]([0-9]+) $1.*/\\1/p;s/^([0-9]+) $1.*/\\1/p" | sed -n '1p'; }
case "$resume" in
  "Tests run: "*)
    total="$(printf '%s\n' "$resume" | sed -E 's/^Tests run: ([0-9]+).*/\1/')"
    f="$(printf '%s\n' "$resume" | sed -E 's/.*Failures: ([0-9]+).*/\1/')"; e="$(printf '%s\n' "$resume" | sed -E 's/.*Errors: ([0-9]+).*/\1/')"
    echecs=$((f + e))
    ignores="$(printf '%s\n' "$resume" | sed -E 's/.*Skipped: ([0-9]+).*/\1/')" ;;
  "Ran "*)
    total="$(printf '%s\n' "$resume" | sed -E 's/^Ran ([0-9]+).*/\1/')"
    case "$resume" in
      *"; FAILED"*)
        f="$(printf '%s\n' "$resume" | sed -E 's/.*failures=([0-9]+).*/\1/')"; e="$(printf '%s\n' "$resume" | sed -E 's/.*errors=([0-9]+).*/\1/')"
        echecs=$((f + e)); [ "$echecs" -gt 0 ] || ajoute "verdict FAILED sans échec compté (succès inattendu ?)"; ignores="$(printf '%s\n' "$resume" | sed -E 's/.*skipped=([0-9]+).*/\1/')" ;;
      *"; OK (skipped="*) echecs=0; ignores="$(printf '%s\n' "$resume" | sed -E 's/.*skipped=([0-9]+).*/\1/')" ;;
      *"; OK") echecs=0; ignores=0 ;;
    esac ;;
  "Tests: "*)
    total="$(nombre_avant total)"; echecs="$(nombre_avant failed)"; echecs="${echecs:-0}"
    s_="$(nombre_avant skipped)"; t_="$(nombre_avant todo)"; ignores=$(( ${s_:-0} + ${t_:-0} )) ;;
  "node:test "*)
    champ() { printf '%s\n' "$resume" | sed -nE "s/.*[ ,]$1 ([0-9]+).*/\\1/p"; }
    total="$(champ tests)"; f="$(champ fail)"; c_="$(champ cancelled)"; s_="$(champ skipped)"; t_="$(champ todo)"
    if [ -n "$total" ] && [ -n "$f" ] && [ -n "$s_" ]; then echecs=$(( f + ${c_:-0} )); ignores=$(( s_ + ${t_:-0} )); fi ;;
  "TESTS EN ECHEC"*)
    # Suite de la factory en échec (PRD 025) : « TESTS EN ECHEC : x sur n », deux entiers de 1 à 9 chiffres (liste blanche), 1 <= x <= n ; le texte après n est ignoré.
    # Le résumé est du texte : jamais évalué, jamais un motif, jamais recopié. Famille illisible ou en échec : toujours refusée (voir plus bas), quelle que soit l'autorisation.
    famille_suite="echec"
    nombres="$(printf '%s\n' "$resume" | sed -nE 's/^TESTS EN ECHEC : ([0-9]{1,9}) sur ([0-9]{1,9})([^0-9].*)?$/\1 \2/p' | sed -n '1p')"
    x_="${nombres%% *}"; n_="${nombres##* }"
    if [ -n "$nombres" ] && [ $((10#$x_)) -ge 1 ] && [ $((10#$x_)) -le $((10#$n_)) ]; then
      echecs=$((10#$x_))
    else
      ajoute "résumé de la suite de la factory illisible : aucun succès annoncé"
    fi ;;
  "TESTS PARTIELS"*)
    # Suite de la factory lancée sur quelques sections seulement (PRD 025) : jamais un succès, quel que soit le texte qui suit ; le résumé n'est pas recopié.
    famille_suite="partielle"
    ajoute "suite de tests partielle : aucun succès annoncé" ;;
  "TESTS OK : "*)
    total="$(printf '%s\n' "$resume" | sed -E 's/^TESTS OK : ([0-9]+).*/\1/')"; echecs=0; ignores=0 ;; # cette suite n'ignore aucun cas
  *passed*|*failed*)
    p_="$(nombre_avant passed)"; f="$(nombre_avant failed)"; e="$(nombre_avant error)"; [ -n "$e" ] || e="$(nombre_avant errors)"
    echecs=$(( ${f:-0} + ${e:-0} ))
    s_="$(nombre_avant skipped)"; d_="$(nombre_avant deselected)"; x_="$(nombre_avant xfailed)"
    ignores=$(( ${s_:-0} + ${d_:-0} + ${x_:-0} ))
    total=$(( ${p_:-0} + echecs + ignores )) ;;
esac

[ "${echecs:-0}" -eq 0 ] || ajoute "$echecs test(s) en échec"
if [ -n "$famille_suite" ]; then
  : # famille de la suite de la factory : l'échec lu, le refus « illisible » ou « partielle » est déjà dans les raisons, l'autorisation ne s'y applique pas
elif [ -z "$ignores" ]; then
  [ "$autorises" = "unknown" ] || ajoute "nombre de tests ignorés illisible dans le résumé (« ${resume:-rien} »), aucun succès annoncé"
elif [ "$total" -eq 0 ]; then
  ajoute "aucun test exécuté"
elif [ "$ignores" -gt 0 ]; then
  case "$autorises" in
    ''|unknown) ajoute "$ignores test(s) ignoré(s), non autorisé(s) par END_ISSUE_ALLOWED_SKIPPED_TESTS" ;;
    *) [ "$ignores" -le "$autorises" ] || ajoute "$ignores test(s) ignoré(s), $autorises autorisé(s)" ;;
  esac
fi

[ "$(git rev-parse HEAD)" = "$commit" ] || ajoute "HEAD a changé pendant la vérification"
[ -z "$(git status --porcelain --untracked-files=normal)" ] || ajoute "arbre Git modifié pendant la vérification"
[ -z "$raisons" ] || echec "$raisons"

# Ce qui peut réduire la vérification se lit dans la ligne de résultat.
note=""
if [ "${#conf_args[@]}" -gt 0 ]; then
  if [ -n "${FACTORY_END_ISSUE_BUILD_ARGUMENTS+x}" ] || [ -n "${FACTORY_FIN_ISSUE_ARGUMENTS+x}" ]; then source_conf="environnement"; else source_conf="configuration"; fi
  note="$note ; arguments : ${conf_args[*]} ($source_conf)"
fi
[ "${#args[@]}" -eq 0 ] || note="$note ; arguments : ${args[*]} (ligne de commande)"
# Où le build a tourné : la première des deux lignes écrites par suite-conteneur.sh avant toute sortie de la suite (la suite, donnée non fiable, ne peut pas la précéder).
conteneur="" sortie_build="$sortie"
if [ "$CONFIG_SUITE" = yes ]; then
  case "$(printf '%s\n' "$sortie" | sed -n -E '/^(SUITE EN CONTENEUR : factory-suite-[0-9a-f]{12}$|SUITE SUR LA MACHINE : )/{p;q;}')" in
    "SUITE EN CONTENEUR : "*) conteneur=1 ;;
    "SUITE SUR LA MACHINE : "*) sortie_build="$(printf '%s\n' "$sortie" | awk 'f; /^SUITE SUR LA MACHINE : / { f = 1 }')" ;;
  esac
fi
[ -n "$conteneur" ] || [ -z "${COMMANDE_VERIFY:-}" ] || note="$note ; commande de build venue de COMMANDE_VERIFY"
[ -z "${FACTORY_END_ISSUE_ALLOWED_SKIPPED_TESTS:-}${FACTORY_FIN_ISSUE_IGNORES_AUTORISES:-}" ] || note="$note ; autorisation d'ignorés venue de l'environnement"

# Réutilisation : la première ligne de verify-clean.sh la dit ; la date n'est reprise que dans sa forme stricte (liste blanche de caractères).
reutilise="$(printf '%s\n' "$sortie_build" | head -1 | sed -n -E 's/^Résultat réutilisé : commit [0-9a-f]+, vérifié le ([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z)$/\1/p')"
[ -z "$reutilise" ] || note="$note ; suite réutilisée (vérifiée le $reutilise)"
[ "$modes_autorises" -eq 0 ] || note="$note ; mode autorisé : $modes_autorises fichier(s)"
[ -z "$conteneur" ] || note="$note ; suite en conteneur"

if [ -z "$ignores" ]; then
  echo "FIN-ISSUE OK $id $court : tests non comptés, ignorés inconnus (autorisé)$note"
elif [ "$ignores" -gt 1 ]; then
  echo "FIN-ISSUE OK $id $court : $total tests, $echecs échec, $ignores ignorés (autorisés)$note"
elif [ "$ignores" -eq 1 ]; then
  echo "FIN-ISSUE OK $id $court : $total tests, $echecs échec, 1 ignoré (autorisé)$note"
else
  echo "FIN-ISSUE OK $id $court : $total tests, $echecs échec, 0 ignoré$note"
fi
