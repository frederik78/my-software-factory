#!/usr/bin/env bash
# Tests de documentation : documentation et version de la factory, non-régression (sections qui ne testent aucun script, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "F-05 : documentation, version et cas réunis (CA-22 à CA-24)" \
  AGENTS.md factory/CHANGELOG.md factory/README.md factory/UPGRADE.md factory/scripts/criteres-sans-test.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/templates/.factory.conf factory/templates/AGENTS.md; then
# CA-22 : forme du test bash, deux clés, défauts et priorité, dans les endroits où un utilisateur les cherche.
# Chaque motif est cherché dans le PASSAGE concerné (de sa phrase d'ancrage à sa fin), jamais dans le fichier entier : un mot présent ailleurs ne suffit pas.
passage_entete='/^# Forme du test bash/{p=1} /^# Limites connues/{p=0} p'
passage_puce='/^- \*\*Tests bash\*\*/{p=1; print; next} p && /^  /{print; next} {p=0}'
passage_commande='/^- `scripts\/criteres-sans-test.sh/{p=1; print; next} p && /^  /{print; next} {p=0}'
passage_modele='/^# Traçabilité critères -> tests/{p=1} p'
for ancre in "factory/scripts/criteres-sans-test.sh|$passage_entete" "factory/README.md|$passage_puce" "AGENTS.md|$passage_commande" "factory/templates/AGENTS.md|$passage_commande" "factory/templates/.factory.conf|$passage_modele"; do
  f="${ancre%%|*}"; doc="$(lire_depot "$depot" "$f" | awk "${ancre#*|}")"
  verifier "ca22_$f : le passage existe" 0 "" test -n "$doc"
  # Les deux fichiers de la factory décrivent les clés sous leurs noms anglais (PRD 020, issue 020-02) ; les documents actifs suivent à l'issue 020-04.
  case "$f" in factory/scripts/criteres-sans-test.sh|factory/templates/.factory.conf) noms_cles="BASH_TEST_FUNCTIONS TESTS_DIR FACTORY_TESTS_DIR" ;; *) noms_cles="TESTS_BASH_FONCTIONS DOSSIER_TESTS FACTORY_DOSSIER_TESTS" ;; esac
  for motif in $noms_cles 'verifier "' 'verdict_cas' 'priorité'; do
    verifier "ca22_$f décrit « $motif »" 0 "" contient "$doc" "$motif"
  done
  if [ "$f" = factory/scripts/criteres-sans-test.sh ]; then # l'en-tête précise l'effet d'une valeur vide, différent pour chaque clé
    verifier "ca22_$f : BASH_TEST_FUNCTIONS vide = invalide" 0 "" contient "$doc" 'une valeur vide (quelle que soit la source) est invalide'
  fi
  if [ "$f" = factory/templates/.factory.conf ]; then # le modèle porte aussi les lignes de clés, avec leurs défauts
    verifier "ca22_$f : ligne de clé TESTS_DIR=" 0 "" contient_motif "$doc" '^TESTS_DIR='
    verifier "ca22_$f : ligne de clé BASH_TEST_FUNCTIONS=verifier verdict_cas" 0 "" contient_motif "$doc" '^BASH_TEST_FUNCTIONS=verifier verdict_cas$'
  fi
done
# CA-23 : tous les cas de CA-01 à CA-20 et CA-25 figurent dans cette suite, leur nom contient l'identifiant ; variables isolées en tête.
suite="$(lire_suite_depot "$depot")"
for n in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 25; do
  verifier "ca23_le cas ca${n}_ figure dans run.sh" 0 "" contient_motif "$suite" "^[^#]*[\"']ca${n}_"
done
unsets="$(grep -E '^unset ' <<<"$suite")"
for v in FACTORY_DOSSIER_TESTS FACTORY_TESTS_BASH_FONCTIONS DOSSIER_TESTS; do
  verifier "ca23_$v isolée de l'environnement appelant" 0 "" contient_motif "$unsets" "(^| )$v( |$)"
done
# CA-24 : version 1.21.0, entrée du CHANGELOG (changement et migration), README et guide de mise à jour.
entree="$(lire_depot "$depot" factory/CHANGELOG.md | awk '/^## /{p = ($0 == "## 1.21.0")} p')" # l'entrée 1.21.0, quelle que soit la version courante
verifier "ca24_le CHANGELOG a une entrée 1.21.0" 0 "" contient_motif "$(head -n1 <<<"$entree")" '^## 1\.21\.0$'
for motif in 'tests bash' 'TESTS_BASH_FONCTIONS' 'DOSSIER_TESTS' 'Migration : remplacer `factory/`' 'sans action'; do
  verifier "ca24_entrée 1.21.0 du CHANGELOG : « $motif »" 0 "" contient "$entree" "$motif"
done
for f in factory/README.md factory/UPGRADE.md; do
  doc="$(lire_depot "$depot" "$f")"
  for motif in 'tests bash' 'TESTS_BASH_FONCTIONS' 'DOSSIER_TESTS'; do
    verifier "ca24_$f mentionne « $motif »" 0 "" contient "$doc" "$motif"
  done
done

cd "$racine_tmp" || exit 1 # quitte ce dépôt : les fonctions d'aide d'écriture qui suivent refusent d'agir hors du dossier temporaire (PRD 014)
fi


# PRD 005, issue 005-03 : documentation du format consolidé, version 1.25.0, tests regroupés, non-régression de F-01.
if section "documentation, version et non-régression (PRD 005, issue 005-03)" \
  docs/prd/005-format-revue-consolide.md docs/reviews docs/reviews/ docs/reviews/003-01.md docs/reviews/README.md factory/CHANGELOG.md factory/README.md \
  factory/UPGRADE.md factory/VERSION factory/assets/pico.classless.min.css factory/prompts/report-format.md factory/scripts/criteres-sans-test.sh \
  factory/scripts/dashboard.sh factory/scripts/etat-issues.sh factory/scripts/fin-issue.sh factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh \
  factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh \
  factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh factory/scripts/statuts.table factory/scripts/tests/golden \
  factory/scripts/verdict-revue.sh factory/scripts/verify-clean.sh factory/templates/docs/reviews/README.md scripts/statuts.sh; then
f7_rr="docs/reviews/README.md"; f7_phrase() { lire_depot "$depot" "$f5_rf" | grep -F "L'orchestrateur lit d'abord"; } # le dernier paragraphe du rapport du reviewer
# CA-19 : documentation du format.
verifier "ca19_docs/reviews/README.md est identique à son modèle (factory/templates/docs/reviews/README.md)" 0 "" test "$(lire_depot "$depot" "$f7_rr")" = "$(lire_depot "$depot" "$f5_tpl")"
for f7_d in "$f7_rr" "$f5_tpl"; do
  verifier "ca19_$f7_d : première ligne unique VERDICT: <valeur>, seule ligne VERDICT: du fichier, tenue par la session" 0 "" f5_ligne "$f7_d" 'Première ligne.*`VERDICT: <valeur>`.*seule ligne `VERDICT:`.*La session la met à jour'
  verifier "ca19_$f7_d : « Verdict de l'itération : <valeur> » remplace la ligne VERDICT: du rapport, écrit par la session" 0 "" f5_ligne "$f7_d" 'Verdict de l.itération : <valeur>.*remplace la ligne `VERDICT:` du rapport'
  verifier "ca19_$f7_d : l'orchestrateur seul écrit le fichier, le relecteur reste en lecture seule" 0 "" f5_ligne "$f7_d" "seul écrit ce fichier ; le relecteur reste en lecture seule"
done
verifier "ca19_report-format.md, dernier paragraphe du rapport du reviewer : la session écrit la ligne de tête et remplace la ligne VERDICT: du rapport par « Verdict de l'itération »" 0 "" test -n "$(f7_phrase | grep -F 'ligne de tête' | grep -F 'remplace' | grep -F 'Verdict de l'"'"'itération' | grep -F 'verdict-revue.sh')"
verifier "ca19_report-format.md : le paragraphe ne dit plus que le rapport est sauvegardé tel quel" 0 "" test -z "$(f7_phrase | grep -F 'sauvegarde le rapport du reviewer tel quel')"
verifier "ca19_report-format.md : la carte « Pour l'humain » reste écrite par la session, jamais par le reviewer" 0 "" test -n "$(f7_phrase | grep -F 'Pour l'"'"'humain' | grep -F 'jamais par le reviewer')"
f7_rd="$(lire_depot "$depot" factory/README.md)"
verifier "ca19_factory/README.md : l'avis A16 figure au catalogue avec son texte exact" 0 "" test "$(grep -c -x -F '| A16 | avis | `issue <id>` | `fichier de revue mal formé <chemin> : <cause>` ; causes : `plus d'"'"'une ligne VERDICT:`, `la première ligne n'"'"'est pas la ligne VERDICT:` |' <<<"$f7_rd")" = 1
verifier "ca19_factory/README.md : le format consolidé est décrit (ligne de tête unique, Verdict de l'itération qui remplace la ligne du rapport, écrit par la session)" 0 "" test -n "$(grep -F '*Format*' <<<"$f7_rd" | grep -F 'ligne de tête' | grep -F 'seule ligne `VERDICT:`' | grep -F 'Verdict de l'"'"'itération' | grep -F 'remplace la ligne `VERDICT:` du rapport')" -a -n "$(grep -F '*Qui écrit*' <<<"$f7_rd" | grep -F 'session seule')"
verifier "ca19_factory/README.md : l'avis A16 est décrit dans le guide d'utilisation de statuts.sh et dans la nouveauté 1.25.0" 0 "" test -n "$(grep -F 'scripts/statuts.sh [--table]' <<<"$f7_rd" | grep -F 'A16' | grep -F '1.25.0')" -a -n "$(grep -F '*Avis A16*' <<<"$f7_rd" | grep -F 'mal formé' | grep -F 'sans le remplacer')"
# CA-20 : version, CHANGELOG, UPGRADE, README.
f7_v="$(lire_depot "$depot" factory/VERSION | head -n1)"; f7_cl="$(lire_depot "$depot" factory/CHANGELOG.md)"
f7_entree="$(awk '/^## /{p = ($0 == "## 1.25.0")} p' <<<"$f7_cl")"
f7_up="$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="(1.25.0)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')"
verifier "ca20_factory/VERSION ($f7_v) est au moins 1.25.0, la suivante libre après 1.24.1" 0 "" plus_recente_ou_egale "$f7_v" "1.25.0"
verifier "ca20_le CHANGELOG a une entrée 1.25.0, une seule fois" 0 "" test "$(grep -c -x '## 1.25.0' <<<"$f7_cl")" = 1
for f7_m in 'VERDICT:' "Verdict de l'itération" 'A16' 'report-format.md' 'verdict-revue.sh' 'deliver' 'docs/reviews/README.md' 'Migration : remplacer `factory/`' 'aucune migration de données' "avis attendus sur les revues d'avant F-01" 'plusieurs lignes de verdict'; do
  verifier "ca20_entrée 1.25.0 du CHANGELOG : « $f7_m »" 0 "" contient "$f7_entree" "$f7_m"
done
for f7_m in 'remplacez `factory/`' 'aucune migration de données' 'docs/reviews/README.md' 'A16' 'plusieurs lignes' 'ligne de tête'; do
  verifier "ca20_factory/UPGRADE.md, section 1.25.0 : « $f7_m »" 0 "" contient "$f7_up" "$f7_m"
done
# Réécrit par 010-03 (version 1.26.0, dont la section précède désormais celle de 1.25.0) : la section 1.25.0 existe et n'est précédée que de sections de versions plus récentes.
verifier "ca20_factory/UPGRADE.md : la section 1.25.0 n'est précédée que de sections de versions plus récentes" 0 "" version_a_sa_place 1.25.0 "$(lire_depot "$depot" factory/UPGRADE.md)"
verifier "ca20_factory/README.md mentionne la nouveauté (1.25.0)" 0 "" contient "$f7_rd" "(1.25.0)"
# CA-21 : les cas de CA-01 à CA-19 et CS-01 à CS-06 figurent dans la suite, avec dépôts jetables et environnement isolé.
f7_suite() { suite_sections_precedentes "$suite_plat" "fichier de revue consolidé : textes et lecture du verdict (PRD 005, issue 005-01)" "documentation, version et non-régression (PRD 005, issue 005-03)"; }
f7_manquants() { local id sec; sec="$(f7_suite)"; for id in ca01 ca02 ca03 ca04 ca05 ca06 ca07 ca08 ca09 ca10 ca11 ca12 ca13 ca14 ca15 ca16 ca17 ca18 ca19 cs01 cs02 cs03 cs04 cs05 cs06; do
  grep -Eq "^[[:space:]]*(verifier|verdict_cas|st_cas) \"${id}_" <<<"$sec" || echo "$id"; done; } # (le texte est lu avant : pipefail et grep -q coupent le tube)
verifier "ca21_chaque critère CA-01 à CA-19 et CS-01 à CS-06 de PRD 005 a un cas nommé par son identifiant dans la suite" 0 "" test -z "$(f7_manquants)"
verifier "ca21_chaque critère de PRD 005 (CA-01 à CA-22, CS-01 à CS-06 : 28) est couvert par exactement une issue (couverture-prd.sh)" 0 "OK .*28 critère" "$depot/scripts/couverture-prd.sh" docs/prd/005-format-revue-consolide.md
verifier "ca21_environnement isolé : GIT_CONFIG_GLOBAL et GIT_CONFIG_SYSTEM valent /dev/null, HOME est un dossier jetable de la suite" 0 "" d5_isole
f7_p="$(nouveau_projet)"; cd "$f7_p" && git init -q . || exit 1 # projet jetable courant (avant, laissé par une section précédente ; RG-02 du PRD 013)
verifier "ca21_dépôts jetables : le projet courant est sous le dossier jetable de la suite, sans remote" 0 "" d5_jetable
f7_reseau="$(printf '%s|%s|%s|%s' cu''rl wg''et ss''h n''c)" # les noms sont coupés : le garde-fou « sans réseau » de ca36 lit tout ce fichier
verifier "ca21_sans réseau : les cas de PRD 005 n'appellent aucune commande réseau ni d'échange avec un dépôt distant" 0 "" test "$(f7_suite | grep -c -E -e "(^|[^a-z_-])($f7_reseau)([^a-z]|\$)" -e 'git[^|;]* (fe''tch|pu''ll|clo''ne|ls-re''mote)')" = 0
# CA-22 : rien d'autre n'a changé (scripts de lecture, leurs tests, revues existantes).
base_f12="94c66a8^" # juste avant le premier commit de F-12 (découpage du PRD 005 en issues)
commits_f12() { git -C "$depot" log --no-merges --format=%H -E --grep='005-0[1-9]' "$base_f12..HEAD"; }
f12_fichiers() { local c; for c in $(commits_f12); do git -C "$depot" show --no-renames --name-only --format= "$c" -- "$@"; done; }
f12_modifie() { # revues présentes à la base de F-12, modifiées ou supprimées par un commit de F-12
  local c f; for c in $(commits_f12); do git -C "$depot" show --no-renames --diff-filter=MD --name-only --format= "$c" -- 'docs/reviews/[0-9]*.md'; done | sort -u |
    while read -r f; do git -C "$depot" cat-file -e "$base_f12:$f" 2>/dev/null && echo "$f"; done
}
f12_lignes_retirees() { local c; for c in $(commits_f12); do git -C "$depot" show -U0 --format= "$c" -- factory/scripts/tests/run.sh | grep '^-[^-]'; done; }
# Le contrôle voit une violation (dépôt jetable) : un commit « 005-05 » qui touche fin-issue.sh et une revue existante est détecté ; limite assumée : un commit de F-12 sans « 005-0x » dans son message n'est pas attribué à F-12.
ca22_j="$racine_tmp/ca22"; mkdir -p "$ca22_j/factory/scripts" "$ca22_j/docs/reviews"; git -C "$ca22_j" init -q -b develop .
printf 'a\n' > "$ca22_j/factory/scripts/fin-issue.sh"; printf 'a\n' > "$ca22_j/factory/scripts/dashboard.sh"; printf 'a\n' > "$ca22_j/docs/reviews/003-01.md"
git -C "$ca22_j" add -A; git -C "$ca22_j" -c user.name=t -c user.email=t@t commit -q -m "base"
printf 'b\n' > "$ca22_j/factory/scripts/fin-issue.sh"; printf 'b\n' > "$ca22_j/docs/reviews/003-01.md"
git -C "$ca22_j" add -A; git -C "$ca22_j" -c user.name=t -c user.email=t@t commit -q -m "feat: 005-05 touche tout"
printf 'b\n' > "$ca22_j/factory/scripts/dashboard.sh"
git -C "$ca22_j" add -A; git -C "$ca22_j" -c user.name=t -c user.email=t@t commit -q -m "feat: sans identifiant d'issue"
ca22_d() { local d0="$depot" b0="$base_f12"; depot="$ca22_j"; base_f12="HEAD~2"; echo "$(f12_fichiers factory/scripts/fin-issue.sh factory/scripts/dashboard.sh)|$(f12_modifie)"; depot="$d0"; base_f12="$b0"; }
verifier "ca22_le contrôle détecte un commit « 005-05 » qui modifie fin-issue.sh et une revue existante ; la limite (commit sans « 005-0x » qui modifie dashboard.sh, non attribué à F-12) est bornée" 0 "" test "$(ca22_d)" = "factory/scripts/fin-issue.sh|docs/reviews/003-01.md"
if depot_git "$depot" && git -C "$depot" cat-file -e "$base_f12^{commit}" 2>/dev/null && [ -n "$(commits_f12)" ]; then
  verifier "ca22_l'historique de F-12 est lisible (au moins un commit de F-12 trouvé)" 0 "" test -n "$(commits_f12)"
  verifier "ca22_aucun commit de F-12 ne touche verdict-revue.sh, fin-issue.sh, etat-issues.sh, dashboard.sh ni tests/golden (comparaison vide)" 0 "" test -z "$(f12_fichiers factory/scripts/verdict-revue.sh factory/scripts/fin-issue.sh factory/scripts/etat-issues.sh factory/scripts/dashboard.sh factory/scripts/tests/golden)"
  verifier "ca22_aucun commit de F-12 ne retire de ligne de run.sh qui nomme verdict-revue, fin-issue, dashboard ou etat-issues (hors ca22_)" 0 "" test -z "$(f12_lignes_retirees | grep -v 'ca22_' | grep -E 'verdict-revue|fin-issue|dashboard|etat-issues')"
  verifier "ca22_aucune revue de docs/reviews présente avant F-12 n'est modifiée par F-12 (comparaison vide)" 0 "" test -z "$(f12_modifie)"
else
  ok "ca22_historique Git de F-12 absent (copie propre ou clone partiel) : comparaison des commits non faite"
fi
fi
# PRD 013, issue 013-06 : documentation et version des huit besoins du coût des livraisons (RG-34, CA-37).
if section "coût des livraisons : documentation et version (PRD 013, issue 013-06)" \
  factory/VERSION factory/CHANGELOG.md factory/UPGRADE.md factory/README.md AGENTS.md factory/templates/AGENTS.md factory/templates/.factory.conf \
  factory/scripts/tests/run.sh factory/scripts/verify-clean.sh factory/scripts/fin-issue.sh factory/scripts/taille-revue.sh factory/scripts/consigner.sh \
  factory/scripts/criteres-sans-test.sh scripts/criteres-sans-test.sh docs/issues/ docs/prd/ factory/scripts/tests/lib/communs.sh \
  scripts/consigner.sh scripts/taille-revue.sh scripts/verify-clean.sh; then
cl_v=1.34.0 # la version suivante libre au départ de l'issue 013-06 (1.33.0 est celle de develop)
cl_ligne() { lire_depot "$depot" "$1" | grep_entier -F -- "$2"; } # cl_ligne <chemin> <phrase exacte> : une ligne du fichier la contient
cl_sec() { lire_depot "$depot" "$1" | awk -v t="$2" 'index($0, t) == 1 { p = 1; print; next } /^## / { p = 0 } p'; } # la section dont le titre commence par <t>
cl_changelog="$(cl_sec factory/CHANGELOG.md "## $cl_v")"; cl_upgrade="$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="($cl_v)" 'index($0, v) && /^## / { p = 1; print; next } /^## / { p = 0 } p')"
verifier "ca37_la_version_est_la_suivante_libre_ou_une_plus_recente" 0 "" plus_recente_ou_egale "$(lire_depot "$depot" factory/VERSION | head -n1)" "$cl_v"
verifier "ca37_le_changelog_a_une_section_pour_la_version_et_garde_les_sections_existantes" 0 "" test -n "$cl_changelog" -a "$(lire_depot "$depot" factory/CHANGELOG.md | grep -c '^## 1\.3[0-3]\.0$')" = 4
verifier "ca37_le_changelog_nomme_les_huit_besoins" 0 "" sh -c 'for b in F-24 F-26 F-27 F-28 F-29 F-30 F-31 F-37; do printf "%s\n" "$0" | grep -qF -- "$b" || exit 1; done' "$cl_changelog"
verifier "ca37_le_changelog_donne_les_mesures_m1_a_m4_avec_leurs_chiffres" 0 "" sh -c 'for m in "M1 " "M2 " "M3 " "M4 "; do printf "%s\n" "$0" | grep -E -- "^- .*${m}.*[0-9]" >/dev/null || exit 1; done' "$cl_changelog"
verifier "ca37_le_changelog_dit_m1_3k_plus_2_avant_k_plus_1_apres" 0 "" contient "$cl_changelog" '`3k + 2` avant, `k + 1` après'
verifier "ca37_l_upgrade_a_une_section_pour_la_version" 0 "" test -n "$cl_upgrade"
for cl_m in 'remplacez `factory/`' 'relancez `./factory/sync.sh`' '`REUSE_SUITE_RESULT`' 'défaut `yes`' 'factory-verify-results' 'supprimable sans risque' 'ligne `Commit relu :` absente' 'aucune donnée migrée'; do
  verifier "ca37_l_upgrade_dit_$(printf '%s' "$cl_m" | tr -c 'A-Za-z0-9\n' '_')" 0 "" contient "$cl_upgrade" "$cl_m"
done
for cl_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca37_${cl_f}_liste_consigner_sh_et_ses_etapes" 0 "" cl_ligne $cl_f '- `scripts/consigner.sh <étape> …` : consigne une étape de livraison en un seul commit (`demarrer`, `en-revue`, `revue`, `cloturer`, `passation`), la transition d'"'"'un besoin (`besoin <id> <transition>`) ou une décision (`decision`) ; lance `scripts/statuts.sh` et refuse sans rien écrire s'"'"'il signale une erreur'
  verifier "ca37_${cl_f}_liste_taille_revue_sh" 0 "" cl_ligne $cl_f '- `scripts/taille-revue.sh <base>` : classe la plage `<base>..HEAD` en `REVUE REDUITE` ou `REVUE COMPLETE` (un seul relecteur ou les trois), en lecture seule'
  verifier "ca37_${cl_f}_liste_les_options_de_run_sh_sous_sa_ligne" 0 "" cl_ligne $cl_f '  Options : `--section <texte>` (répétable), `--touchees <base>` (les sections que touche `<base>..HEAD` : l'"'"'usage pendant le développement) et `--lister-sections` ; sans option, la suite complète tourne (fin d'"'"'issue, avant une fusion) ; hors conteneur (suites sur la machine), jamais deux suites en même temps'
  verifier "ca37_${cl_f}_dit_que_verify_clean_reutilise_le_resultat_du_meme_commit" 0 "" cl_ligne $cl_f '- `scripts/verify-clean.sh [--sans-reutilisation]` : la même vérification dans une copie propre du dépôt, hors IDE (à utiliser par les agents et chaque fois qu'"'"'un IDE est ouvert) ; réutilise le résultat vert du même commit (clé `REUSE_SUITE_RESULT`, défaut `yes`)'
done
verifier "ca37_le_modele_factory_conf_decrit_reuse_suite_result" 0 "" test "$(lire_depot "$depot" factory/templates/.factory.conf | grep -c '^REUSE_SUITE_RESULT=yes$')" = 1 -a "$(lire_depot "$depot" factory/templates/.factory.conf | grep -B3 '^REUSE_SUITE_RESULT=yes$' | grep -c 'verify-clean.sh')" -ge 1
verifier "ca37_le_readme_decrit_la_cle_reuse_suite_result" 0 "" cl_ligne factory/README.md '| `REUSE_SUITE_RESULT` | `yes` |'
verifier "ca37_le_readme_decrit_les_options_de_run_sh_et_verify_clean" 0 "" test "$(lire_depot "$depot" factory/README.md | grep -c -- '--touchees <base>')" -ge 1 -a "$(lire_depot "$depot" factory/README.md | grep -c -- '--sans-reutilisation')" -ge 1
verifier "ca37_le_readme_decrit_les_etapes_passation_besoin_et_decision_de_consigner_sh" 0 "" sh -c 'l="$(printf "%s\n" "$0" | grep -F "| \`scripts/consigner.sh\` |")"; for e in "passation <issue> contexte <note>" "consigne <faits>" "besoin <id>" "decision <texte> <besoin>"; do printf "%s\n" "$l" | grep -qF -- "$e" || exit 1; done' "$(lire_depot "$depot" factory/README.md)"
verifier "ca37_le_readme_ne_fait_plus_lancer_fin_issue_par_le_developer" 0 "" test "$(lire_depot "$depot" factory/README.md | grep -c 'fin-issue.sh` (le développeur avant son rapport)')" = 0
for cl_h in "factory/scripts/tests/run.sh|--touchees <base>" "factory/scripts/verify-clean.sh|REUSE_SUITE_RESULT" "factory/scripts/fin-issue.sh|suite réutilisée" "factory/scripts/taille-revue.sh|REVUE REDUITE" "factory/scripts/consigner.sh|passation <issue> contexte <note>"; do
  verifier "ca37_l_en_tete_de_${cl_h%%|*}_decrit_${cl_h#*|}" 0 "" test "$(lire_depot "$depot" "${cl_h%%|*}" | sed -n '1,/^set /p' | grep -cF -- "${cl_h#*|}")" -ge 1
done
cl_sans_test() { local id out=""; for id in 013-01 013-02 013-03 013-04 013-05 013-06 013-07; do (cd "$depot" && env -u DOSSIER_TESTS -u FACTORY_DOSSIER_TESTS scripts/criteres-sans-test.sh "$id" 2>&1 | grep_entier '^OK ') || out="$out $id"; done; echo "$out"; }
verifier_exact "ca37_aucun_critere_sans_test_pour_les_sept_issues_du_prd_013" 0 "" cl_sans_test
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
