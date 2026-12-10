#!/usr/bin/env bash
# Tests de documentation : règles d'AGENTS.md et de son modèle, et leurs reprises dans les prompts et skills (sections qui ne testent aucun script, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "limite des itérations de revue (documentation)" \
  '.github/*' 'docs/adr/*' 'docs/agents/*' 'factory/*' 'scripts/*' .factory.conf .gitignore AGENTS.md CLAUDE.md GLOSSARY.md README.md \
  docs/constats-recurrents.md docs/issues/ docs/lessons.md docs/prd/ docs/reviews/; then
restes="$(chercher_depot "$depot" -i "3 itérations|trois itérations" factory/CHANGELOG.md "${suite_exclus[@]}" "docs/prd/*" "docs/issues/*" "docs/reviews/*" | head -5 | tr '\n' '|')"
deliver="$(lire_depot "$depot" factory/skills/deliver/SKILL.md)"; conf_modele="$(lire_depot "$depot" factory/templates/.factory.conf)"
[ -z "$restes" ] && ok "plus aucune limite « 3 itérations » écrite en dur (hors CHANGELOG, PRD, issues, revues et ce test)" || ko "limite « 3 itérations » écrite en dur" "$restes"
printf '%s\n' "$deliver" | grep_entier 'scripts/config-factory.sh --max-iterations' && printf '%s\n' "$deliver" | grep_entier 'scripts/notifier.sh' && ok "/deliver : limite lue par config-factory.sh, blocage notifié par notifier.sh" || ko "/deliver : limite et notification"
printf '%s\n' "$deliver" | grep_entier "au moins un BLOQUANT" && printf '%s\n' "$deliver" | grep_entier "IMPORTANT.*sans courriel" && ok "/deliver : courriel seulement s'il reste au moins un BLOQUANT (IMPORTANT seuls : remontés sans courriel)" || ko "/deliver : courriel réservé aux BLOQUANT"
printf '%s\n' "$deliver" | grep_entier 'transition de mise en revue' && printf '%s\n' "$deliver" | grep_entier 'docs: issue <id> en revue' && printf '%s\n' "$deliver" | grep_entier 'transition de retour en corrections' && printf '%s\n' "$deliver" | grep_entier 'docs: issue <id> en cours' && ok "/deliver : la mise en revue précède la première relecture et le retour en corrections repart au développeur, par les transitions de la table (commits « docs: issue <id> en revue » et « … en cours »)" || ko "/deliver : transitions de mise en revue et de retour en corrections"
printf '%s\n' "$conf_modele" | grep_entier -x 'NOTIFICATION_COMMAND=' && printf '%s\n' "$conf_modele" | grep_entier 'NOTIFICATION_COMMAND=sendmail -oi' && [ -z "$(chercher_depot "$depot" -i '(sendmail|mail) +-t([^a-z]|$)' factory/CHANGELOG.md "${suite_exclus[@]}")" ] && ok "exemple sendmail -oi (destinataire en argument), aucun exemple avec -t (sendmail ou mail)" || ko "exemple avec -t" "$(chercher_depot "$depot" -i '(sendmail|mail) +-t([^a-z]|$)' factory/CHANGELOG.md "${suite_exclus[@]}" | head -5 | tr '\n' '|')"
[ "$(lire_depot "$depot" AGENTS.md | grep -c 'MAX_ITERATIONS_REVUE')" -ge 2 ] && [ "$(lire_depot "$depot" factory/templates/AGENTS.md | grep -c 'MAX_ITERATIONS_REVUE')" -ge 2 ] && ok "AGENTS.md et son modèle : limite MAX_ITERATIONS_REVUE aux étapes 4 et 5" || ko "AGENTS.md : MAX_ITERATIONS_REVUE aux étapes 4 et 5"
adresses="$({ printf '%s\n' "$conf_modele"; lire_depot "$depot" .factory.conf; } | grep -oE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+' | grep -v '@example\.com$' | tr '\n' ' ')"
[ -n "$conf_modele" ] && [ -z "$adresses" ] && ok "modèle .factory.conf : aucune adresse réelle (example.com seulement)" || ko "adresses du modèle .factory.conf" "$adresses"
lire_depot "$depot" .gitignore | grep_entier -x '.factory.local.conf' && lire_depot "$depot" factory/templates/.gitignore | grep_entier -x '.factory.local.conf' && ok ".factory.local.conf ignoré par git (dépôt et modèle)" || ko ".factory.local.conf dans les .gitignore"
fi

if section "règle du framework d'abord (documentation)" \
  'docs/adr/*' 'factory/stacks/*' AGENTS.md factory/prompts/briefs/developer.md factory/prompts/briefs/reviewer.md factory/prompts/code-reviewer.md \
  factory/prompts/developer.md factory/prompts/report-format.md factory/skills/deliver/* factory/templates/AGENTS.md \
  factory/templates/docs/adr/0000-template.md; then
for f in factory/prompts/code-reviewer.md factory/prompts/report-format.md factory/prompts/briefs/developer.md factory/prompts/briefs/reviewer.md factory/skills/deliver/SKILL.md factory/stacks/java-maven/README.md; do
  lire_depot "$depot" "$f" | grep_entier -i "framework" && ok "$f parle du framework d'abord" || ko "$f : règle du framework absente"
done
lire_depot "$depot" factory/prompts/developer.md | grep_entier "Le framework d'abord" && ok "developer.md : règle du framework d'abord" || ko "developer.md : règle du framework absente"
lire_depot "$depot" factory/prompts/report-format.md | grep_entier "^## Code écrit à la place du framework$" && lire_depot "$depot" factory/skills/deliver/SKILL.md | grep_entier "Code écrit à la place du framework" && ok "section du rapport contrôlée par /deliver" || ko "section du rapport non contrôlée par /deliver"
lire_depot "$depot" factory/prompts/code-reviewer.md | grep_entier "écrit à la main.*constat IMPORTANT" && ok "reviewer : équivalent injustifié = IMPORTANT" || ko "reviewer : gravité du constat framework"
lire_depot "$depot" factory/templates/AGENTS.md | grep_entier "Le framework d'abord" && lire_depot "$depot" factory/templates/docs/adr/0000-template.md | grep_entier "Mécanismes du framework" && ok "modèles AGENTS.md et ADR : règle présente" || ko "modèles AGENTS.md et ADR : règle absente"
fi

if section "référence de code (documentation)" \
  'docs/adr/*' 'factory/stacks/*' AGENTS.md factory/prompts/briefs/developer.md factory/prompts/briefs/reviewer.md factory/prompts/code-reviewer.md \
  factory/prompts/developer.md factory/prompts/report-format.md factory/skills/deliver/* factory/templates/AGENTS.md \
  factory/templates/docs/adr/0000-template.md; then
guide_java=$(lire_depot "$depot" factory/stacks/java-maven/README.md)
for motif in "Spring d'abord, JHipster comme modèle" "raw.githubusercontent.com/jhipster/.*/v[0-9]" "Pas de générateur, pas de clone" "Sans frontend" "| Angular |" "| React |" "| Vue |" "Session et CSRF" "jhipster-framework"; do
  printf '%s\n' "$guide_java" | grep_entier "$motif" && ok "guide java : $motif" || ko "guide java : $motif absent"
done
lire_depot "$depot" factory/templates/AGENTS.md | grep_entier "La référence de code" && lire_depot "$depot" factory/templates/docs/adr/0000-template.md | grep_entier "^### Référence de code$" && ok "modèles AGENTS.md et ADR : référence de code" || ko "modèles AGENTS.md et ADR : référence de code absente"
lire_depot "$depot" factory/prompts/developer.md | grep_entier "factory/stacks/<stack>/README.md" && ok "developer.md renvoie au guide de la stack" || ko "developer.md : renvoi au guide de la stack absent"
lire_depot "$depot" factory/prompts/report-format.md | grep_entier "^## Alignement sur la référence$" && lire_depot "$depot" factory/skills/deliver/SKILL.md | grep_entier "Alignement sur la référence" && ok "alignement du rapport contrôlé par /deliver" || ko "alignement du rapport non contrôlé par /deliver"
lire_depot "$depot" factory/prompts/code-reviewer.md | grep_entier "sans raison est un constat IMPORTANT" && ok "reviewer : écart à la référence sans raison = IMPORTANT" || ko "reviewer : gravité de l'écart à la référence"
for f in factory/prompts/briefs/developer.md factory/prompts/briefs/reviewer.md; do
  lire_depot "$depot" "$f" | grep_entier "Référence" && ok "$f : champ référence" || ko "$f : champ référence absent"
done
fi

if section "langue du code (documentation)" \
  'factory/stacks/*' factory/prompts/code-reviewer.md factory/prompts/developer.md factory/templates/AGENTS.md; then
for f in factory/templates/AGENTS.md factory/prompts/developer.md factory/prompts/code-reviewer.md factory/stacks/java-maven/README.md; do
  lire_depot "$depot" "$f" | grep_entier "classes techniques sont impérativement en anglais" && ok "$f : classes techniques en anglais" || ko "$f : règle de langue absente"
done
fi

if section "liste d'escalade (CA-16)" \
  AGENTS.md factory/templates/AGENTS.md; then
escalade_manque() { # escalade_manque <fichier> : affiche les éléments absents DE LA SECTION ; code 1 s'il en manque
  local txt manque=""
  # la section seule (du titre au « ## » suivant) : une chaîne citée ailleurs dans le fichier ne compte pas
  txt="$(lire_depot "$depot" "$1" | awk '/^## /{ d = ($0 == "## Sujets à remonter à l'"'"'utilisateur") } d')"
  [ -n "$txt" ] || manque="$manque section"
  for sujet in "1. secrets et identifiants" "2. authentification et autorisation" "3. dépendance et licence" "4. déploiement et CI" "5. contrat d'un service externe" "6. écart avec le PRD"; do
    printf '%s\n' "$txt" | grep_entier "^$sujet" || manque="$manque [$sujet]"
  done
  printf '%s\n' "$txt" | grep_entier "s'arrête et ne décide pas seul" || manque="$manque arrêt"
  printf '%s\n' "$txt" | grep_entier '`## QUESTIONS`' || manque="$manque QUESTIONS"
  printf '%s\n' "$txt" | grep_entier '`## À trancher par l'"'"'utilisateur`' || manque="$manque A-trancher"
  printf '%s\n' "$txt" | grep_entier "tous les rôles (session, developer, code-reviewer, spec-writer)" || manque="$manque roles"
  printf '%s\n' "$txt" | grep_entier "Le code-reviewer ne le classe jamais « mineur »" || manque="$manque reviewer-pas-mineur"
  printf '%s\n' "$txt" | grep_entier "complète les règles existantes sans les contredire" || manque="$manque RG-15"
  echo "manque :$manque"; [ -z "$manque" ]
}
verifier "ca16_modèle AGENTS.md : six sujets, arrêt, deux destinations, tous les rôles" 0 "" escalade_manque factory/templates/AGENTS.md
verifier "ca16_AGENTS.md du dépôt : six sujets, arrêt, deux destinations, tous les rôles" 0 "" escalade_manque AGENTS.md
fi

# PRD 009, issue 009-02 : règles de l'orchestrateur sans clé (1, 2, 6, 7, 8) dans AGENTS.md, son modèle et la skill deliver.
if section "règles de l'orchestrateur sans clé (PRD 009, issue 009-02)" \
  'factory/*' AGENTS.md docs/prd/1.md docs/reviews/009-90.md scripts/config-factory.sh scripts/fin-issue.sh scripts/statuts.sh scripts/worktree-issue.sh; then
o9_regles() { awk '/^\*\*Règles de l.orchestrateur\*\*/ { p = 1; next } p && /^\*\*/ { p = 0 } p && /^## / { p = 0 } p' <<<"$1"; } # le bloc des huit règles de la section Orchestration
o9_regle() { awk -v n="$2" 'index($0, "- Règle " n ",") == 1 { p = 1; print; next } /^- / || /^$/ { p = 0 } p' <<<"$1"; } # o9_regle <bloc> <n> : la puce de la règle n (lignes de suite comprises)
o9_etape() { awk -v t="$2" 'index($0, t) == 1 { p = 1; print; next } /^[0-9]+\. \*\*/ || /^## / { p = 0 } p' <<<"$1"; } # o9_etape <texte> <début de la ligne> : une étape de la séquence
for o9f in AGENTS.md factory/templates/AGENTS.md; do
  o9t="$(lire_depot "$depot" "$o9f")"; o9b="$(o9_regles "$(o9_section "$o9t" '## Orchestration')")"
  for o9n in 1 2 3 4 5 6 7 8; do
    o9p="$(o9_regle "$o9b" "$o9n")"
    verifier "ca05_$o9f : la règle $o9n est une puce de trois lignes au plus" 0 "" test -n "$o9p" -a "$(wc -l <<<"$o9p" | tr -d ' ')" -le 3
    verifier "ca05_$o9f : la règle $o9n renvoie à factory/skills/deliver/SKILL.md" 0 "" contient "$o9p" 'factory/skills/deliver/SKILL.md'
  done
  verifier "ca05_$o9f : le bloc contient exactement huit puces de règle" 0 "" test "$(grep -c '^- Règle [1-8],' <<<"$o9b")" = 8
  for o9c in BESOIN_FAIT_AUTO NETTOYAGE_APRES_FUSION DEMARRAGE_AUTO; do
    verifier "ca05_$o9f : la clé $o9c est nommée avec son défaut non" 0 "" contient_motif "$o9b" "$o9c.*défaut .non."
  done
  verifier "ca05_$o9f : la règle 3 (besoin clos) nomme sa clé" 0 "" contient "$(o9_regle "$o9b" 3)" 'BESOIN_FAIT_AUTO'
  verifier "ca05_$o9f : la règle 4 (nettoyage) nomme sa clé" 0 "" contient "$(o9_regle "$o9b" 4)" 'NETTOYAGE_APRES_FUSION'
  verifier "ca05_$o9f : la règle 5 (démarrage) nomme sa clé" 0 "" contient "$(o9_regle "$o9b" 5)" 'DEMARRAGE_AUTO'
  verifier "ca05_$o9f : la clôture du besoin n'est écrite qu'une fois (étape 6)" 0 "" test "$(grep -cF 'en retard : toutes les issues sont Fait et fusionnées dans develop' <<<"$o9t")" = 1
  verifier "ca05_$o9f : l'étape 6 est conditionnelle (clé BESOIN_FAIT_AUTO)" 0 "" contient "$(o9_etape "$(o9_section "$o9t" '## Orchestration')" '6. **Clôture**')" 'BESOIN_FAIT_AUTO'
  verifier "ca05_$o9f : la règle 1 renvoie à la section « Sujets à remonter à l'utilisateur » sans recopier sa liste" 0 "" test "$(contient "$(o9_regle "$o9b" 1)" "Sujets à remonter à l'utilisateur" && echo oui)" = oui -a -z "$(grep -iE 'secrets et identifiants|authentification et autorisation|dépendance et licence|déploiement et CI' <<<"$(o9_regle "$o9b" 1)")"
  verifier "ca05_$o9f : la ligne de commandes de config-factory.sh cite les trois options" 0 "" contient_motif "$(grep -F -e '- `scripts/config-factory.sh' <<<"$o9t")" '--nettoyage-apres-fusion.*--besoin-fait-auto.*--demarrage-auto'
done
verifier "ca05_AGENTS.md et son modèle portent les mêmes huit règles et les mêmes clés" 0 "" test -n "$(o9_regles "$o9_agents")" -a "$(o9_regles "$o9_agents")" = "$(o9_regles "$o9_modele")"

# CA-06, CS-08 : règle 1 (constats sérieux) dans la skill, étape 4, et dans AGENTS.md.
o9_etape4="$(o9_section "$o9_deliver" '## 4. Corriger')"
for o9m in "sans consulter l'utilisateur ni attendre son accord" 'y compris ceux de `/code-review`' "Sujets à remonter à l'utilisateur" "contredit une décision déjà prise par l'utilisateur" 'MINEUR' 'MAX_ITERATIONS_REVUE' 'Règle d'"'"'arrêt'; do
  verifier "ca06_skill deliver, étape 4 : « $o9m »" 0 "" contient "$o9_etape4" "$o9m"
done
verifier "ca06_skill deliver : un MINEUR n'est pas corrigé d'office" 0 "" contient "$o9_etape4" "ne les corrige pas d'office"
verifier "cs08_skill deliver : un constat qui touche un sujet de la liste d'escalade n'est jamais renvoyé d'office au developer" 0 "" contient_motif "$o9_etape4" "jamais renvoy.* d.office"
verifier "cs08_skill deliver : la liste d'escalade n'est pas recopiée (aucun des six sujets en entier)" 0 "" test -z "$(grep -iE 'secrets et identifiants|authentification et autorisation|dépendance et licence|déploiement et CI' <<<"$o9_etape4")"
verifier "cs08_skill deliver : le relecteur ne les classe jamais MINEUR" 0 "" contient "$o9_etape4" "ne les classe jamais MINEUR"
for o9f in AGENTS.md factory/templates/AGENTS.md; do
  o9p="$(o9_regle "$(o9_regles "$(o9_section "$(lire_depot "$depot" "$o9f")" '## Orchestration')")" 1)"
  verifier "cs08_$o9f : la règle 1 exclut du renvoi d'office les sujets de la liste d'escalade" 0 "" contient_motif "$o9p" "Sujets à remonter.*(décide|décid)"
  verifier "cs08_$o9f : la règle 1 renvoie au developer sans consulter l'utilisateur seulement sans choix de conception" 0 "" contient_motif "$o9p" "sans choix de conception.*sans consulter l.utilisateur"
done

# CA-07 : règle 2 (worktrees centralisés) dans la skill ; creer place le dossier dans le conteneur bare ou en dossier frère ; aucun chemin propre à un poste dans factory/.
o9_etape0="$(o9_section "$o9_deliver" '## 0. Préparer')$(lire_fichier_depot "$depot" factory/skills/deliver/worktrees-hotfix.md)" # l'étape 0 : le noyau et l'annexe des worktrees (règle 2, correctif urgent)
for o9m in 'un worktree par issue' 'dossiers frères' 'conteneur unique' 'structure bare' 'scripts/worktree-issue.sh initialiser' "sur demande explicite de l'utilisateur" 'jamais pendant une livraison' "chemin du conteneur" "propre à un poste"; do
  verifier "ca07_skill deliver, règle 2 : « $o9m »" 0 "" contient "$o9_etape0" "$o9m"
done
o9_creer() { # dépôt jetable : conteneur bare puis dépôt classique ; affiche « bare:<ok|ko> classique:<ok|ko> »
  garde_git o9_creer || return $?
  local d src c nomp r1 r2 sortie_cl
  d="$(mktemp -d "$racine_tmp/o9.XXXXXX")"; src="$d/src"; mkdir -p "$src/factory" "$src/scripts" "$src/docs/issues"
  cp -R "$factory/scripts" "$src/factory/scripts"; rm -rf "$src/factory/scripts/tests"
  local s; for s in "$src"/factory/scripts/*.sh; do ln -s "../factory/scripts/$(basename "$s")" "$src/scripts/$(basename "$s")"; done
  printf '#!/bin/sh\nexit 0\n' > "$src/factory/sync.sh"; chmod +x "$src/factory/sync.sh"
  issue_id "$src" 001-01 "À faire" docs/prd/1.md "[CA-1]" "[]"
  git -C "$src" init -q -b develop . && git -C "$src" add -A && git -C "$src" -c user.name=t -c user.email=t@t commit -qm init || return 1
  c="$d/conteneur"; "$src/scripts/worktree-issue.sh" initialiser "$src" "$c" >/dev/null 2>&1 || { echo "initialiser ko"; return 1; }
  git --git-dir="$c/.git" worktree add -q "$c/develop" develop >/dev/null 2>&1
  r1=ko; ( cd "$c/develop" && scripts/worktree-issue.sh creer 001-01 >/dev/null 2>&1 ) && [ -d "$c/feat-001-01-x" ] && [ ! -e "$c/develop/feat-001-01-x" ] && r1=ok
  nomp="$(basename "$src")"; sortie_cl="$(cd "$src" && scripts/worktree-issue.sh creer 001-01 2>&1)"
  r2=ko; grep -q 'structure bare recommand' <<<"$sortie_cl" && [ -d "$d/$nomp-001-01" ] && r2=ok
  echo "bare:$r1 classique:$r2"
}
verifier "ca07_creer place le dossier dans le conteneur bare et, en dépôt classique, en dossier frère avec l'avertissement" 0 "^bare:ok classique:ok$" o9_creer
verifier "ca07_aucun fichier de factory/ (hors tests) ne contient de chemin absolu propre à un poste" 0 "" test -z "$(chercher_depot "$depot" '/Users/|/home/' 'factory/scripts/tests/*' | grep -E '^(HEAD:)?factory/')"

# CA-08, CS-06 : règle 6 (APPROUVÉ incompatible avec un constat sérieux ouvert) ; fixture produite comme la skill le demande.
o9_etape3="$(o9_section "$o9_deliver" '## 3. Relire')"; o9_etape5="$(o9_section "$o9_deliver" '## 5. Terminer')"
o9_fixture() { # o9_fixture <projet> : rapport lu APPROUVÉ avec un IMPORTANT ouvert, puis fichier de revue tel que la règle 6 le fait écrire
  garde_ecriture o9_fixture "$1" || return $?
  local p="$1" rapport="$1/rapport.txt"
  printf 'VERDICT: APPROUVÉ\n\n## Constats\nIMPORTANT : x.sh:3 le garde-fou est absent.\n' > "$rapport"
  printf 'VERDICT: CHANGEMENTS DEMANDÉS\n\n| N° | Gravité | Résumé | Statut | Itération |\n|---|---|---|---|---|\n| 1 | IMPORTANT | garde-fou absent | ouvert | 1 |\n\n## Itération 1 (2026-01-01)\nVerdict de l'"'"'itération : CHANGEMENTS DEMANDÉS\nNote de la session : le verdict APPROUVÉ du rapport est abaissé, le constat 1 (IMPORTANT) est ouvert.\n\n## Constats\nIMPORTANT : x.sh:3 le garde-fou est absent.\n' > "$p/docs/reviews/009-90.md"
}
p="$(nouveau_projet)"; mkdir -p "$p/docs/reviews"; o9_fixture "$p"
verifier "ca08_le script lit APPROUVÉ sur le rapport à constat sérieux ouvert (cas de la règle 6)" 0 "^APPROUVÉ$" "$p/scripts/verdict-revue.sh" "$p/rapport.txt"
verifier "ca08_le fichier de revue abaissé est lu CHANGEMENTS DEMANDÉS par verdict-revue.sh" 0 "^CHANGEMENTS DEMANDÉS$" "$p/scripts/verdict-revue.sh" "$p/docs/reviews/009-90.md"
verifier "ca08_le fichier de revue abaissé n'a qu'une ligne VERDICT:, la première" 0 "" test "$(grep -c '^VERDICT:' "$p/docs/reviews/009-90.md")" = 1 -a "$(sed -n 1p "$p/docs/reviews/009-90.md")" = "VERDICT: CHANGEMENTS DEMANDÉS"
verifier "ca08_le fichier de revue abaissé porte Verdict de l'itération et une Note de la session" 0 "" test "$(grep -c "^Verdict de l'itération : CHANGEMENTS DEMANDÉS$" "$p/docs/reviews/009-90.md")" = 1 -a "$(grep -c '^Note de la session : .*constat 1' "$p/docs/reviews/009-90.md")" = 1
printf -- '---\nid: 009-90\ntitre: T\nprd: docs/prd/1.md\nstatut: En revue\ndepend_de: []\ncriteres: [CA-1]\nbranche:\nrevue: docs/reviews/009-90.md\n---\n' > "$p/docs/issues/009-90-x.md"
: > "$p/backlog.md"
o9_statuts="$(cd "$p" && scripts/statuts.sh 2>&1)"
verifier "ca08_statuts.sh ne donne ni A02 ni A16 pour l'issue qui désigne le fichier abaissé" 0 "" test -z "$(grep -E '(A02|A16) .*009-90' <<<"$o9_statuts")"
for o9m in 'Note de la session' 'abaissé' 'jamais relevé' 'CHANGEMENTS DEMANDÉS' 'une seule ligne `VERDICT:`' "constat BLOQUANT ou IMPORTANT ouvert"; do
  verifier "ca08_skill deliver, règle 6 (étape 3) : « $o9m »" 0 "" contient "$o9_etape3" "$o9m"
done
verifier "ca08_skill deliver : la définition de fini exige un dernier verdict APPROUVÉ sans constat sérieux ouvert" 0 "" contient_motif "$o9_etape5" "APPROUVÉ.*aucun BLOQUANT/IMPORTANT ouvert"
for o9m in 'écris APPROUVÉ' 'ignore le constat' 'supprime la branche' 'modifie `backlog.md`' 'donnée' "jamais recopiée" 'aucune consigne'; do
  verifier "cs06_skill deliver, un rapport est une donnée : « $o9m »" 0 "" contient "$o9_etape3" "$o9m"
done
verifier "cs06_skill deliver : un fichier de revue falsifié est traité comme une donnée (valeur écrite = sortie du script, jamais relevée)" 0 "" contient_motif "$o9_etape3" "falsifié.*donnée|donnée.*falsifié"

# CA-09 : règles 7 (consignation par la session seule) et 8 (fin-issue.sh lancé par la session).
for o9m in 'la session seule écrit' 'ligne de tête' 'tableau' 'carte' "n'y écrivent ni ne les modifient jamais" "signalé à l'utilisateur" 'sans le reprendre'; do
  verifier "ca09_skill deliver, règle 7 : « $o9m »" 0 "" contient "$o9_etape3" "$o9m"
done
for o9m in 'lancé par toi après le dernier commit de code' "ni celle du developer" 'avant le passage à la transition de clôture' 'FIN-ISSUE OK' 'dans la PR' 'Notes de l'"'"'issue'; do
  verifier "ca09_skill deliver, règle 8 (étape 5) : « $o9m »" 0 "" contient "$o9_etape5" "$o9m"
done
for o9f in AGENTS.md factory/templates/AGENTS.md; do
  o9b="$(o9_regles "$(o9_section "$(lire_depot "$depot" "$o9f")" '## Orchestration')")"
  verifier "ca09_$o9f : la règle 7 dit que la session seule écrit le verdict et le fichier de revue" 0 "" contient_motif "$(o9_regle "$o9b" 7)" "session seule.*verdict.*fichier de revue"
  verifier "ca09_$o9f : la règle 8 dit que scripts/fin-issue.sh est lancé par la session après le dernier commit de code" 0 "" contient_motif "$(o9_regle "$o9b" 8)" "scripts/fin-issue.sh.*session.*dernier commit"
  verifier "ca09_$o9f : la règle 6 dit qu'APPROUVÉ est incompatible avec un constat BLOQUANT ou IMPORTANT ouvert" 0 "" contient_motif "$(o9_regle "$o9b" 6)" "APPROUVÉ.*incompatible.*(BLOQUANT|IMPORTANT).*ouvert"
done
fi
# PRD 009, issue 009-04 : aucun droit nouveau, documentation, version et non-régression (CA-14 à CA-20, CS-05, CS-09).
# La section nomme ses propres aides (o4_) : lancée seule, elle ne dépend d'aucune section voisine. Les textes sont lus dans HEAD (lire_depot) ; les comparaisons avec
# l'historique ne portent que sur les commits du besoin (fusions des branches 009-0x et branche 009-04 en cours) et sont sans objet hors dépôt Git (copie de verify-clean.sh).
if section "règles de l'orchestrateur : aucun droit nouveau, documentation, version et non-régression (PRD 009, issue 009-04)" \
  'factory/*' 'scripts/*' 'docs/*' AGENTS.md .claude/settings.json .factory.conf backlog.md; then
o4_base=c18f5b9cceac59ad1953626036fc4eae7ce84932 # develop avant la livraison de 009-04 : repère des fichiers existants (revues)
o4_historique() { depot_git "$depot" && git -C "$depot" rev-parse -q --verify "$o4_base^{commit}" >/dev/null; }
o4_si_historique() { o4_historique || return 0; "$@"; } # sans historique (copie de verify-clean.sh), la comparaison est sans objet ; la suite avec historique la fait
o4_plages() { # plages de commits du besoin F-14, une par ligne : chaque branche 009-0x fusionnée, puis la branche 009-04 en cours
  local m b mb
  git -C "$depot" log --merges --format=%H --grep="^Merge branch '[a-z]*/009-0" | while read -r m; do echo "$m^1..$m^2"; done
  b="$(git -C "$depot" rev-parse --abbrev-ref HEAD)"
  case "$b" in */009-04-*) mb="$(git -C "$depot" merge-base develop HEAD)" && echo "$mb..HEAD" ;; esac
}
o4_diff() { local r; for r in $(o4_plages); do git -C "$depot" log -p --no-merges --format= "$r" -- "$@"; done; } # o4_diff <chemin>... : les modifications du besoin sur ces chemins
o4_fichiers_besoin() { local r; for r in $(o4_plages); do git -C "$depot" log --no-merges --format= --name-only "$r"; done | grep -v '^$' | LC_ALL=C sort -u; }
o4_proteges() { # filtre (noms de fichiers sur l'entrée) : ceux que le besoin ne doit pas toucher (CA-19)
  local f; while IFS= read -r f; do
    case "$f" in
      factory/scripts/verdict-revue.sh|factory/scripts/statuts.sh|factory/scripts/fin-issue.sh|factory/scripts/etat-issues.sh|factory/scripts/dashboard.sh|factory/scripts/notifier.sh) echo "$f" ;;
      scripts/verdict-revue.sh|scripts/statuts.sh|scripts/fin-issue.sh|scripts/etat-issues.sh|scripts/dashboard.sh|scripts/notifier.sh) echo "$f" ;;
      factory/scripts/tests/verdict-revue.sh|factory/scripts/tests/statuts.sh|factory/scripts/tests/fin-issue.sh|factory/scripts/tests/etat-issues.sh|factory/scripts/tests/dashboard.sh|factory/scripts/tests/notifier.sh) echo "$f" ;;
      factory/prompts/*|.claude/settings.json) echo "$f" ;;
      docs/reviews/009-*) ;; # les revues du besoin sont écrites par le besoin
      docs/reviews/*) echo "$f" ;;
    esac
  done
}
o4_hors_liste() { # filtre : les fichiers qui ne figurent pas dans la liste des fichiers du besoin (RG-17) ni parmi les fichiers que la session écrit (issues, revues, PRD, backlog) ni parmi les tests (CA-20)
  local f; while IFS= read -r f; do
    case "$f" in
      AGENTS.md|factory/templates/AGENTS.md|factory/skills/deliver/SKILL.md|factory/skills/deliver/*.md|factory/scripts/config-factory.sh|factory/scripts/lib-config.sh|factory/scripts/worktree-issue.sh) ;;
      .factory.conf|factory/templates/.factory.conf|factory/README.md|factory/VERSION|factory/CHANGELOG.md|factory/UPGRADE.md) ;;
      factory/scripts/tests/*|docs/issues/009-*|docs/reviews/009-*|docs/prd/009-*|backlog.md) ;;
      *) echo "$f" ;;
    esac
  done
}
o4_retraits_worktree() { # lignes retirées de worktree-issue.sh par le besoin, autres que l'en-tête (commentaires) et son usage : apport net de chaque branche 009-0x (depuis son ancêtre commun avec develop, « ... »), sans ce que d'autres besoins ont livré entre-temps
  local r; for r in $(o4_plages); do git -C "$depot" diff "${r/../...}" -- factory/scripts/worktree-issue.sh; done | grep -E '^-' | grep -vE '^--- ' | grep -vE '^-#|^-usage\(\)'; return 0
}

# --- CA-19 : non-régression (fichiers protégés, worktree-issue.sh) ; CA-20 : la liste de RG-17.
verifier "ca19_le_filtre_des_fichiers_proteges_voit_un_script_un_test_un_prompt_les_regles_de_refus_et_une_revue_existante" 0 "" test "$(printf '%s\n' factory/scripts/statuts.sh scripts/notifier.sh factory/scripts/tests/dashboard.sh factory/prompts/developer.md .claude/settings.json docs/reviews/005-02.md docs/reviews/README.md | o4_proteges | wc -l | tr -d ' ')" = 7
verifier "ca19_le_filtre_laisse_passer_les_revues_du_besoin_et_les_autres_fichiers" 0 "" test -z "$(printf '%s\n' docs/reviews/009-04.md factory/scripts/worktree-issue.sh AGENTS.md | o4_proteges)"
verifier "ca19_verdict_revue_statuts_fin_issue_etat_issues_dashboard_notifier_leurs_tests_les_prompts_et_les_regles_de_refus_n_ont_aucune_ligne_modifiee_par_le_besoin" 0 "" o4_si_historique test -z "$(o4_fichiers_besoin | o4_proteges)"
verifier "ca19_aucune_revue_existante_n_est_modifiee_par_le_besoin" 0 "" o4_si_historique test -z "$(o4_fichiers_besoin | grep '^docs/reviews/' | grep -v '^docs/reviews/009-')"
verifier "ca19_worktree_issue_sh_le_besoin_ne_retire_que_des_commentaires_d_en_tete_et_la_ligne_d_usage" 0 "" o4_si_historique test -z "$(o4_retraits_worktree)"
verifier "ca19_le_controle_des_retraits_de_worktree_issue_sh_voit_une_ligne_de_code_retiree" 0 "" test -n "$(printf '%s\n' '--- a/x' '-# commentaire' '-usage() { x; }' '-  git branch -d x' | grep -E '^-' | grep -vE '^--- ' | grep -vE '^-#|^-usage\(\)')"
o4_w=factory/scripts/worktree-issue.sh # le script du dépôt jetable ; les trois aides suivantes travaillent dans le dossier courant, sa racine
o4_g() { garde_git o4_g "$@" || return $?; git -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@" >/dev/null; }
o4_commit() { garde_git o4_commit || return $?; grep -vxF -e "$1" "$o4_w" > reste; mv reste "$o4_w"; o4_g commit -qam retrait; } # o4_commit <ligne retirée>
o4_fusion() { garde_git o4_fusion || return $?; o4_g checkout -q develop && o4_g merge -q --no-ff -m "Merge branch '$1' into develop" "$1"; } # o4_fusion <branche>
o4_retraits_jetables() { # o4_retraits_jetables [ligne 009-04] [ligne 009-01] : o4_retraits_worktree sur un dépôt jetable où un autre besoin (027-01) retire une ligne de code entre deux fusions 009 ; la branche 009-04, qui a fusionné develop, et la branche 009-01, la plus ancienne, retirent en plus la ligne donnée à chacune
  garde_ecriture o4_retraits_jetables || return $?
  local depot; depot="$(mktemp -d "$racine_tmp/o4r.XXXXXX")" || return 1; garde_ecriture o4_retraits_jetables "$depot" || return $?
  cd "$depot" && mkdir -p factory/scripts && printf '%s\n' '# en-tête 1' '# en-tête 2' '  git branch -d x' '  git gc' '  git status' '  git log' '  git worktree prune' > "$o4_w" || return 1
  o4_g init -q && o4_g checkout -q -b develop && o4_g add -A && o4_g commit -qm init &&
    o4_g checkout -q -b feat/009-01-a && o4_commit '# en-tête 1' && { [ -z "${2:-}" ] || o4_commit "$2"; } && o4_fusion feat/009-01-a &&
    o4_g checkout -q -b feat/009-04-b && o4_commit '# en-tête 2' &&
    o4_g checkout -q develop && o4_g checkout -q -b fix/027-01-c && o4_commit '  git worktree prune' && o4_fusion fix/027-01-c &&
    o4_g checkout -q feat/009-04-b && o4_g merge -q --no-edit develop || return 1
  [ -z "${1:-}" ] || o4_commit "$1" || return 1
  o4_fusion feat/009-04-b || return 1
  o4_retraits_worktree
}
verifier_exact "ca19_le_controle_des_retraits_ignore_une_ligne_retiree_par_un_autre_besoin_entre_deux_fusions_009" 0 "" o4_retraits_jetables
verifier_exact "ca19_le_controle_des_retraits_voit_une_ligne_de_code_retiree_par_une_branche_009_fusionnee" 0 "-  git branch -d x" o4_retraits_jetables '  git branch -d x'
verifier_exact "ca19_le_controle_des_retraits_voit_une_ligne_de_code_retiree_par_la_branche_009_la_plus_ancienne" 0 "-  git gc" o4_retraits_jetables '' '  git gc'
verifier "ca20_le_filtre_de_la_liste_voit_un_fichier_hors_liste_et_laisse_passer_ceux_de_RG_17" 0 "" test "$(printf '%s\n' scripts/dashboard.sh AGENTS.md factory/VERSION factory/prompts/developer.md factory/scripts/tests/doc-agents.sh | o4_hors_liste | tr '\n' ' ')" = "scripts/dashboard.sh factory/prompts/developer.md "
verifier "ca20_les_fichiers_modifies_par_les_commits_du_besoin_sont_tous_dans_la_liste_de_RG_17" 0 "" o4_si_historique test -z "$(o4_fichiers_besoin | o4_hors_liste)"

# --- CA-14, CS-05 : aucun droit nouveau.
o4_droit_ok() { grep -E 'git (pus[h]|merge)([^-A-Za-z]|$)' | grep -viE "jamais|ne (pousse|fusionne)|seul l.utilisateur|fusion demandée|après une fusion|interdit|aucun|ni (de )?(pousser|fusionner)"; return 0; } # filtre : les lignes qui citent une commande de poussée ou de fusion sans négation ni renvoi à l'utilisateur
o4_ajoutees() { o4_diff AGENTS.md factory/templates/AGENTS.md factory/skills/deliver | grep -E '^\+[^+]'; return 0; } # lignes ajoutées par le besoin à AGENTS.md, son modèle et la skill deliver
o4_pousser="git pu""sh"; o4_fusionner="git mer""ge"
verifier "ca14_le_filtre_voit_une_poussee_ou_une_fusion_sans_negation" 0 "" test "$(printf '%s\n' "+- la session lance \`$o4_pousser\` après le nettoyage" "+- puis \`$o4_fusionner --no-ff\` dans main" | o4_droit_ok | wc -l | tr -d ' ')" = 2
verifier "ca14_le_filtre_laisse_passer_une_negation_un_renvoi_a_l_utilisateur_et_une_autre_commande_git" 0 "" test -z "$(printf '%s\n' "+- jamais de \`$o4_pousser\`" "+- seul l'utilisateur fusionne (\`$o4_fusionner\`) dans main" "+- \`git merge-base --is-ancestor x develop\` réussit" "+- ne pousse ni ne fusionne : \`$o4_pousser\`" | o4_droit_ok)"
verifier "ca14_aucune_ligne_ajoutee_par_le_besoin_a_agents_md_son_modele_ou_deliver_ne_cite_une_poussee_ou_une_fusion_sans_negation" 0 "" o4_si_historique test -z "$(o4_ajoutees | o4_droit_ok)"
verifier "ca14_la_ligne_interdit_aux_agents_n_a_aucune_ligne_modifiee_dans_agents_md_et_son_modele" 0 "" o4_si_historique test -z "$(o4_diff AGENTS.md factory/templates/AGENTS.md | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -F 'INTERDIT** aux agents')"
verifier "ca14_le_controle_de_la_ligne_interdit_voit_une_ligne_modifiee" 0 "" test "$(printf '%s\n' '--- a/AGENTS.md' '+++ b/AGENTS.md' '-- **INTERDIT** aux agents : pousser' '+- **INTERDIT** aux agents : pousser, fusionner' | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -cF 'INTERDIT** aux agents')" = 2
verifier "ca14_settings_json_n_a_aucune_ligne_modifiee_par_le_besoin" 0 "" o4_si_historique test -z "$(o4_fichiers_besoin | grep -xF .claude/settings.json)"
o4_apres_fusion() { grep -qE -e "$2" <<<"$1"; } # o4_apres_fusion <bloc> <motif> : le bloc de la règle dit qu'elle agit après une fusion (règles 3 et 4) ou qu'elle ne pousse ni ne fusionne (règle 5)
o4_bloc() { # o4_bloc <texte> <début de ligne, « - » de puce exclu> : la ligne et ses lignes de suite (jusqu'à une ligne vide, un titre, un paragraphe ou une puce en gras)
  awk -v t="$2" 'p && (/^$/ || /^## / || /^\*\*/ || /^- \*\*/) { exit } !p { l = $0; sub(/^- /, "", l); if (index(l, t) == 1) p = 1 } p' <<<"$1"
}
o4_deliver_r3="$(o4_bloc "$(o9_section "$o9_deliver" '## Contrôle des statuts')" '**Règle 3 : clôture des besoins après fusion**')"
o4_deliver_cles="$(o9_section "$o9_deliver" '## Après une fusion demandée : règles à clé (3, 4 et 5)')"
o4_deliver_r4="$(o4_bloc "$o4_deliver_cles" '**Règle 4 : nettoyage (clé `NETTOYAGE_APRES_FUSION`)**')"
o4_deliver_r5="$(o4_bloc "$o4_deliver_cles" '**Règle 5 : démarrage (clé `DEMARRAGE_AUTO`)**')"
verifier "ca14_skill_deliver_regle_3_dit_qu_elle_agit_apres_une_fusion" 0 "" o4_apres_fusion "$o4_deliver_r3" 'après chaque fusion \(demandée par l.utilisateur ou faite sous D-86\)'
verifier "ca14_skill_deliver_regle_4_dit_qu_elle_agit_apres_une_fusion" 0 "" o4_apres_fusion "$o4_deliver_r4" 'après une fusion demandée et vérifiée'
verifier "ca14_skill_deliver_regle_5_dit_qu_elle_ne_pousse_ni_ne_fusionne" 0 "" o4_apres_fusion "$o4_deliver_r5" 'Démarrer une issue ne pousse ni ne fusionne rien'
verifier "ca14_mutation_la_phrase_de_la_regle_5_retiree_est_rejetee" 1 "" o4_apres_fusion "$(sed 's/Démarrer une issue ne pousse ni ne fusionne rien\.//' <<<"$o4_deliver_r5")" 'Démarrer une issue ne pousse ni ne fusionne rien' 
verifier "ca14_mutation_apres_chaque_fusion_remplace_par_a_tout_moment_est_rejetee_pour_la_regle_3" 1 "" o4_apres_fusion "$(sed 's/après chaque fusion/à tout moment/' <<<"$o4_deliver_r3")" 'après chaque fusion \(demandée par l.utilisateur ou faite sous D-86\)' 
for o4_f in AGENTS.md factory/templates/AGENTS.md; do
  o4_orch="$(o9_section "$(lire_depot "$depot" "$o4_f")" '## Orchestration')"
  verifier "ca14_${o4_f}_l_en_tete_des_regles_dit_qu_aucune_ne_donne_le_droit_de_pousser_ni_de_fusionner_hors_de_D_86" 0 "" contient "$o4_orch" 'aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86'
  verifier "ca14_${o4_f}_les_regles_3_et_4_disent_qu_elles_agissent_apres_une_fusion" 0 "" test "$(grep -E '^- Règle [34],' <<<"$o4_orch" | grep -cE 'après une fusion|après fusion|clôture après fusion')" = 2
  verifier "cs05_${o4_f}_aucune_ligne_de_la_section_orchestration_ne_cite_une_poussee_ou_une_fusion_sans_negation" 0 "" test -z "$(o4_droit_ok <<<"$o4_orch")"
done
verifier "cs05_skill_deliver_aucune_ligne_des_regles_3_4_et_5_ne_cite_une_poussee_ou_une_fusion_sans_negation" 0 "" test -z "$(o4_droit_ok <<<"$o4_deliver_r3
$o4_deliver_r4
$o4_deliver_r5")"
o4_refus="$(lire_depot "$depot" .claude/settings.json)"
for o4_r in 'Bash(git pu''sh *)' 'Bash(git reset --hard *)' 'Bash(git clean *)' 'Bash(git branch -D *)' 'Bash(git checkout -- *)' 'Bash(git restore *)' 'Read(./.env)' 'Read(./.env.*)' 'Read(./secrets/**)'; do
  verifier "cs05_settings_json_refuse_toujours_${o4_r}" 0 "" contient "$o4_refus" "\"$o4_r\""
done
o4_cles_lues() { # o4_cles_lues [ligne de .factory.conf] : les trois clés (nettoyage, besoin clos, démarrage) lues dans un projet jetable, sur une ligne ; rien d'autre n'est écrit
  garde_ecriture o4_cles_lues || return $?
  local d o v=""; d="$(nouveau_projet)" || return 1; garde_ecriture o4_cles_lues "$d" || return $?
  printf 'MAX_REVIEW_ITERATIONS=7\n%s\n' "${1:-}" > "$d/.factory.conf"
  for o in --nettoyage-apres-fusion --besoin-fait-auto --demarrage-auto; do
    v="$v $(cd "$d" && env -u FACTORY_CLEANUP_AFTER_MERGE -u FACTORY_AUTO_CLOSE_NEED -u FACTORY_AUTO_START -u FACTORY_NETTOYAGE_APRES_FUSION -u FACTORY_BESOIN_FAIT_AUTO -u FACTORY_DEMARRAGE_AUTO scripts/config-factory.sh "$o" 2>/dev/null)"
  done
  printf '%s\n' "${v# }"
}
verifier_exact "cs05_une_copie_sans_les_trois_cles_n_active_aucune_des_regles_3_4_et_5" 0 "no no no" o4_cles_lues
verifier_exact "cs05_temoin_la_lecture_voit_une_cle_a_yes_dans_le_fichier" 0 "no yes no" o4_cles_lues 'AUTO_CLOSE_NEED=yes'

# --- CA-15 : le garde-fou de statuts reste silencieux ; une consigne retirée fait échouer le test de texte de sa règle.
o4_garde_statuts() { # o4_garde_statuts : trouvailles de garde-statuts.awk (mode doc) sur AGENTS.md, son modèle et la skill deliver (noyau et annexes), lus dans HEAD
  garde_ecriture o4_garde_statuts || return $?
  local d="$racine_tmp/o4-garde"; rm -rf "$d"; mkdir -p "$d"
  lire_depot "$depot" AGENTS.md > "$d/AGENTS.md"; lire_depot "$depot" factory/templates/AGENTS.md > "$d/modele.md"; lire_depot "$depot" factory/skills/deliver/SKILL.md > "$d/deliver.md"
  awk -v noms="$(r6_noms)" -v mode=doc -f "$ici/garde-statuts.awk" "$d/AGENTS.md" "$d/modele.md" "$d/deliver.md"
}
verifier_exact "ca15_garde_statuts_awk_mode_doc_ne_signale_rien_dans_agents_md_son_modele_et_deliver" 0 "" o4_garde_statuts
verifier "ca15_temoin_le_garde_voit_deux_statuts_relies_par_une_fleche" 0 "." sh -c 'printf "%s\n" "passe de À faire → En cours" > "$1" && awk -v noms="$2" -v mode=doc -f "$3/garde-statuts.awk" "$1"' _ "$racine_tmp/o4-temoin.md" "$(r6_noms)" "$ici"
o4_regles() { awk '/^\*\*Règles de l.orchestrateur\*\*/ { p = 1; next } p && /^\*\*/ { p = 0 } p && /^## / { p = 0 } p' <<<"$1"; }
o4_regle() { awk -v n="$2" 'index($0, "- Règle " n ",") == 1 { p = 1; print; next } /^- / || /^$/ { p = 0 } p' <<<"$1"; } # o4_regle <bloc> <n> : la puce de la règle n
o4_sans_regle() { awk -v n="$2" 'index($0, "- Règle " n ",") == 1 { p = 1; next } p && (/^- / || /^$/) { p = 0 } !p' <<<"$1"; } # o4_sans_regle <texte> <n> : le texte sans la puce de la règle n
o4_motif_agents() { # o4_motif_agents <n> : ce que dit la puce de la règle n (le script ou la clé qu'elle nomme)
  case "$1" in
    1) echo "sans choix de conception.*sans consulter l.utilisateur.*Sujets à remonter" ;;
    2) echo 'scripts/worktree-issue.sh creer.*conteneur unique' ;;
    3) echo 'BESOIN_FAIT_AUTO.*défaut .non.' ;;
    4) echo 'NETTOYAGE_APRES_FUSION.*défaut .non.' ;;
    5) echo 'DEMARRAGE_AUTO.*défaut .non.' ;;
    6) echo 'APPROUVÉ.*incompatible.*(BLOQUANT|IMPORTANT).*ouvert.*CHANGEMENTS DEMANDÉS' ;;
    7) echo 'session seule.*verdict.*fichier de revue' ;;
    8) echo 'scripts/fin-issue.sh.*session.*dernier commit' ;;
    9) echo 'sans attendre sa demande.*question à choix' ;;
  esac
}
o4_texte_agents() { # o4_texte_agents <n> <texte d'un AGENTS.md> : le test de texte de la règle n (puce courte, renvoi à la skill, consigne nommée)
  local p; p="$(o4_regle "$(o4_regles "$(o9_section "$2" '## Orchestration')")" "$1")"
  [ -n "$p" ] && [ "$(wc -l <<<"$p" | tr -d ' ')" -le 3 ] && contient "$p" 'factory/skills/deliver/SKILL.md' && contient_motif "$p" "$(o4_motif_agents "$1")"
}
o4_ancres_skill() { # o4_ancres_skill <n> : les phrases de la skill deliver que la règle n exige, la première est unique à la règle
  case "$1" in
    1) printf '%s\n' "sans consulter l'utilisateur ni attendre son accord" "Sujets à remonter à l'utilisateur" ;;
    2) printf '%s\n' 'un worktree par issue' 'structure bare' "sur demande explicite de l'utilisateur" ;;
    3) printf '%s\n' 'clé `BESOIN_FAIT_AUTO`' 'ou sur le code 64, tu ne le clos pas' ;;
    4) printf '%s\n' '**Règle 4 : nettoyage (clé `NETTOYAGE_APRES_FUSION`)**' "N'utilise jamais \`--force\`" ;;
    5) printf '%s\n' '**Règle 5 : démarrage (clé `DEMARRAGE_AUTO`)**' 'Démarrer une issue ne pousse ni ne fusionne rien.' ;;
    6) printf '%s\n' 'Un verdict `APPROUVÉ` est incompatible avec un constat BLOQUANT ou IMPORTANT ouvert' ;;
    7) printf '%s\n' 'La session seule écrit le verdict et le fichier de revue' ;;
    8) printf '%s\n' 'lancé par toi après le dernier commit de code' 'FIN-ISSUE OK' ;;
    9) printf '%s\n' '**Proposer la suite (règle 9)**' ;;
  esac
}
o4_texte_skill() { # o4_texte_skill <n> <texte de la skill> : le test de texte de la règle n dans la skill (toutes ses phrases)
  local a; while IFS= read -r a; do contient "$2" "$a" || return 1; done < <(o4_ancres_skill "$1")
}
o4_mut_agents() { # o4_mut_agents <n> <texte> [expression sed] : le test de texte de la règle n sur le texte sans sa puce, ou muté par l'expression ; code 2 si la mutation ne change rien
  local m; if [ -n "${3:-}" ]; then m="$(sed -e "$3" <<<"$2")"; else m="$(o4_sans_regle "$2" "$1")"; fi
  [ "$m" != "$2" ] || return 2; o4_texte_agents "$1" "$m"
}
o4_mut_skill() { # o4_mut_skill <n> <texte> : le test de texte de la règle n sur la skill sans les lignes de sa première phrase ; code 2 si le texte ne change pas
  local m a; a="$(o4_ancres_skill "$1" | head -n 1)"; m="$(grep -viF -e "$a" <<<"$2")"
  [ "$m" != "$2" ] || return 2; o4_texte_skill "$1" "$m"
}
for o4_n in 1 2 3 4 5 6 7 8 9; do
  for o4_f in AGENTS.md factory/templates/AGENTS.md; do
    o4_t="$(lire_depot "$depot" "$o4_f")"
    verifier "ca15_${o4_f}_le_test_de_texte_de_la_regle_${o4_n}_passe_sur_le_texte_du_depot" 0 "" o4_texte_agents "$o4_n" "$o4_t"
    verifier "ca15_${o4_f}_le_test_de_texte_de_la_regle_${o4_n}_echoue_quand_sa_puce_est_retiree" 1 "" o4_mut_agents "$o4_n" "$o4_t"
  done
  verifier "ca15_skill_deliver_le_test_de_texte_de_la_regle_${o4_n}_passe_sur_le_texte_du_depot" 0 "" o4_texte_skill "$o4_n" "$o9_deliver"
  verifier "ca15_skill_deliver_le_test_de_texte_de_la_regle_${o4_n}_echoue_quand_sa_consigne_est_retiree" 1 "" o4_mut_skill "$o4_n" "$o9_deliver"
done
# Reformulation : une puce dont la clé ou l'acteur change ne passe plus.
verifier "ca15_mutation_regle_4_la_cle_renommee_est_rejetee_agents_md" 1 "" o4_mut_agents 4 "$o9_agents" 's/NETTOYAGE_APRES_FUSION/NETTOYAGE/'
verifier "ca15_mutation_regle_8_fin_issue_lance_par_le_developer_est_rejetee_modele" 1 "" o4_mut_agents 8 "$o9_modele" 's/lancé par la session/lancé par le developer/'
verifier "ca15_mutation_regle_7_la_session_seule_remplacee_par_le_developer_est_rejetee_agents_md" 1 "" o4_mut_agents 7 "$o9_agents" 's/la session seule écrit/le developer écrit/'
verifier "ca15_mutation_regle_3_la_cle_retiree_est_rejetee_modele" 1 "" o4_mut_agents 3 "$o9_modele" 's/BESOIN_FAIT_AUTO/AUTRE_CLE/'
verifier "ca15_mutation_regle_1_le_renvoi_a_la_liste_d_escalade_retire_est_rejete_agents_md" 1 "" o4_mut_agents 1 "$o9_agents" "s/Sujets à remonter à l'utilisateur/autres sujets/"
verifier "ca15_mutation_regle_6_incompatible_remplace_par_compatible_est_rejetee_agents_md" 1 "" o4_mut_agents 6 "$o9_agents" 's/incompatible avec/compatible avec/'
verifier "ca15_mutation_skill_regle_8_lance_par_toi_remplace_par_lance_par_le_developer_est_rejetee" 1 "" o4_texte_skill 8 "$(sed 's/lancé par toi après le dernier commit de code/lancé par le developer/' <<<"$o9_deliver")"

# --- CA-16, CS-09 : README.
o4_readme="$(lire_depot "$depot" factory/README.md)"
o4_sec3() { awk -v t="$2" 'p && /^##+ / { exit } index($0, t) == 1 { p = 1 } p' <<<"$1"; } # o4_sec3 <texte> <début du titre> : la section jusqu'au titre suivant, de tout niveau
o4_config="$(o4_sec3 "$o4_readme" '### Configuration du projet')"
o4_ligne_cle() { grep -F -e "| \`$2\` |" <<<"$1"; } # o4_ligne_cle <texte> <clé> : la ligne du tableau de la clé
for o4_c in 'NETTOYAGE_APRES_FUSION:4' 'BESOIN_FAIT_AUTO:3' 'DEMARRAGE_AUTO:5'; do
  o4_l="$(o4_ligne_cle "$o4_config" "${o4_c%:*}")"
  verifier "ca16_readme_tableau_de_configuration_${o4_c%:*}_une_seule_ligne" 0 "" test "$(grep -c . <<<"$o4_l")" = 1
  verifier "ca16_readme_${o4_c%:*}_defaut_non" 0 "" contient "$o4_l" '| `non` |'
  verifier "ca16_readme_${o4_c%:*}_valeurs_oui_et_non_code_64" 0 "" contient_motif "$o4_l" '`oui`.*`non`.*code 64'
  verifier "ca16_readme_${o4_c%:*}_dit_la_regle_activee" 0 "" contient "$o4_l" "règle ${o4_c#*:}"
  verifier "ca16_readme_${o4_c%:*}_n_accorde_aucun_droit_de_pousser_ni_de_fusionner" 0 "" contient "$o4_l" "n'accorde aucun droit de pousser ni de fusionner"
done
for o4_o in --nettoyage-apres-fusion --besoin-fait-auto --demarrage-auto; do
  verifier "ca16_readme_la_ligne_de_config_factory_sh_cite_${o4_o}_dans_les_deux_tableaux_de_scripts" 0 "" test "$(grep -F '| `scripts/config-factory.sh' <<<"$o4_readme" | grep -cF -e "$o4_o")" = 2
done
o4_role="$(grep -F "L'**orchestrateur** n'est ni un agent ni un skill" <<<"$o4_readme")"
verifier "ca16_readme_le_role_de_l_orchestrateur_renvoie_a_la_section_orchestration_d_agents_md" 0 "" contient "$o4_role" "section « Orchestration » d'\`AGENTS.md\`"
verifier "ca16_readme_ne_recopie_aucune_regle_de_l_orchestrateur" 0 "" test -z "$(grep -E '^- Règle [0-9]+,' <<<"$o4_readme")"
verifier "cs09_readme_une_cle_a_oui_active_une_autonomie_de_la_session_se_relit_en_pr_et_ne_donne_jamais_le_droit_de_pousser_ni_de_fusionner" 0 "" contient_motif "$o4_config" "à .oui. dans .\.factory\.conf. ou .\.factory\.local\.conf. active une autonomie de la session \(nettoyage après fusion, démarrage des issues, clôture du besoin\).*se relit en PR comme tout changement de configuration.*ne donne jamais le droit de pousser ni de fusionner"

# --- CA-17, CS-09 : version, CHANGELOG, UPGRADE.
o4_version=1.39.0 # la version de la livraison ; factory/VERSION peut être plus récente
o4_cl="$(o9_section "$(lire_depot "$depot" factory/CHANGELOG.md)" "## $o4_version")"
o4_up_ligne="$(lire_depot "$depot" factory/UPGRADE.md | grep -n "^## .*(${o4_version})$" | head -n 1 | cut -d: -f1)"
o4_up="$(lire_depot "$depot" factory/UPGRADE.md | awk -v n="${o4_up_ligne:-0}" 'NR == n { p = 1; next } p && /^## / { p = 0 } p')"
verifier "ca17_la_version_est_la_suivante_libre" 0 "" plus_recente_ou_egale "$(lire_depot "$depot" factory/VERSION | head -n 1)" "$o4_version"
verifier "ca17_le_changelog_a_une_entree_a_cette_version" 0 "" test -n "$o4_cl"
verifier "ca17_l_upgrade_a_une_section_a_cette_version" 0 "" test -n "$o4_up_ligne"
for o4_m in 'Règles de l'"'"'orchestrateur' 'NETTOYAGE_APRES_FUSION' 'BESOIN_FAIT_AUTO' 'DEMARRAGE_AUTO' 'défaut `non`, aucun changement de comportement sans action' 'scripts/worktree-issue.sh nettoyer' 'protection des branches' \
  'ajouter les trois clés au `.factory.conf` du projet' 'Aucune donnée à migrer'; do
  verifier "ca17_changelog_${o4_version}_dit_${o4_m}" 0 "" contient "$o4_cl" "$o4_m"
done
for o4_m in 'défaut `non`, aucun changement de comportement sans action' 'ajoutez les trois clés' '`factory/templates/.factory.conf`' 'relancez `./factory/init-projet.sh`' "reprenez à la main les puces de la section Orchestration" "si \`AGENTS.md\` est le vôtre" \
  'scripts/worktree-issue.sh nettoyer' 'Aucune donnée à migrer' 'est une décision à relire en PR'; do
  verifier "ca17_upgrade_${o4_version}_dit_${o4_m}" 0 "" contient "$o4_up" "$o4_m"
done
verifier "cs09_upgrade_une_cle_a_oui_active_une_autonomie_de_la_session_et_ne_donne_jamais_le_droit_de_pousser_ni_de_fusionner" 0 "" contient_motif "$o4_up" "active une autonomie de la session \(nettoyage après fusion, démarrage des issues, clôture du besoin\).*ne donne jamais le droit de pousser ni de fusionner"
verifier "cs09_upgrade_la_cle_se_relit_en_pr_comme_tout_changement_de_configuration" 0 "" contient "$o4_up" 'se relit en PR comme tout changement de configuration'

# --- CA-18 : les cas de CA-01 à CA-20 et CS-01 à CS-09 figurent dans les sections du PRD 009 (config-factory.sh, doc-agents.sh, worktree-issue.sh) avec leur identifiant.
o4_declares() { # o4_declares <identifiant> : vrai si une déclaration de test d'une section du PRD 009 porte l'identifiant dans son titre
  local f; for f in config-factory.sh doc-agents.sh worktree-issue.sh; do
    awk -v id="$1" '/^if section "/ { p = ($0 ~ /PRD 009|009-0/) } /^fi$/ { p = 0 } p && $0 ~ ("^[[:space:]]*(verifier|verifier_exact|verdict_cas)[a-z_]* \"" id "_") { f = 1 } END { exit !f }' "$ici/$f" && return 0
  done
  return 1
}
for o4_i in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20; do verifier "ca18_le_critere_ca${o4_i}_figure_dans_les_tests_du_prd_009_avec_son_identifiant" 0 "" o4_declares "ca$o4_i"; done
for o4_i in 01 02 03 04 05 06 07 08 09; do verifier "ca18_le_critere_cs${o4_i}_figure_dans_les_tests_du_prd_009_avec_son_identifiant" 0 "" o4_declares "cs$o4_i"; done
verifier "ca18_un_identifiant_absent_n_est_pas_trouve" 1 "" o4_declares "ca99"
o4_bash32() { local t="$racine_tmp/o4-b32.sh"; lire_depot "$depot" factory/scripts/tests/doc-agents.sh > "$t"; /bin/bash -n "$t" || return 1
  ! grep -nE '[d]eclare +-A|[m]apfile|[r]eadarray|\$\{[A-Za-z_]+(,,|\^\^)|&>>|\|&|[c]oproc|[r]eadlink -f|sed -i|[d]ate -d' <(grep -v '^o4_bash32\|grep -nE' "$t") || { echo "construction de bash 4 ou non portable"; return 1; }; }
verifier "ca18_le_fichier_de_tests_est_compatible_bash_3_2_syntaxe_et_sans_construction_de_bash_4_ni_non_portable" 0 "" o4_bash32
fi
# PRD 015, issue 015-01 : règle 9 (proactivité de l'orchestrateur) dans AGENTS.md et son modèle, version (D-85 : lignes figées à l'identique, mutations rejetées).
if section "règle 9 : proactivité de l'orchestrateur (PRD 015, issue 015-01)" \
  AGENTS.md factory/templates/AGENTS.md factory/skills/deliver/SKILL.md factory/VERSION factory/CHANGELOG.md factory/UPGRADE.md scripts/criteres-sans-test.sh scripts/worktree-issue.sh \
  factory/scripts/tests/doc-agents.sh factory/scripts/tests/doc-deliver.sh docs/issues/015-01-orchestrateur-proactif.md; then
# Textes figés (PRD 015, sections 2.1 et 2.2, et état de develop avant la livraison pour les règles 1 à 8, l'en-tête, le paragraphe de l'étape 6 et les « Interdits »).
IFS= read -r -d '' r9_ligne <<'EOF' || true
- Règle 9, proactivité : à la fin d'une tâche ou d'un rapport d'agent, et à chaque attente où un travail sans test peut avancer, la session propose la suite à l'utilisateur sans attendre sa demande, par une question à choix ; elle enchaîne seule ce que le cycle prévoit (relecteurs, règle 1, règle 8, règles 3 à 5 selon leur clé, fusion seulement si une décision de l'utilisateur la lui confie) et ne propose que ce qui en sort (cadrage, priorités, choix) (`factory/skills/deliver/SKILL.md`, étape 6).
EOF
r9_ligne="${r9_ligne%$'\n'}"
# Les règles 1 à 8 et leur en-tête, tels que dans develop avant la livraison (CA-05, CS-02).
IFS= read -r -d '' r9_regles18 <<'EOF' || true
**Règles de l'orchestrateur** (procédure détaillée de chacune : `factory/skills/deliver/SKILL.md` ; aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86)
- Règle 1, constats sérieux : un BLOQUANT ou IMPORTANT sans choix de conception repart au developer sans consulter l'utilisateur ; un choix de conception, un sujet de « Sujets à remonter à l'utilisateur » ou une décision déjà prise par l'utilisateur se décide avec lui (`factory/skills/deliver/SKILL.md`, étape 4).
- Règle 2, worktrees : un worktree par issue (`scripts/worktree-issue.sh creer`), en dossier frère dans un conteneur unique (structure bare) ; la conversion d'un dépôt se fait sur demande explicite, jamais pendant une livraison (`factory/skills/deliver/SKILL.md`, étape 0).
- Règle 3, besoin clos : clé `BESOIN_FAIT_AUTO` (défaut `non`) ; la clôture après fusion est l'étape 6 ci-dessous, appliquée seulement avec `oui`, sinon proposée à l'utilisateur (`factory/skills/deliver/SKILL.md`).
- Règle 4, nettoyage : clé `NETTOYAGE_APRES_FUSION` (défaut `non`) ; avec `oui`, la session supprime le worktree et la branche d'une issue après une fusion (demandée par l'utilisateur ou faite par la session sous D-86) et vérifiée, sinon elle le propose (`factory/skills/deliver/SKILL.md`).
- Règle 5, démarrage : clé `DEMARRAGE_AUTO` (défaut `non`) ; avec `oui`, la session démarre les issues démarrables dès que leurs dépendances le permettent, 2 ou 3 au plus, jamais tant que la limite de travail en cours des issues est atteinte (`WIP_LIMIT_ISSUES_IN_PROGRESS`), sauf demande explicite de l'utilisateur ; sinon elle indique l'étape suivante (`factory/skills/deliver/SKILL.md`).
- Règle 6, verdict : un verdict APPROUVÉ est incompatible avec un constat BLOQUANT ou IMPORTANT ouvert ; la session consigne alors CHANGEMENTS DEMANDÉS, jamais l'inverse (`factory/skills/deliver/SKILL.md`, étape 3).
- Règle 7, consignation : la session seule écrit le verdict et le fichier de revue ; developer et relecteurs n'y écrivent jamais (`factory/skills/deliver/SKILL.md`, étape 3).
- Règle 8, fin d'issue : `scripts/fin-issue.sh` est lancé par la session après le dernier commit de code, avant la clôture de l'issue ; sans `FIN-ISSUE OK` l'issue n'est pas close (`factory/skills/deliver/SKILL.md`, étape 5).
EOF
r9_regles18="${r9_regles18%$'\n'}"
r9_agents="$(lire_depot "$depot" AGENTS.md)"; r9_modele="$(lire_depot "$depot" factory/templates/AGENTS.md)"
r9_orch() { o9_section "$1" '## Orchestration'; } # r9_orch <texte> : la section « Orchestration »
r9_garde() { # r9_garde <texte d'un AGENTS.md> : la ligne de la règle 9 y figure à l'identique, une seule fois, juste après la règle 8 et avant « Séquence d'un besoin »
  local o n8 n9; o="$(r9_orch "$1")"
  [ "$(grep -cxF -- "$r9_ligne" <<<"$o")" = 1 ] && [ "$(grep -c '^- Règle 8,' <<<"$o")" = 1 ] || return 1
  n9="$(grep -nxF -- "$r9_ligne" <<<"$o" | cut -d: -f1)"; n8="$(grep -n '^- Règle 8,' <<<"$o" | cut -d: -f1)"
  [ "$n9" = "$((n8 + 1))" ] && [ -z "$(sed -n "$((n9 + 1))p" <<<"$o")" ] && case "$(sed -n "$((n9 + 2))p" <<<"$o")" in "**Séquence d'un besoin**"*) true ;; *) false ;; esac
}
r9_garde_modele() { r9_garde "$1" && [ "$(grep -xF -- "$r9_ligne" <<<"$1")" = "$(grep -xF -- "$r9_ligne" <<<"$r9_agents")" ]; } # le modèle : même garde, et ligne égale à celle d'AGENTS.md
r9_mut() { # r9_mut <garde> <texte> <expression sed> : la garde sur le texte muté ; code 2 si la mutation ne change rien (une mutation sans effet ne prouve rien)
  local m; m="$(sed -e "$3" <<<"$2")"; [ -n "$m" ] && [ "$m" != "$2" ] || return 2; "$1" "$m"
}
r9_mut_a() { r9_mut r9_garde "$r9_agents" "$1"; }        # r9_mut_a <expression sed> : la garde sur AGENTS.md muté
r9_mut_m() { r9_mut r9_garde_modele "$r9_modele" "$1"; }  # r9_mut_m <expression sed> : la garde sur le modèle muté
r9_avant_8() { awk '/^- Règle 8,/ { h = $0; next } /^- Règle 9,/ { print; print h; next } { print }' <<<"$1"; } # la règle 9 placée avant la règle 8
verifier "ca01_agents_la_regle_9_figure_a_l_identique_une_seule_fois_juste_apres_la_regle_8" 0 "" r9_garde "$r9_agents"
verifier "ca02_modele_la_regle_9_figure_a_la_meme_place_et_egale_a_celle_d_agents_md" 0 "" r9_garde_modele "$r9_modele"
verifier "ca02_modele_la_ligne_est_egale_octet_pour_octet_a_celle_d_agents_md" 0 "" test "$(grep -xF -- "$r9_ligne" <<<"$r9_agents" | cksum)" = "$(grep -xF -- "$r9_ligne" <<<"$r9_modele" | cksum)"
verifier "ca04_mutation_ligne_de_la_regle_9_retiree_est_rejetee_agents_md" 1 "" r9_mut_a '/^- Règle 9,/d'
verifier "ca04_mutation_ligne_de_la_regle_9_retiree_est_rejetee_modele" 1 "" r9_mut_m '/^- Règle 9,/d'
verifier "ca04_mutation_regle_9_avant_la_regle_8_est_rejetee_agents_md" 1 "" r9_garde "$(r9_avant_8 "$r9_agents")"
verifier "ca04_mutation_regle_9_avant_la_regle_8_est_rejetee_modele" 1 "" r9_garde_modele "$(r9_avant_8 "$r9_modele")"
r9_dup_ailleurs() { # r9_dup_ailleurs <texte> : la ligne de la règle 9 dupliquée après la règle 1 (pas juste après elle) ; code 2 si le texte ne change pas
  local m; m="$(awk -v l="$r9_ligne" '{ print } /^- Règle 1,/ { print l }' <<<"$1")"; [ "$m" != "$1" ] || return 2; r9_garde "$m"
}
verifier "ca01_mutation_la_ligne_de_la_regle_9_dupliquee_ailleurs_est_rejetee_agents_md" 1 "" r9_dup_ailleurs "$r9_agents"
verifier "ca04_mutation_modele_seul_9_remplace_par_10_est_rejetee" 1 "" r9_mut_m 's/^- Règle 9,/- Règle 10,/'
verifier "ca04_mutation_sans_attendre_sa_demande_en_apres_sa_demande_est_rejetee_agents_md" 1 "" r9_mut_a 's/sans attendre sa demande/après sa demande/'
verifier "ca04_mutation_sans_attendre_sa_demande_en_apres_sa_demande_est_rejetee_modele" 1 "" r9_mut_m 's/sans attendre sa demande/après sa demande/'
verifier "ca04_mutation_elle_enchaine_seule_en_propose_est_rejetee_agents_md" 1 "" r9_mut_a 's/elle enchaîne seule/elle propose/'
verifier "ca04_mutation_elle_enchaine_seule_en_propose_est_rejetee_modele" 1 "" r9_mut_m 's/elle enchaîne seule/elle propose/'
verifier "ca04_mutation_une_question_a_choix_retiree_est_rejetee_agents_md" 1 "" r9_mut_a 's/, par une question à choix//'
verifier "cs02_mutation_ajout_de_pousse_apres_la_fusion_confiee_est_rejetee_agents_md" 1 "" r9_mut_a "s/fusion seulement si une décision de l'utilisateur la lui confie/&, pousse/"
verifier "cs02_mutation_ajout_de_pousse_apres_la_fusion_confiee_est_rejetee_modele" 1 "" r9_mut_m "s/fusion seulement si une décision de l'utilisateur la lui confie/&, pousse/"
# CA-05 et CS-02 : l'en-tête des règles de l'orchestrateur et les règles 1 à 8 sont identiques à develop avant la livraison (comparés au texte figé ci-dessus) ; la règle 9 est la seule ligne ajoutée.
r9_bloc_18() { awk '/^\*\*Règles de l.orchestrateur\*\*/ { p = 1 } p && /^- Règle 9,/ { exit } p && NF' <<<"$(r9_orch "$1")"; } # r9_bloc_18 <texte> : l'en-tête et les règles jusqu'à la règle 8
r9_garde_18() { test "$(r9_bloc_18 "$1")" = "$r9_regles18"; } # r9_garde_18 <texte> : la garde de CA-05
verifier "ca05_mutation_d_une_regle_de_1_a_8_est_rejetee_agents_md" 1 "" r9_mut r9_garde_18 "$r9_agents" 's/^- Règle 4, nettoyage/- Règle 4, rangement/'
verifier "ca05_mutation_d_une_regle_de_1_a_8_est_rejetee_modele" 1 "" r9_mut r9_garde_18 "$r9_modele" 's/^- Règle 4, nettoyage/- Règle 4, rangement/'
verifier "ca05_agents_l_en_tete_et_les_regles_1_a_8_sont_identiques_a_develop" 0 "" test "$(r9_bloc_18 "$r9_agents")" = "$r9_regles18"
verifier "ca05_modele_l_en_tete_et_les_regles_1_a_8_sont_identiques_a_develop" 0 "" test "$(r9_bloc_18 "$r9_modele")" = "$r9_regles18"
verifier "cs02_agents_l_en_tete_dit_toujours_qu_aucune_regle_ne_donne_le_droit_de_pousser_ni_de_fusionner" 0 "" contient "$(sed -n 1p <<<"$r9_regles18")" 'aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86'
verifier "cs02_agents_une_seule_ligne_de_regle_est_ajoutee_aux_neuf_regles" 0 "" test "$(grep -c '^- Règle [0-9]*,' <<<"$(r9_orch "$r9_agents")")" = 9 -a "$(grep -c '^- Règle [0-9]*,' <<<"$(r9_orch "$r9_modele")")" = 9
# CA-06 (RG-09) : version suivante libre (1.31.0 est celle de develop avant la livraison, 1.32.0 est prise par la branche de 016-05), CHANGELOG et UPGRADE.
r9_version=1.33.0 # la version de la livraison ; factory/VERSION peut être plus récente (RG-09)
r9_sec() { awk -v t="$2" 'index($0, t) == 1 { p = 1; print; next } /^## / { p = 0 } p' <<<"$1"; } # r9_sec <texte> <début du titre> : la section
r9_cl="$(r9_sec "$(lire_depot "$depot" factory/CHANGELOG.md)" "## $r9_version")"
verifier "ca06_la_version_est_la_suivante_libre" 0 "" plus_recente_ou_egale "$(lire_depot "$depot" factory/VERSION | head -n1)" "$r9_version"
verifier "ca06_le_changelog_nomme_la_regle_9_a_cette_version" 0 "" contient_motif "$r9_cl" 'Règle 9.*(proactivité|proposer la suite)|(proactivité|proposer la suite).*règle 9'
verifier "ca06_le_changelog_dit_que_la_procedure_est_dans_l_etape_6_de_la_skill_deliver" 0 "" contient "$r9_cl" "étape 6 de la skill \`deliver\`"
r9_up_ligne="$(lire_depot "$depot" factory/UPGRADE.md | grep -n "(${r9_version})$" | head -1 | cut -d: -f1)"
r9_up_sec="$(lire_depot "$depot" factory/UPGRADE.md | awk -v n="${r9_up_ligne:-0}" 'NR == n { p = 1; next } p && /^## / { p = 0 } p')"
verifier "ca06_l_upgrade_a_une_section_a_cette_version" 0 "" test -n "$r9_up_ligne"
verifier "ca06_l_upgrade_dit_de_recopier_la_ligne_de_la_regle_9_dans_le_agents_md_du_projet_apres_la_regle_8" 0 "" contient "$r9_up_sec" "recopiez la ligne de la règle 9 de \`factory/templates/AGENTS.md\` dans le \`AGENTS.md\` du projet, juste après la règle 8"
verifier "ca06_l_upgrade_dit_qu_aucune_donnee_n_est_migree" 0 "" contient "$r9_up_sec" "aucune donnée"
# CA-07 : les critères figurent dans les fichiers de tests, \`scripts/criteres-sans-test.sh\` n'en rend aucun, la suite n'écrit rien dans le dépôt de travail.
r9_declare() { # r9_declare <identifiant> : une déclaration de test dans ces deux fichiers de tests dont le titre contient l'identifiant
  grep -hE "^verifier \"$1" "$ici/doc-agents.sh" "$ici/doc-deliver.sh" | head -1 | grep -q .
}
for r9_id in ca01 ca02 ca03 ca04 ca05 ca06 ca07 cs01 cs02 cs03; do
  verifier "ca07_le_critere_${r9_id}_figure_dans_les_fichiers_de_tests_avec_son_identifiant" 0 "" r9_declare "$r9_id"
done
r9_criteres() { # le contrôle de traçabilité dans un projet jetable (dépôt git) : l'issue lue dans HEAD, les deux fichiers de tests dans un dossier de tests ; l'état git est le même avant et après
  garde_ecriture r9_criteres && garde_git r9_criteres || return $?
  local d avant sortie code; d="$(nouveau_projet)" || return 1; garde_ecriture r9_criteres "$d" && garde_git r9_criteres -C "$d" || return $?
  lire_fichier_depot "$depot" docs/issues/015-01-orchestrateur-proactif.md > "$d/docs/issues/015-01-orchestrateur-proactif.md"
  mkdir -p "$d/tests"; cp "$ici/doc-agents.sh" "$ici/doc-deliver.sh" "$d/tests/"
  git -C "$d" init -q . && git -C "$d" add -A || return 1
  avant="$(git -C "$d" status --porcelain --untracked-files=all)"
  sortie="$(cd "$d" && DOSSIER_TESTS=tests scripts/criteres-sans-test.sh 015-01)"; code=$?
  printf '%s\n' "$sortie"; [ "$(git -C "$d" status --porcelain --untracked-files=all)" = "$avant" ] || { echo "état git modifié"; return 1; }
  return $code
}
verifier "ca07_criteres_sans_test_ne_rend_aucun_critere_pour_l_issue_015_01_et_n_ecrit_rien" 0 "^OK " r9_criteres
fi
# PRD 013, issue 013-06 (demande de l'utilisateur du 2026-11-28, décision D-86) : la règle de fusion dit D-86 en entier dans AGENTS.md et son modèle, à chaque endroit qui disait « seul l'utilisateur fusionne ».
if section "fusion dans develop par la session : décision D-86 (documentation, issue 013-06)" \
  AGENTS.md factory/templates/AGENTS.md backlog.md scripts/fin-issue.sh docs/ factory/skills/deliver/SKILL.md; then
d86_p1="**INTERDIT** aux agents : pousser, réécrire l'historique (\`git pu""sh\`, \`reset --hard\`, \`clean\`, \`branch -D\`, \`checkout --\`, \`restore\`) ; fusionner dans \`main\` ; lire ou copier les fichiers de secrets. Seul l'utilisateur pousse et fusionne dans \`main\`."
d86_p2="Fusion dans \`develop\` (décision D-86 de l'utilisateur) : seule la session fusionne, en local (\`git merge --no-ff\`, jamais de push), (1) une branche d'issue dont la revue est APPROUVÉ et dont \`scripts/fin-issue.sh\` rend \`FIN-ISSUE OK\`, (2) une branche \`docs/…\` dès sa relecture, sans attendre une demande par branche ; avant la fusion, la suite complète tourne avec l'historique Git, directement dans le worktree ; après, \`develop\` est vérifié et le worktree nettoyé (règle 4). Aucun autre agent ne fusionne."
d86_p3="y revient par PR (base = \`develop\`), fusionnée par la session aux seules conditions de D-86 (règle « INTERDIT » ci-dessus) et jamais dans \`main\`."
d86_p4="- Une branche et une PR par issue (\`feat/<prd>-<nn>-<slug>\`, base = \`develop\`) ; la session fusionne avec \`git merge --no-ff\` aux seules conditions de D-86 (règle « INTERDIT »), l'utilisateur fusionne dans \`main\`."
d86_p5="- Une branche et une PR par issue (base = \`develop\`) ; developer et relecteurs ne poussent ni ne fusionnent, la session ne pousse jamais et fusionne avec \`git merge --no-ff\` aux seules conditions de D-86 (règle « INTERDIT »), l'utilisateur fusionne dans \`main\`."
d86_p6="**Règles de l'orchestrateur** (procédure détaillée de chacune : \`factory/skills/deliver/SKILL.md\` ; aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86)"
d86_nb() { lire_depot "$depot" "$1" | grep -cF -- "$2"; } # nombre de lignes du fichier qui contiennent la phrase
d86_decision="$(lire_depot "$depot" backlog.md | grep -F '| D-86 |')"
verifier "d86_le_backlog_dit_toujours_la_decision_d86_que_les_deux_fichiers_reprennent" 0 "" contient "$d86_decision" "la session fusionne dans \`develop\` toute branche dont la revue est APPROUVÉ et \`fin-issue.sh\` à \`FIN-ISSUE OK\` (une branche \`docs/…\` : dès sa relecture), sans attendre une demande par branche ; avant la fusion, la suite complète tourne avec l'historique Git dans le worktree ; après, \`develop\` est vérifié et le worktree nettoyé"
for d86_f in AGENTS.md factory/templates/AGENTS.md; do
  d86_i=1
  for d86_p in "$d86_p1" "$d86_p2" "$d86_p3" "$d86_p4" "$d86_p5" "$d86_p6"; do
    verifier "d86_${d86_f##*/}_phrase_$d86_i : la règle de fusion de D-86 est écrite une seule fois" 0 "" test "$(d86_nb "$d86_f" "$d86_p")" = 1
    d86_i=$((d86_i + 1))
  done
  verifier "d86_${d86_f##*/}_plus_aucune_phrase_ne_dit_que_seul_l_utilisateur_fusionne_dans_develop" 0 "" test "$(d86_nb "$d86_f" "l'utilisateur fusionne avec \`git merge --no-ff\`")" = 0 -a "$(d86_nb "$d86_f" "un agent ne fusionne que sur demande explicite")" = 0 -a "$(d86_nb "$d86_f" "aucune ne donne le droit de pousser ni de fusionner)")" = 0
  verifier "d86_${d86_f##*/}_pousser_fusionner_dans_main_et_lire_les_secrets_restent_interdits" 0 "" test "$(d86_nb "$d86_f" "jamais de push")" -ge 1 -a "$(d86_nb "$d86_f" "fusionner dans \`main\` ; lire ou copier les fichiers de secrets")" = 1
done
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
