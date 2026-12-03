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
printf '%s\n' "$conf_modele" | grep_entier -x 'NOTIFICATION_COMMANDE=' && printf '%s\n' "$conf_modele" | grep_entier 'NOTIFICATION_COMMANDE=sendmail -oi' && [ -z "$(chercher_depot "$depot" -i '(sendmail|mail) +-t([^a-z]|$)' factory/CHANGELOG.md "${suite_exclus[@]}")" ] && ok "exemple sendmail -oi (destinataire en argument), aucun exemple avec -t (sendmail ou mail)" || ko "exemple avec -t" "$(chercher_depot "$depot" -i '(sendmail|mail) +-t([^a-z]|$)' factory/CHANGELOG.md "${suite_exclus[@]}" | head -5 | tr '\n' '|')"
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
