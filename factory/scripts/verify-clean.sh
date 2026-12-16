#!/usr/bin/env bash
# Lance la vérification complète du projet dans une COPIE propre du dépôt (hors IDE, comme la CI).
#
# Pourquoi : le serveur Java de VS Code (compilation automatique) peut recompiler les classes générées (par exemple par
# MapStruct) sans le processeur d'annotations et casser le build dans le dépôt.
# Ce qui est copié : exactement ce que Git voit (fichiers suivis + fichiers non suivis non ignorés, `git ls-files -co --exclude-standard`).
# Les fichiers ignorés (.env, data/, target/, clés locales...) ne sont donc jamais recopiés. Hors dépôt Git, repli sur une liste d'exclusions.
#
# Usage : scripts/verify-clean.sh [--keep] [--sans-reutilisation] [-- <arguments supplémentaires pour la commande de build>]
#   --keep   conserve la copie (affiche son chemin) pour inspecter target/ ; sinon elle est supprimée.
#   --sans-reutilisation   ne lit ni n'écrit de résultat gardé (voir « Résultat gardé » ci-dessous) ; --keep et la clé REUSE_SUITE_RESULT=no (lue comme les autres clés de la factory) font de même.
# Commande de build, dans cet ordre : variable COMMANDE_VERIFY ; première ligne du fichier `.factory-verify` à la racine du projet (écriture shell permise : `npm ci && npm test`) ;
# à défaut, le wrapper du projet s'il existe (`./mvnw -B clean verify`, `./gradlew --no-daemon clean build`) ; sinon le script s'arrête (code 64) en demandant de créer `.factory-verify`.
# Les arguments passés après `--` sont ajoutés à la commande (disponibles comme "$@").
# Le résumé chiffré reconnaît la sortie de Maven (« Tests run: n, Failures: … »), celle de unittest/pytest (« Ran n tests »), de jest et de node:test et celle de la suite de la factory (« TESTS OK : n vérifications », « TESTS EN ECHEC : x sur n »).
# Plusieurs lanceurs du même type s'additionnent ; de types différents (Maven puis jest), le résumé dit « plusieurs types de résumé (…) », sans nombre. Limite : une sortie préfixée (jest lancé par Maven, « [INFO] Tests: … ») n'est pas reconnue.
# Résultat gardé : un build réussi sur un arbre propre (fichiers non suivis non ignorés et fichiers marqués compris, au départ et à la fin), sans changement de HEAD pendant le build,
# écrit un résultat dans le dossier Git commun du dépôt (`factory-verify-results/<sha>.result`, dossier 700, fichier 600 ; jamais dans l'arbre ni dans la copie) : SHA, empreinte de l'arbre,
# empreinte de la commande et des arguments (jamais leur texte), date, lignes `Tests` et `Analyse statique`, empreinte de contrôle. Ce fichier est une DONNÉE : lu ligne à ligne contre une liste
# blanche, jamais sourcé ni exécuté. Un échec n'est jamais gardé, quelle que soit la commande de build.
# Le même commit, arbre propre, même commande et mêmes arguments : le build ne tourne pas, la sortie commence par « Résultat réutilisé : commit <court>, vérifié le <date> », puis les lignes gardées, code 0.
# Un résultat présent mais rejeté : « Résultat gardé ignoré : <raison> » (autre commit, arbre modifié, commande ou arguments différents, format invalide, empreinte invalide, fichier non sûr), puis le build.
# Limite acceptée (Q-01) : entre la validation du fichier et sa relecture, un processus du même utilisateur peut le remplacer (TOCTOU) ; il pourrait de toute façon fabriquer un résultat cohérent. Le filet est la suite complète avant fusion, sans résultat gardé.
# Une ligne `Tests` de plus de 200 octets n'est pas gardée : « Résultat non gardé : ligne Tests trop longue » sur la sortie d'erreur, le build reste vert.
# Tests en échec de la suite de la factory (PRD 012) : si la ligne « Tests : » est « TESTS EN ECHEC : x sur n » (la suite seule, pas avec un autre outil), un bloc borné (20 échecs au plus, 300 caractères par ligne, neutralisé,
# caractères C1 compris) recopie le récapitulatif de la suite juste avant cette ligne, ou dit qu'il est absent ou illisible ; les autres outils de test, la ligne « Tests : » et les codes de sortie ne changent pas.
# Code de sortie : celui du build (0 = tout est vert). Dernière ligne : « VERIFY OK » ou « VERIFY ECHEC (code n) ».
set -uo pipefail

keep=0
sans_reutilisation=0
mvn_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --keep) keep=1 ;;
    --sans-reutilisation) sans_reutilisation=1 ;;
    --) shift; mvn_args=("$@"); break ;;
    *) echo "Argument inconnu : $1" >&2; exit 64 ;;
  esac
  shift
done

depot="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
# La commande de build se lit dans le dépôt, avant toute copie, mais seulement dans ce que la copie contient (fichiers suivis ou non ignorés) : un fichier ignoré par Git n'est jamais lu.
# Avec un arbre propre c'est la commande de la copie, et sa seule empreinte sert à la réutilisation.
dans_la_copie() { # dans_la_copie <chemin> : vrai si la copie contiendrait ce fichier (hors dépôt Git : toujours)
  git -C "$depot" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  [ -n "$(git -C "$depot" ls-files -co --exclude-standard -- "$1")" ]
}
commande="${COMMANDE_VERIFY:-}"
if [ -z "$commande" ] && [ -f "$depot/.factory-verify" ] && dans_la_copie .factory-verify; then commande="$(head -1 "$depot/.factory-verify")"; fi
if [ -z "$commande" ] && [ -x "$depot/mvnw" ] && dans_la_copie mvnw; then commande='./mvnw -B clean verify "$@"'; fi
if [ -z "$commande" ] && [ -x "$depot/gradlew" ] && dans_la_copie gradlew; then commande='./gradlew --no-daemon clean build "$@"'; fi
if [ -z "$commande" ]; then
  echo "Aucune commande de vérification : créez .factory-verify (une ligne, ex. « python3 -m unittest discover -s tests -t . ») ou définissez COMMANDE_VERIFY." >&2
  exit 64
fi
# La commande est interprétée par un shell ; les arguments supplémentaires y sont disponibles sous la forme "$@" (ajoutés à la fin si elle ne l'utilise pas).
case "$commande" in *'"$@"'*|*'$@'*) ;; *) commande="$commande \"\$@\"" ;; esac

# Résultat gardé (PRD 013, RG-07 à RG-11). Le fichier est une donnée : lu contre une liste blanche, jamais sourcé ni exécuté.
RESULTAT_TAILLE_MAX=4096
empreinte() { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }
arbre_propre() { # arbre Git propre (fichiers non suivis non ignorés compris) et sans fichier marqué skip-worktree ou assume-unchanged
  [ -z "$(git -C "$depot" status --porcelain --untracked-files=normal 2>/dev/null)" ] && [ -z "$(git -C "$depot" ls-files -v 2>/dev/null | grep -E '^(S|[a-z]) ')" ]
}
sans_permission_ecriture_autres() { [ -z "$(find "$1" -maxdepth 0 \( -perm -020 -o -perm -002 \) 2>/dev/null)" ]; } # ni le groupe ni les autres n'écrivent
# resultat_valide <fichier> : 0 si le fichier respecte le format strict ; sinon 1 et la raison du catalogue dans $raison_rejet
resultat_valide() {
  local f="$1" lignes_ok
  raison_rejet="fichier non sûr"
  [ ! -L "$f" ] && [ -f "$f" ] && [ -O "$f" ] && sans_permission_ecriture_autres "$f" || return 1
  [ "$(wc -c < "$f" | tr -d ' ')" -le "$RESULTAT_TAILLE_MAX" ] || return 1
  raison_rejet="format invalide"
  # Aucun octet de contrôle (C0, DEL, NUL ; seul le saut de ligne), aucun C1 (UTF-8 U+0080 à U+009F), dernière ligne terminée.
  [ "$(LC_ALL=C tr -d '\n' < "$f" | LC_ALL=C tr -d '\000-\037\177' | wc -c | tr -d ' ')" = "$(LC_ALL=C tr -d '\n' < "$f" | wc -c | tr -d ' ')" ] || return 1
  ! LC_ALL=C grep -q $'\xc2[\x80-\x9f]' "$f" || return 1
  [ -z "$(tail -c 1 "$f")" ] || return 1
  lignes_ok="$(LC_ALL=C awk '
    function hexa(v, n) { return length(v) == n && v ~ /^[0-9a-f]+$/ }
    { l[NR] = $0 }
    END {
      n = NR; if (n != 8 && n != 9) exit
      if (l[1] != "factory-verify-result 1") exit
      if (substr(l[2], 1, 7) != "commit " || !hexa(substr(l[2], 8), 40)) exit
      if (substr(l[3], 1, 5) != "tree " || !hexa(substr(l[3], 6), 40)) exit
      if (substr(l[4], 1, 9) != "commande " || !hexa(substr(l[4], 10), 64)) exit
      if (substr(l[5], 1, 5) != "date " || substr(l[5], 6) !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z$/) exit
      if (substr(l[6], 1, 8) != "Tests : " || length(l[6]) < 9 || length(l[6]) > 208) exit
      i = 7
      if (n == 9) { if (substr(l[7], 1, 18) != "Analyse statique : " || length(l[7]) < 19 || length(l[7]) > 218) exit; i = 8 }
      if (l[i] != "VERIFY OK") exit
      if (substr(l[i + 1], 1, 9) != "controle " || !hexa(substr(l[i + 1], 10), 64)) exit
      print "ok"
    }' "$f")"
  [ "$lignes_ok" = ok ] || return 1
  raison_rejet="empreinte invalide"
  [ "$(sed '$d' "$f" | empreinte)" = "$(tail -n 1 "$f" | sed 's/^controle //')" ] || return 1
  raison_rejet=""
}
champ_resultat() { sed -n "s/^$2 //p" "$1" | head -1; } # champ_resultat <fichier> <préfixe> : valeur de la ligne (fichier déjà validé)

reutilisation=1
{ [ "$keep" -eq 0 ] && [ "$sans_reutilisation" -eq 0 ]; } || reutilisation=0
if [ "$reutilisation" -eq 1 ]; then
  cd "$depot" || exit 1
  # shellcheck source=lib-config.sh
  . "$dossier_scripts/lib-config.sh"
  config_valeur_exacte REUSE_SUITE_RESULT yes
  case "$CONFIG_VALEUR" in
    yes) ;;
    no) reutilisation=0 ;;
    *) echo "REUSE_SUITE_RESULT invalide : yes ou no attendu, réutilisation désactivée." >&2; reutilisation=0 ;; # la valeur n'est jamais recopiée
  esac
fi
garder=0; commit_depart=""
if [ "$reutilisation" -eq 1 ] && commit_depart="$(git -C "$depot" rev-parse --verify -q HEAD 2>/dev/null)" && \
   dossier_commun="$(cd "$depot" && cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)" && [ -n "$dossier_commun" ]; then
  dossier_resultats="$dossier_commun/factory-verify-results"
  fichier_resultat="$dossier_resultats/$commit_depart.result"
  arbre_depart="$(git -C "$depot" rev-parse 'HEAD^{tree}')"
  empreinte_commande="$({ printf '%s\0' "$commande"; for a in ${mvn_args[@]+"${mvn_args[@]}"}; do printf '%s\0' "$a"; done; } | empreinte)"
  depart_propre=0; arbre_propre && depart_propre=1
  if [ -e "$fichier_resultat" ] || [ -L "$fichier_resultat" ]; then
    raison_rejet=""
    if [ "$depart_propre" -eq 0 ]; then raison_rejet="arbre modifié"
    elif [ -L "$dossier_resultats" ] || [ ! -d "$dossier_resultats" ] || [ ! -O "$dossier_resultats" ] || ! sans_permission_ecriture_autres "$dossier_resultats"; then raison_rejet="fichier non sûr"
    elif resultat_valide "$fichier_resultat"; then
      if [ "$(champ_resultat "$fichier_resultat" commit)" != "$commit_depart" ]; then raison_rejet="autre commit"
      elif [ "$(champ_resultat "$fichier_resultat" tree)" != "$arbre_depart" ]; then raison_rejet="arbre modifié"
      elif [ "$(champ_resultat "$fichier_resultat" commande)" != "$empreinte_commande" ]; then raison_rejet="commande ou arguments différents"
      fi
    fi
    if [ -z "$raison_rejet" ]; then
      analyse="$(champ_resultat "$fichier_resultat" 'Analyse statique :')"
      echo "Résultat réutilisé : commit $(git -C "$depot" rev-parse --short HEAD), vérifié le $(champ_resultat "$fichier_resultat" date)"
      echo "Tests : $(champ_resultat "$fichier_resultat" 'Tests :')"
      [ -z "$analyse" ] || echo "Analyse statique : $analyse"
      echo "VERIFY OK"
      exit 0
    fi
    echo "Résultat gardé ignoré : $raison_rejet"
  fi
  [ "$depart_propre" -eq 1 ] && garder=1
fi

garder_resultat() { # écrit le résultat du build réussi ; sans effet si le dossier n'est pas sûr ou si le résultat ne passerait pas la lecture
  local tmp
  if [ "$(printf '%s' "${tests:-inconnu}" | wc -c | tr -d ' ')" -gt 200 ]; then # plafond de la ligne Tests (format strict) : dit, jamais silencieux
    echo "Résultat non gardé : ligne Tests trop longue" >&2; return 0
  fi
  [ -d "$dossier_resultats" ] || mkdir -m 700 "$dossier_resultats" 2>/dev/null || return 0
  [ ! -L "$dossier_resultats" ] && [ -O "$dossier_resultats" ] && chmod 700 "$dossier_resultats" || return 0
  tmp="$(mktemp "$dossier_resultats/.ecriture.XXXXXX")" || return 0
  chmod 600 "$tmp"
  {
    printf 'factory-verify-result 1\n'
    printf 'commit %s\ntree %s\ncommande %s\ndate %s\n' "$commit_depart" "$arbre_depart" "$empreinte_commande" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'Tests : %s\n' "${tests:-inconnu}"
    [ -z "$spotbugs" ] || printf 'Analyse statique : %s\n' "$spotbugs"
    printf 'VERIFY OK\n'
  } > "$tmp"
  printf 'controle %s\n' "$(empreinte < "$tmp")" >> "$tmp"
  if resultat_valide "$tmp"; then mv -f "$tmp" "$fichier_resultat"; else rm -f "$tmp"; fi
}

# Sans copie, « $copie/src » vaudrait « /src » : sous root, le build tournerait dans un dossier étranger (en boucle si c'est un dépôt avec sa propre vérification).
copie="$(mktemp -d "${TMPDIR:-/tmp}/verify-clean.XXXXXX" 2>/dev/null)" && [ -n "$copie" ] && [ -d "$copie" ] || {
  echo "Copie temporaire impossible : dossier temporaire inutilisable (${TMPDIR:-/tmp})" >&2; exit 1
}
journal="$copie/verify.log"

nettoyer() {
  if [ "$keep" -eq 1 ]; then
    echo "Copie conservée : $copie"
  else
    rm -rf "$copie"
  fi
}
trap nettoyer EXIT

# Copie sans rsync (PRD 035, RG-01, RG-02) : la liste des chemins, séparés par NUL (« tar --null » les lit tels quels, tiret initial compris), puis tar en tube. Toute erreur arrête avant le build ; les sorties d'erreur des outils, qui nomment des fichiers du dépôt, sont tues.
copie_impossible() { echo "Copie temporaire impossible : la copie des fichiers a échoué" >&2; exit 1; }
lister_depot() { # dépôt Git : fichiers suivis et non suivis non ignorés qui existent encore (un fichier suivi puis supprimé figure encore dans l'index)
  LC_ALL=C git -C "$depot" ls-files -z -co --exclude-standard 2>"$copie/git.err" | while IFS= read -r -d '' f; do
    parent="$f"
    while [[ $parent == */?* ]]; do
      parent="${parent%/*}"
      [ -L "$depot/$parent" ] && continue 2 # dossier remplacé par un lien : ne rien lire à travers lui (le lien est dans la liste s'il n'est pas ignoré)
      [ -d "$depot/$parent" ] && [ ! -x "$depot/$parent" ] && exit 1 # sinon un fichier illisible passerait pour supprimé
    done
    if [ -e "$depot/$f" ] || [ -L "$depot/$f" ]; then printf '%s\0' "$f" 2>/dev/null || exit 1; fi
  done || return 1
  ! grep -q 'could not open directory' "$copie/git.err" # git n'en fait qu'un avertissement : des fichiers non suivis manqueraient
}
lister_dossier() { # hors dépôt Git : tout, sauf la liste d'exclusions
  cd "$depot" && LC_ALL=C find . -mindepth 1 \( -type d \( -name target -o -name .git -o -name data -o -name .vscode -o -name .idea \) \
    -o -name .env -o -name '.env.*' -o -name '*.pem' -o -name '*.key' -o -name .DS_Store \) -prune -o -print0 2>/dev/null
}

mkdir "$copie/src" || copie_impossible
liste="$copie/fichiers.lst"
if git -C "$depot" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  lister_depot > "$liste" || copie_impossible
else
  (lister_dossier) > "$liste" || copie_impossible
fi
# --no-recursion : seuls les chemins listés ; un lien est archivé comme lien. -p garde les droits, -o ne reprend pas le propriétaire.
(cd "$depot" && COPYFILE_DISABLE=1 tar -cf - --no-recursion --null -T "$liste") 2>/dev/null |
  tar -C "$copie/src" -xpof - 2>/dev/null || copie_impossible

cd "$copie/src" || exit 1
bash -c "$commande" verify-clean ${mvn_args[@]+"${mvn_args[@]}"} >"$journal" 2>&1
code=$?

# Plusieurs lanceurs enchaînés (pytest unit && pytest integ) : chaque résumé compte. Un seul : recopié tel quel.
additionner() { # additionner <préfixe> : somme les « n mot » de l'entrée standard
  awk -v pre="$1" '
    { une = $0; nb++
      for (i = 1; i < NF; i++) if ($i ~ /^[0-9]+$/) {
        m = $(i + 1); gsub(/[^a-z]/, "", m); if (m == "error") m = "errors"
        if (!(m in n)) ordre[++k] = m
        n[m] += $i
      } }
    END {
      if (!nb) exit
      if (nb == 1) { print une; exit }
      l = pre; for (j = 1; j <= k; j++) l = l (j > 1 ? ", " : "") n[ordre[j]] " " ordre[j]
      print l
    }'
}

# Une ligne par type de résumé, strictes : une ligne de journal ordinaire (« === build failed === », « 3 passed checks ») n'en crée pas un.
RESUME_MAVEN='^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$'
RESUME_UNITTEST='^Ran [0-9]+ tests? in [0-9.]+s$'
mot_pytest='[0-9]+ (passed|failed|skipped|deselected|xfailed|xpassed|errors?|warnings?|rerun)'
duree_pytest=' in [0-9][0-9:.]*( ?s| seconds)?( \(.*\))?'
RESUME_PYTEST="^=+ [0-9]+ [a-z].*$duree_pytest =+\$|^(=+ )?$mot_pytest(, $mot_pytest)*($duree_pytest)?( =+)?\$"
RESUME_JEST='^Tests: +([0-9]+ [a-z]+, )*[0-9]+ total$'
RESUME_NODE_TESTS='^(ℹ|#) tests [0-9]+$'
RESUME_NODE_PASS='^(ℹ|#) pass [0-9]+$'
RESUME_FACTORY='^TESTS (OK : [0-9]+ vérifications|EN ECHEC : [0-9]+ sur [0-9]+)$'

types_de_resume() { # noms des types de résumé présents dans le journal, séparés par « , »
  local l=""
  grep -Eq "$RESUME_MAVEN" "$journal" && l="$l, Maven"
  grep -Eq "$RESUME_UNITTEST" "$journal" && l="$l, unittest"
  grep -Eq "$RESUME_PYTEST" "$journal" && l="$l, pytest"
  grep -Eq "$RESUME_JEST" "$journal" && l="$l, jest"
  grep -Eq "$RESUME_NODE_TESTS" "$journal" && grep -Eq "$RESUME_NODE_PASS" "$journal" && l="$l, node:test"
  grep -Eq "$RESUME_FACTORY" "$journal" && l="$l, suite de la factory"
  printf '%s' "${l#, }"
}

# Maven : une ligne de total par module et par greffon (surefire, failsafe) ; on les additionne pour qu'aucun test ignoré ne se perde.
tests="$(grep -E "$RESUME_MAVEN" "$journal" | sed -E 's/[^0-9]+/ /g' | awk 'NF { t += $1; f += $2; e += $3; s += $4; n = 1 } END { if (n) printf "Tests run: %d, Failures: %d, Errors: %d, Skipped: %d\n", t, f, e, s }')"
if [ -z "$tests" ]; then
  # unittest : une ligne « Ran n tests » et un verdict par suite ; tout est additionné pour ne perdre aucun ignoré. Verdicts manquants : nombre d'ignorés non annoncé.
  tests="$(grep -E "$RESUME_UNITTEST|^(OK|FAILED)( \(.*\))?\$" "$journal" | awk '
    function nb(cle,   r) { r = $0; if (match(r, cle "=[0-9]+")) { r = substr(r, RSTART, RLENGTH); sub(/.*=/, "", r); return r + 0 } return 0 }
    /^Ran / { t += $2; ran++; next }
    { v++; if ($1 == "FAILED") { rouge = 1; if ($0 !~ /=/) e++ } f += nb("failures"); e += nb("errors"); s += nb("skipped") + nb("expected failures") }
    END {
      if (!ran) exit
      l = "Ran " t " tests"
      if (v == ran) {
        if (rouge) l = l " ; FAILED (failures=" f ", errors=" e ", skipped=" s ")"
        else if (s) l = l " ; OK (skipped=" s ")"
        else l = l " ; OK"
      }
      print l
    }')"
  [ -z "$tests" ] && tests="$(grep -E "$RESUME_PYTEST" "$journal" | additionner "")"
  # jest : « Tests: 1 skipped, 5 passed, 6 total ». node:test : compteurs « tests 5 », « pass 4 »... précédés de ℹ ou #.
  [ -z "$tests" ] && tests="$(grep -E "$RESUME_JEST" "$journal" | sed -E 's/^Tests: +/Tests: /' | additionner "Tests: ")"
  [ -z "$tests" ] && tests="$(grep -E '^(ℹ|#) (tests|pass|fail|cancelled|skipped|todo) [0-9]+$' "$journal" | awk '{ n[$2] += $3 } END { if (length(n)) printf "node:test tests %d, pass %d, fail %d, cancelled %d, skipped %d, todo %d\n", n["tests"], n["pass"], n["fail"], n["cancelled"], n["skipped"], n["todo"] }')"
  [ -z "$tests" ] && tests="$(grep -E "$RESUME_FACTORY" "$journal" | tail -1)"
fi
# Lanceurs différents enchaînés : un résumé unique tairait les ignorés et les échecs des autres. fin-issue.sh le tient pour illisible.
types="$(types_de_resume)"
case "$types" in *", "*) tests="plusieurs types de résumé ($types)" ;; esac
spotbugs="$(grep -E 'BugInstance size is [0-9]+' "$journal" | tail -1 | sed -E 's/.*(BugInstance size is [0-9]+).*/\1/')"

# Écriture : build réussi, arbre propre au départ et à la fin, HEAD inchangé (RG-07) ; sinon rien n'est gardé.
if [ "$code" -eq 0 ] && [ "$garder" -eq 1 ] && [ "$(git -C "$depot" rev-parse --verify -q HEAD 2>/dev/null)" = "$commit_depart" ] && arbre_propre; then
  garder_resultat
fi

# Bloc des tests en échec de la suite de la factory (PRD 012, RG-05 à RG-08). Le journal est une donnée non fiable : une seule lecture, tout est lu contre une forme stricte,
# jamais évalué ; chaque ligne recopiée est neutralisée (une ligne, sans caractère de contrôle ni C1 encodé en UTF-8, retrait répété comme `neutraliser` de lib/entete.sh des tests)
# puis limitée à 300 caractères (299 et « … »), sans couper un caractère multioctet. Le récapitulatif lu est celui qui précède immédiatement le DERNIER résumé de la suite : son en-tête
# « Récapitulatif des échecs (x) : » avec le x de ce résumé, puis exactement x lignes « ␣␣- » ; sinon l'en-tête « illisible » seul. 20 échecs au plus, puis « … et <r> autre(s) … ».
bloc_echecs() {
  LC_ALL=C awk -v max=20 -v larg=300 -v borne=4000 '  # borne : octets au plus par ligne avant le retrait des C1 (coût quadratique)
    function neutraliser(t,   p) {
      if (length(t) > borne) { p = borne; while (p > 0 && substr(t, p + 1, 1) ~ /[\200-\277]/) p--; t = substr(t, 1, p) }
      gsub(/[\r\t]/, " ", t); gsub(/[\001-\037\177]/, "", t)
      while (gsub(/\302[\200-\237]/, "", t)) ;
      return t
    }
    function limiter(t,   i, n, c, p) {
      if (length(t) <= larg) return t
      n = length(t); c = 0
      for (i = 1; i <= n; i++) {
        if (substr(t, i, 1) ~ /[\200-\277]/) continue
        c++
        if (c == larg) p = i
        if (c == larg + 1) return substr(t, 1, p - 1) "…"
      }
      return t
    }
    /^TESTS (OK : [0-9]+ vérifications|EN ECHEC : [0-9]+ sur [0-9]+)$/ {
      sx = $0; sub(/^TESTS EN ECHEC : /, "", sx); sub(/ sur .*/, "", sx)
      lisible = (etat == 1 && $0 ~ /^TESTS EN ECHEC/ && (cnt "") == hx && hx == sx)
      if (lisible) { x = hx + 0; for (i = 1; i <= max; i++) { fin[i] = cur[i] } }
      etat = 0; next
    }
    /^Récapitulatif des échecs \([0-9]+\) :$/ { hx = $0; sub(/^[^(]*\(/, "", hx); sub(/\) :$/, "", hx); etat = 1; cnt = 0; next }
    etat == 1 && substr($0, 1, 4) == "  - " { cnt++; if (cnt <= max) cur[cnt] = substr($0, 5); next }
    { etat = 0 }
    END {
      if (!lisible) { print "--- Tests en échec de la suite de la factory : récapitulatif absent ou illisible ---"; exit }
      print "--- Tests en échec de la suite de la factory (" x ") ---"
      for (i = 1; i <= max && i <= x; i++) print limiter(neutraliser("ECHEC " fin[i]))
      if (x > max) print "… et " (x - max) " autre(s) test(s) en échec non recopié(s)"
    }' "$journal"
}

if [ "$code" -ne 0 ]; then
  echo "--- Fin du journal du build (60 dernières lignes) ---"
  tail -60 "$journal"
fi
# Le bloc est écrit si et seulement si la ligne « Tests : » est celle de la suite de la factory en échec (RG-05, RG-15), quel que soit le code du build.
resume_en_echec() { # resume_en_echec <ligne> : code 0 si elle est exactement « TESTS EN ECHEC : <chiffres> sur <chiffres> »
  local LC_ALL=C reste
  case "$1" in "TESTS EN ECHEC : "*" sur "*) reste="${1#TESTS EN ECHEC : }" ;; *) return 1 ;; esac
  case "${reste%% sur *}" in ''|*[!0-9]*) return 1 ;; esac
  case "${reste#* sur }" in ''|*[!0-9]*) return 1 ;; esac
}
resume_en_echec "${tests:-inconnu}" && bloc_echecs
echo "Tests : ${tests:-inconnu}"
[ -n "$spotbugs" ] && echo "Analyse statique : $spotbugs"
if [ "$code" -eq 0 ]; then
  echo "VERIFY OK"
else
  echo "VERIFY ECHEC (code $code)"
fi
exit "$code"
