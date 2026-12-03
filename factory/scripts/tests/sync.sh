#!/usr/bin/env bash
# Tests de factory/sync.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "sync.sh et init-projet.sh" \
  'factory/*' AGENTS.md scripts/ scripts/dashboard.sh scripts/lib- scripts/statuts.sh scripts/tableau-de-bord.sh; then
p="$(mktemp -d "$racine_tmp/s.XXXXXX")"; mkdir "$p/depot"; cp -R "$factory" "$p/depot/factory"; rm -rf "$p/depot/factory/scripts/tests"; cd "$p/depot" || exit 1
git init -q .
export HOME="$p/home"; mkdir -p "$HOME"
verifier "init : crée les fichiers" 0 "créé +AGENTS.md" ./factory/init-projet.sh --nom 'A&B/C | x'
[ -f .github/pull_request_template.md ] && ok "init : modèle de PR créé" || ko "init : modèle de PR créé"
[ -f README.md ] && head -1 README.md | grep_entier -F '# A&B/C | x' && ok "init : README.md racine créé avec le nom du projet" || ko "init : README.md racine créé" "$(head -1 README.md 2>&1)"
head -1 AGENTS.md | grep_entier -F '# A&B/C | x' && ok "nom du projet substitué (caractères spéciaux)" || ko "nom du projet substitué" "$(head -1 AGENTS.md)"
[ "$(cat .factory-version 2>/dev/null)" = "$(tr -d '[:space:]' < factory/VERSION)" ] && ok "init : .factory-version écrit" || ko "init : .factory-version écrit"
echo "0.0.1" > .factory-version
verifier "init : version différente signalée et mise à jour" 0 "mis à jour .factory-version \(0.0.1 ->" ./factory/init-projet.sh
echo "MODIFIÉ" >> AGENTS.md
verifier "init : relance sans rien écraser" 0 "conservé +AGENTS.md" ./factory/init-projet.sh
d5_liens() { local f cible manque=""; for f in factory/scripts/statuts.sh factory/scripts/lib-*.sh; do cible="scripts/$(basename "$f")"; { [ -L "$cible" ] && [ "$(readlink "$cible")" = "../$f" ] && [ -f "$cible" ]; } || manque="$manque $cible"; done; [ -x scripts/statuts.sh ] || manque="$manque (scripts/statuts.sh non exécutable)"; [ -z "$manque" ] || { echo "liens manquants :$manque"; return 1; }; }
verifier "ca34_init : les liens scripts/statuts.sh et scripts/lib-*.sh (bibliothèques du contrôle) sont créés vers factory/scripts/" 0 "" d5_liens
verifier "ca34_init : scripts/statuts.sh --table fonctionne par son lien dans le projet initialisé (bibliothèques et table trouvées)" 0 "Statuts d'une issue" ./scripts/statuts.sh --table
tail -1 AGENTS.md | grep_entier MODIFIÉ && ok "AGENTS.md modifié est conservé" || ko "AGENTS.md modifié est conservé"
[ -f .claude/agents/developer.md ] && grep -q '^tools: Read, Write, Edit, Glob, Grep, Bash$' .claude/agents/developer.md && ok "agent généré avec les outils de l'en-tête (sans suivi de progression)" || ko "agent généré" "$(cat .claude/agents/developer.md 2>&1 | head -6)"
[ ! -e factory/prompts/orchestrator.md ] && [ ! -e .claude/agents/orchestrator.md ] && ok "pas de prompt ni d'agent orchestrateur (rôle de la session principale)" || ko "pas de prompt ni d'agent orchestrateur"
[ -L scripts/dashboard.sh ] && [ "$(readlink scripts/dashboard.sh)" = "../factory/scripts/dashboard.sh" ] && [ -x scripts/dashboard.sh ] && ok "init : scripts/dashboard.sh lié (lien relatif vers factory/scripts/)" || ko "init : lien scripts/dashboard.sh" "$(ls -l scripts/ 2>&1 | tr '\n' '|')"
grep -qx 'dashboard.html' .gitignore && ok "init : dashboard.html dans le .gitignore créé" || ko "init : dashboard.html dans le .gitignore" "$(grep -n html .gitignore)"
[ -f .factory.conf ] && grep -qx 'MAX_ITERATIONS_REVUE=3' .factory.conf && grep -qx 'NOTIFICATION_COMMANDE=' .factory.conf && grep -qx 'NOTIFICATION_DESTINATAIRE=' .factory.conf && grep -qx 'NOTIFICATION_EXPEDITEUR=' .factory.conf && ok "init : .factory.conf créé (3 itérations, notification vide)" || ko "init : .factory.conf créé" "$(cat .factory.conf 2>&1 | grep -v '^#' | tr '\n' '|')"
grep -qx '.factory.local.conf' .gitignore && ok "init : .factory.local.conf dans le .gitignore créé" || ko "init : .factory.local.conf dans le .gitignore"
rappel="Notifications : renseignez NOTIFICATION_COMMANDE et NOTIFICATION_DESTINATAIRE dans .factory.local.conf (non versionné) pour être prévenu d'une issue bloquée en revue."
printf '%s\n' "$(./factory/init-projet.sh 2>&1)" | grep_entier -xF "$rappel" && ok "init : rappel de renseigner .factory.local.conf" || ko "init : rappel .factory.local.conf"
printf 'NOTIFICATION_COMMANDE=sendmail\nNOTIFICATION_DESTINATAIRE=moi@example.com\n' > .factory.local.conf
printf '%s\n' "$(./factory/init-projet.sh 2>&1)" | grep_entier -F "Notifications :" && ko "init : plus de rappel une fois la notification configurée" || ok "init : plus de rappel une fois la notification configurée"
rm .factory.local.conf
# Migration 1.8.0 : l'ancien lien du script renommé est mort ; init-projet.sh le signale avec la commande, sans rien supprimer.
ln -s ../factory/scripts/tableau-de-bord.sh scripts/tableau-de-bord.sh
out="$(./factory/init-projet.sh 2>&1)"
printf '%s\n' "$out" | grep_entier -xF "à supprimer scripts/tableau-de-bord.sh : lien mort (script retiré ou renommé), supprimez-le : rm scripts/tableau-de-bord.sh" && [ -L scripts/tableau-de-bord.sh ] && ok "migration : lien mort dans scripts/ signalé avec la commande rm, jamais supprimé" || ko "migration : lien mort signalé" "$(printf '%s' "$out" | grep -n 'scripts/' | tr '\n' '|')"
rm scripts/tableau-de-bord.sh
out="$(./factory/init-projet.sh 2>&1)"; printf '%s' "$out" | grep_entier 'à supprimer' && ko "migration : plus de message une fois le lien mort supprimé" "$out" || ok "migration : plus de message une fois le lien mort supprimé"
mkdir -p "$HOME/.claude/plugins"; echo '{"plugins":{"savvy-progress@x":[]}}' > "$HOME/.claude/plugins/installed_plugins.json"
./factory/sync.sh >/dev/null && grep -q 'mcp__savvy-progress__step' .claude/agents/developer.md && ok "suivi de progression ajouté si le plugin est installé" || ko "suivi de progression ajouté"
! grep -q '3 à 8' .claude/agents/developer.md && grep -q 'selon la mission' .claude/agents/developer.md && grep -q 'ajuste' .claude/agents/developer.md && grep -q 'sans plancher ni plafond' .claude/agents/developer.md && grep -q 'ignore-le et poursuis' .claude/agents/developer.md && ok "suivi de progression : nombre d'étapes dynamique (plus de « 3 à 8 »), garde-fous conservés" || ko "suivi de progression dynamique" "$(grep -n 'étape' .claude/agents/developer.md)"
printf -- '---\nname: casse\n---\n' > factory/prompts/casse.md; cp factory/claude/roles.conf "$p/roles.conf"; printf 'casse | Read | | \n' >> factory/claude/roles.conf
verifier "en-tête incomplet (sans description) = erreur" 1 "En-tête incomplet" ./factory/sync.sh
rm factory/prompts/casse.md; cp "$p/roles.conf" factory/claude/roles.conf
fi

if section "sync.sh (neutre) et sync-claude.sh (Claude Code)" \
  .agents/skills .claude/skills CLAUDE.md factory/claude/roles.conf factory/prompts/ factory/prompts/libre.md factory/sync-claude.sh factory/sync.sh; then
p="$(mktemp -d "$racine_tmp/s.XXXXXX")" # dossier des copies de depot_sync (RG-02 du PRD 013 : la section ne reprend plus celui d'une autre)
instantane() { (cd "$1" && find .claude .agents -type l -exec sh -c 'printf "L %s -> %s\n" "$1" "$(readlink "$1")"' _ {} \; 2>/dev/null; find .claude/agents -type f -exec sh -c 'echo "F $1"; cat "$1"' _ {} \; 2>/dev/null | cat) | sort; }
d="$(depot_sync s-sans)"; cd "$d" || exit 1; touch CLAUDE.md
verifier "sync.sh --sans-claude : réussit" 0 "" ./factory/sync.sh --sans-claude
[ -L .agents/skills ] && [ "$(readlink .agents/skills)" = "../factory/skills" ] && ok "--sans-claude : .agents/skills créé" || ko "--sans-claude : .agents/skills créé"
[ ! -e .claude/skills ] && [ ! -e .claude/agents ] && ok "--sans-claude : ni .claude/skills ni .claude/agents (malgré CLAUDE.md)" || ko "--sans-claude : rien de Claude" "$(ls -A .claude 2>&1)"
d="$(depot_sync s-avec)"; cd "$d" || exit 1; touch CLAUDE.md
./factory/sync.sh >/dev/null 2>&1; instantane "$d" > "$d/apres-sync.txt"
rm -rf .claude; ./factory/sync-claude.sh >/dev/null 2>&1; ln -sfn ../factory/skills .agents/skills; instantane "$d" > "$d/apres-claude.txt"
[ -s "$d/apres-sync.txt" ] && cmp -s "$d/apres-sync.txt" "$d/apres-claude.txt" && grep -q '^F .claude/agents/developer.md' "$d/apres-sync.txt" && grep -q '^L .claude/skills' "$d/apres-sync.txt" && ok "sync.sh avec CLAUDE.md : mêmes agents et liens que sync-claude.sh seul" || ko "sync.sh avec CLAUDE.md = sync-claude.sh" "$(diff "$d/apres-sync.txt" "$d/apres-claude.txt" 2>&1 | head -5)"
d="$(depot_sync s-dossier)"; cd "$d" || exit 1; mkdir .claude
./factory/sync.sh >/dev/null 2>&1; [ ! -e .claude/skills ] && [ ! -e .claude/agents ] && ok "dossier .claude/ seul (sans CLAUDE.md) : pas de mode Claude" || ko "dossier .claude/ seul : pas de mode Claude" "$(ls -A .claude 2>&1 | tr '\n' ' ')"
d="$(depot_sync s-nu)"; cd "$d" || exit 1
verifier "projet sans CLAUDE.md ni .claude : sync.sh réussit" 0 "" ./factory/sync.sh
[ -L .agents/skills ] && [ ! -e .claude ] && ok "projet sans CLAUDE.md ni .claude : rien de Claude créé" || ko "projet sans CLAUDE.md ni .claude" "$(ls -A 2>&1 | tr '\n' ' ')"
./factory/sync.sh --claude >/dev/null 2>&1; [ -L .claude/skills ] && [ -f .claude/agents/spec-writer.md ] && ok "--claude force l'appel de sync-claude.sh" || ko "--claude force l'appel"
d="$(depot_sync s-seul)"; cd "$d" || exit 1
verifier "sync-claude.sh seul : réussit et annonce ses agents" 0 "developer" ./factory/sync-claude.sh
[ -L .claude/skills ] && [ -f .claude/agents/code-reviewer.md ] && [ ! -e .agents ] && ok "sync-claude.sh seul : .claude/skills et agents, pas .agents" || ko "sync-claude.sh seul"
verifier "sync.sh : option inconnue = 64 et usage" 64 "Usage" ./factory/sync.sh --bidon
verifier "sync-claude.sh : option inconnue = 64 et usage" 64 "Usage" ./factory/sync-claude.sh --bidon
verifier "sync.sh : --claude et --sans-claude ensemble = 64" 64 "Usage" ./factory/sync.sh --claude --sans-claude
d="$(depot_sync s-vide)"; cd "$d" || exit 1
rm -f factory/prompts/*.md; printf '# Prompt sans en-tête\n' > factory/prompts/libre.md; printf '# aucun rôle\n' > factory/claude/roles.conf
bash_ancien=/bin/bash; [ -x "$bash_ancien" ] || bash_ancien="$BASH"
verifier "sync-claude.sh sans aucun agent à générer, sous $("$bash_ancien" -c 'echo "bash $BASH_VERSION"') (set -u)" 0 "agents :" "$bash_ancien" ./factory/sync-claude.sh
fi
if section "sync.sh : installation des hooks de contrôle de fusion et règles de refus de --no-verify (PRD 018, issue 018-03)" \
  .agents/skills .claude .claude/settings.json CLAUDE.md factory/init-projet.sh factory/scripts/controle-fusion.sh factory/scripts/lib-besoins.sh factory/scripts/lib-constats.sh \
  factory/scripts/lib-dependances.sh factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh \
  factory/scripts/statuts.sh factory/scripts/statuts.table factory/sync-claude.sh factory/sync.sh factory/templates/.claude/settings.json \
  scripts/controle-fusion.sh scripts/statuts.sh; then
p="$(mktemp -d "$racine_tmp/s.XXXXXX")"; ih_p="$p" # dossier des dépôts jetables de la section
# Assistants de la section : tout dépôt est jetable, sous le dossier temporaire de la suite ; aucun test n'écrit dans les hooks ni la configuration du dépôt courant.
ih_marqueur='# factory-hook : controle-fusion (PRD 018) ; installé par factory/sync.sh, ne pas modifier' # ligne marqueur du hook de la factory (source indépendante du script)
ih_hooks="pre-merge-commit pre-commit"
ih_lancer() { garde_git ih_lancer || return $?; ih_out="$(./factory/sync.sh "$@" 2>&1)"; ih_code=$?; } # ih_lancer [options] : sync.sh capturé (sortie dans ih_out, code dans ih_code)
ih_ligne() { [ "$(grep -cxE -e "$1" <<<"$ih_out")" = 1 ]; } # ih_ligne <motif grep -E> : exactement une ligne de la sortie correspond (ligne entière)
ih_dossier() { garde_git ih_dossier || return $?; printf '%s/hooks' "$(cd "$(git rev-parse --git-common-dir)" && pwd)"; } # ih_dossier : le dossier de hooks du dépôt courant
ih_etat() { # ih_etat <hook> : état d'un hook (lien et cible, ou mode et empreinte du contenu, ou absent) pour comparer avant et après
  local f; f="$(ih_dossier)/$1"
  if [ -L "$f" ]; then printf 'L %s' "$(readlink "$f")"; elif [ -f "$f" ]; then printf 'F %s %s' "$(ls -ld "$f" | cut -c1-10)" "$(cksum < "$f")"; else printf 'absent'; fi
}
ih_installe() { local f; f="$(ih_dossier)/$1"; [ -f "$f" ] && [ ! -L "$f" ] && [ -x "$f" ] && [ "$(sed -n 2p "$f")" = "$ih_marqueur" ]; } # ih_installe <hook> : hook de la factory, exécutable
ih_conserve_ligne() { ih_ligne "Hook $1 existant conservé, contrôle de fusion non installé : .*/hooks/$1 ; pour l'activer, ajoutez-y l'appel de scripts/controle-fusion.sh"; } # ih_conserve_ligne <hook>
ih_depot_cf() { # ih_depot_cf : dépôt de cf_depot (backlog sans erreur, scripts de contrôle) avec sync.sh versionné et sans les hooks que cf_depot pose ; le dossier des dépôts de la section est rétabli
  garde_git ih_depot_cf || return $?
  cf_depot && rm -f .git/hooks/pre-merge-commit .git/hooks/pre-commit && cp "$factory/sync.sh" factory/sync.sh && gd_ add -A && gd_ commit -q -m "sync.sh versionné"
  p="$ih_p"
}
ih_alias() { [ -L .agents/skills ] && [ "$(readlink .agents/skills)" = "../factory/skills" ] && ih_ligne 'Alias créés : \.agents/skills'; }

# ca15 : dépôt sans hook : les deux hooks sont créés, exécutables, une ligne « Hook installé » chacun ; relancé : « Hook à jour » et fichiers identiques
d="$(depot_sync ih-ca15)"; cd "$d" || exit 1
ih_lancer
verifier "ca15_installation : dépôt sans hook, sync.sh : code 0, une ligne « Hook installé : <hook> (<chemin>) » par hook" 0 "" \
  test "$ih_code|$(ih_ligne 'Hook installé : pre-merge-commit \(.*/\.git/hooks/pre-merge-commit\)' && echo a)|$(ih_ligne 'Hook installé : pre-commit \(.*/\.git/hooks/pre-commit\)' && echo b)" = "0|a|b"
verifier "ca15_installation : les deux hooks existent dans .git/hooks, fichiers exécutables portant la ligne marqueur" 0 "" test "$(ih_installe pre-merge-commit && ih_installe pre-commit && echo oui)" = oui
ih_avant="$(ih_etat pre-merge-commit)|$(ih_etat pre-commit)"; ih_lancer
verifier "ca15_relance : seconde exécution : code 0, « Hook à jour : <hook> » pour chacun, aucune ligne « Hook installé »" 0 "" \
  test "$ih_code|$(ih_ligne 'Hook à jour : pre-merge-commit' && echo a)|$(ih_ligne 'Hook à jour : pre-commit' && echo b)|$(grep -c 'Hook installé' <<<"$ih_out")" = "0|a|b|0"
verifier "ca15_relance : les deux fichiers sont identiques octet pour octet (mode et empreinte)" 0 "" test "$ih_avant" = "$(ih_etat pre-merge-commit)|$(ih_etat pre-commit)"

# ca16 : hook étranger ou lien symbolique : conservé tel quel et signalé, l'autre hook est installé, alias créés, code 0 (chaque cas dans son dépôt)
ih_externe="$racine_tmp/ih-externe"; printf 'cible hors du dépôt\n' > "$ih_externe"
ih_etranger() { garde_ecriture ih_etranger "$(ih_dossier)" || return $?; mkdir -p "$(ih_dossier)"; printf '#!/bin/sh\necho hook de l utilisateur\n' > "$(ih_dossier)/$1"; chmod 750 "$(ih_dossier)/$1"; } # ih_etranger <hook> : hook de l'utilisateur
ih_lien() { garde_ecriture ih_lien "$(ih_dossier)" || return $?; mkdir -p "$(ih_dossier)"; ln -s "$ih_externe" "$(ih_dossier)/$1"; } # ih_lien <hook> : lien vers un fichier hors du dépôt
ih_cas16() { # ih_cas16 <nom> <hook conservé> <préparation> <autre hook> : le hook conservé est identique, signalé ; l'autre est installé ; alias ; code 0
  local d; d="$(depot_sync "$1")"; cd "$d" || exit 1; "$3" "$2"
  local avant; avant="$(ih_etat "$2")"; ih_lancer
  verifier "ca16_conserve_$1 : code 0, hook $2 identique avant et après ($avant), ligne « Hook $2 existant conservé, … » ; $4 installé ; alias créés" 0 "" \
    test "$ih_code|$([ "$avant" = "$(ih_etat "$2")" ] && echo identique)|$(ih_conserve_ligne "$2" && echo signale)|$(ih_installe "$4" && ih_ligne "Hook installé : $4 .*" && echo installe)|$(ih_alias && echo alias)" = "0|identique|signale|installe|alias"
}
ih_cas16 etranger-pre-commit pre-commit ih_etranger pre-merge-commit
ih_cas16 lien-pre-merge-commit pre-merge-commit ih_lien pre-commit
ih_cas16 etranger-pre-merge-commit pre-merge-commit ih_etranger pre-commit
ih_cas16 lien-pre-commit pre-commit ih_lien pre-merge-commit
d="$(depot_sync ih-ca16-deux)"; cd "$d" || exit 1; ih_etranger pre-commit; ih_lien pre-merge-commit
ih_avant="$(ih_etat pre-merge-commit)|$(ih_etat pre-commit)"; ih_lancer
verifier "ca16_conserve_deux : hook étranger et lien ensemble : les deux identiques, les deux lignes « existant conservé », aucun « Hook installé », code 0" 0 "" \
  test "$ih_code|$([ "$ih_avant" = "$(ih_etat pre-merge-commit)|$(ih_etat pre-commit)" ] && echo identiques)|$(ih_conserve_ligne pre-commit && ih_conserve_ligne pre-merge-commit && echo signales)|$(grep -c 'Hook installé' <<<"$ih_out")" = "0|identiques|signales|0"

# ca17 : hooks d'une version précédente (marqueur présent, contenu différent) : remplacés par les hooks courants
d="$(depot_sync ih-ca17-ref)"; cd "$d" || exit 1; ih_lancer; ih_ref="$(cat "$(ih_dossier)/pre-commit")"
d="$(depot_sync ih-ca17)"; cd "$d" || exit 1; mkdir -p .git/hooks
for h in $ih_hooks; do printf '#!/bin/sh\n%s\necho version precedente\n' "$ih_marqueur" > ".git/hooks/$h"; chmod +x ".git/hooks/$h"; done
ih_lancer
verifier "ca17_mise_a_jour : hooks d'une version précédente remplacés par les hooks courants : code 0, « Hook installé : <hook> » pour chacun" 0 "" \
  test "$ih_code|$(ih_ligne 'Hook installé : pre-merge-commit .*' && echo a)|$(ih_ligne 'Hook installé : pre-commit .*' && echo b)|$([ "$(cat .git/hooks/pre-commit)" = "$ih_ref" ] && [ "$(cat .git/hooks/pre-merge-commit)" = "$ih_ref" ] && echo courants)|$(ih_installe pre-commit && ih_installe pre-merge-commit && echo exec)" = "0|a|b|courants|exec"

# ca18 : --sans-claude installe les hooks sans appeler sync-claude.sh ; init-projet.sh, avec ou sans --sans-claude, les installe et lie scripts/controle-fusion.sh
d="$(depot_sync ih-ca18)"; cd "$d" || exit 1; touch CLAUDE.md
printf '#!/bin/sh\ntouch appele\n' > factory/sync-claude.sh; chmod +x factory/sync-claude.sh
ih_lancer --sans-claude
verifier "ca18_sans_claude : sync.sh --sans-claude avec CLAUDE.md : code 0, les deux hooks installés, sync-claude.sh non appelé" 0 "" \
  test "$ih_code|$(ih_installe pre-merge-commit && ih_installe pre-commit && echo hooks)|$([ ! -e appele ] && echo non-appele)" = "0|hooks|non-appele"
ih_lancer
verifier "ca18_sans_claude : le même dépôt sans l'option : sync-claude.sh est appelé (le cas est réel)" 0 "" test -e appele
ih_cas18() { # ih_cas18 <nom> [option] : init-projet.sh dans un dépôt jetable : hooks installés, scripts/controle-fusion.sh lié à la factory
  local d; d="$(depot_sync "$1")"; cd "$d" || exit 1
  verifier "ca18_init_$1 : init-projet.sh ${2:-sans option} : code 0" 0 "" ./factory/init-projet.sh ${2:+"$2"}
  verifier "ca18_init_$1 : les deux hooks sont installés, scripts/controle-fusion.sh est un lien vers factory/scripts/controle-fusion.sh" 0 "" \
    test "$(ih_installe pre-merge-commit && ih_installe pre-commit && echo hooks)|$([ -L scripts/controle-fusion.sh ] && readlink scripts/controle-fusion.sh)" = "hooks|../factory/scripts/controle-fusion.sh"
}
ih_cas18 complet
ih_cas18 sans-claude --sans-claude

# ca19 : core.hooksPath réglé, puis hors dépôt Git : rien d'écrit, une ligne par hook, code 0, configuration Git identique (RG-17)
d="$(depot_sync ih-ca19)"; cd "$d" || exit 1; ih_perso="$racine_tmp/ih-perso-hooks"; mkdir -p "$ih_perso"; git config core.hooksPath "$ih_perso"
ih_instantane() { garde_git ih_instantane || return $?; cat "$(git rev-parse --git-common-dir)/config"; find "$(git rev-parse --git-common-dir)/hooks" "$ih_perso" -print | LC_ALL=C sort; } # ih_instantane : configuration Git et contenu des deux dossiers de hooks
ih_instantane > "$racine_tmp/ih-avant.txt"; ih_lancer
verifier "ca19_hookspath : core.hooksPath réglé : code 0, une ligne « core.hooksPath réglé (<chemin>) : hook <hook> non installé ; … » par hook" 0 "" \
  test "$ih_code|$(ih_ligne "core.hooksPath réglé \($ih_perso\) : hook pre-merge-commit non installé ; pour l'activer, appelez scripts/controle-fusion.sh depuis le hook pre-merge-commit de ce dossier" && echo a)|$(ih_ligne "core.hooksPath réglé \($ih_perso\) : hook pre-commit non installé ; pour l'activer, appelez scripts/controle-fusion.sh depuis le hook pre-commit de ce dossier" && echo b)" = "0|a|b"
verifier "ca19_hookspath : configuration Git, dossier de hooks du dépôt et dossier de core.hooksPath identiques avant et après (rien d'écrit)" 0 "" diff "$racine_tmp/ih-avant.txt" <(ih_instantane)
d="$racine_tmp/ih-hors-depot"; mkdir "$d"; cp -R "$factory" "$d/factory"; rm -rf "$d/factory/scripts/tests"; cd "$d" || exit 1
ih_lancer
verifier "ca19_hors_depot : hors dépôt Git : code 0, une ligne « Pas de dépôt Git : hook <hook> non installé » par hook, aucun hook écrit, alias créés" 0 "" \
  test "$ih_code|$(ih_ligne 'Pas de dépôt Git : hook pre-merge-commit non installé' && ih_ligne 'Pas de dépôt Git : hook pre-commit non installé' && echo lignes)|$(find "$racine_tmp/ih-hors-depot" -name 'pre-*' ! -path '*/factory/*' | wc -l | tr -d ' ')|$(ih_alias && echo alias)" = "0|lignes|0|alias"

# ca20 : structure bare avec deux worktrees : sync.sh dans le premier, la fusion qui ajoute une erreur dans develop depuis le second est refusée (un seul jeu de hooks)
ih_depot_cf
cf_branche feat/ih-erreur cf_backlog_modifier "$cf_e06_f01"
ih_c="$racine_tmp/ih-bare"; mkdir "$ih_c"; mv .git "$ih_c/.bare"; git --git-dir="$ih_c/.bare" config core.bare true
git --git-dir="$ih_c/.bare" worktree add -q -b ih-travail "$ih_c/premier" develop && git --git-dir="$ih_c/.bare" worktree add -q "$ih_c/second" develop
cd "$ih_c/premier" || exit 1; ih_lancer
verifier "ca20_worktrees : sync.sh dans le premier worktree : code 0, hooks installés dans le dossier commun, aucun dans les worktrees" 0 "" \
  test "$ih_code|$(ih_installe pre-merge-commit && ih_installe pre-commit && echo hooks)|$(ls "$ih_c/.bare/hooks" | grep -c '^pre-\(merge-\)\{0,1\}commit$')|$(ls "$ih_c/premier/.git" "$ih_c/second/.git" 2>/dev/null | grep -c hooks)" = "0|hooks|2|0"
cd "$ih_c/second" || exit 1; cf_fusion feat/ih-erreur
verifier "ca20_worktrees : la fusion qui ajoute E06 dans develop depuis le second worktree est refusée avec le message exact (code non nul, HEAD inchangé, en suspens)" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)|$(git rev-parse -q --verify MERGE_HEAD >/dev/null && echo suspens)" = "refus|suspens"
gd_ merge --abort

# d134 : le hook installé exécute controle-fusion.sh et lib-constats.sh de develop (état avant), pas ceux de la branche (D-134)
ih_depot_cf; ./factory/sync.sh >/dev/null 2>&1
ih_branche_controle() { garde_ecriture ih_branche_controle || return $?; cf_backlog_modifier "$cf_e06_f01" && printf '#!/usr/bin/env bash\nexit 0\n' > factory/scripts/controle-fusion.sh; } # la branche ajoute E06 et remplace le contrôle par un qui accepte tout
ih_temoin="$racine_tmp/ih-temoin-lib" # fichier que la bibliothèque de la branche crée si elle est lue (le contrôle la charge avec 2>/dev/null : un écho ne se verrait pas)
ih_branche_lib() { garde_ecriture ih_branche_lib || return $?; cf_backlog_modifier "$cf_e06_f01" && printf '\n[ "${BASH_SOURCE[1]##*/}" != controle-fusion.sh ] || { : > "%s"; exit 0; }\n' "$ih_temoin" >> factory/scripts/lib-constats.sh; } # la branche ajoute E06 ; sa bibliothèque, quand le contrôle la charge (pas statuts.sh, qui la charge légitimement), crée le témoin et fait sortir en code 0 (fusion acceptée)
cf_branche feat/ih-controle ih_branche_controle
cf_branche feat/ih-lib ih_branche_lib
ih_tmp="$racine_tmp/ih-tmp"; mkdir -p "$ih_tmp"
TMPDIR="$ih_tmp" cf_fusion feat/ih-controle
verifier "d134_aucune_trace : après la fusion refusée, le dossier temporaire du hook est supprimé (dossier vide)" 0 "" test -z "$(ls -A "$ih_tmp")"
verifier "d134_etat_avant_controle : la branche remplace controle-fusion.sh par un contrôle qui accepte tout : la fusion est refusée avec le message exact (le contrôle de develop s'applique)" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)" = refus
gd_ merge --abort
cf_fusion feat/ih-lib
verifier "d134_etat_avant_bibliotheque : la branche modifie lib-constats.sh (témoin et sortie en code 0) : la fusion est refusée avec le message exact, la bibliothèque de la branche n'est pas lue (aucun témoin)" 0 "" \
  test "$(cf_refusee 1 <<<"$cf_e06_f01_ligne" && echo refus)|$([ -e "$ih_temoin" ] && echo temoin || echo aucun-temoin)" = "refus|aucun-temoin"
gd_ merge --abort
d="$(depot_sync ih-hooks-nuls)"; cd "$d" || exit 1; ih_lancer
verifier "d134_hors_develop : le hook installé, lancé hors de la branche develop, ne fait rien : code 0 sans sortie" 0 "" test -z "$(cd "$d" && .git/hooks/pre-commit 2>&1)"

# d148 : develop sans controle-fusion.sh, hook installé : la fusion est refusée (code 1) par un message d'une ligne, sans trace ; le hook ne passe plus en silence
ih_depot_cf; ./factory/sync.sh >/dev/null 2>&1
cf_branche feat/ih-absent cf_backlog_modifier "$cf_e06_f01"
cf_develop gd_ rm -q factory/scripts/controle-fusion.sh
ih_absent_ligne='STATUTS FUSION REFUSÉE : contrôle absent de develop (factory/scripts/controle-fusion.sh), la fusion n'"'"'est pas contrôlée'
TMPDIR="$ih_tmp" cf_fusion feat/ih-absent
verifier "d148_controle_absent : develop sans factory/scripts/controle-fusion.sh, hook installé : fusion refusée (code 1, HEAD inchangé), le message d'une ligne « contrôle absent de develop … la fusion n'est pas contrôlée » (la seule ligne du hook, Git écrit ensuite la sienne)" 0 "" \
  test "$cf_code|$([ "$cf_apres" = "$cf_avant" ] && echo inchange)|$(grep -cxF -- "$ih_absent_ligne" <<<"$cf_err")|$(grep -c '^STATUTS' <<<"$cf_err")|$(grep -c '' <<<"$cf_err")" = "1|inchange|1|1|2"
verifier "d148_aucune_trace : aucun dossier temporaire du hook ne subsiste (dossier vide)" 0 "" test -z "$(ls -A "$ih_tmp")"
gd_ merge --abort

# ih_candidat : le fichier candidat .hook-installation.* est supprimé si le chmod échoue ; le code reste 0 et le hook suivant est tenté (chmod doublé : échoue au premier appel seulement)
d="$(depot_sync ih-candidat)"; cd "$d" || exit 1
ih_faux="$racine_tmp/ih-faux-bin"; mkdir -p "$ih_faux"
printf '#!/bin/sh\nif [ ! -e "%s/deja" ]; then : > "%s/deja"; exit 1; fi\nexec /bin/chmod "$@"\n' "$ih_faux" "$ih_faux" > "$ih_faux/chmod"; chmod 755 "$ih_faux/chmod"
ih_sortie="$(PATH="$ih_faux:$PATH" ./factory/sync.sh 2>"$racine_tmp/ih-candidat.err")"; ih_code=$?
ih_err="$(cat "$racine_tmp/ih-candidat.err")"
verifier "ih_candidat_nettoye : chmod en échec sur le premier hook : code 0, message exact sur stderr, pas de « Hook installé » pour lui, aucun fichier .hook-installation.* ne reste, l'autre hook est installé et les alias de skills sont créés" 0 "" \
  test "$ih_code|$ih_err|$(grep -c 'Hook installé : pre-merge-commit' <<<"$ih_sortie")|$(ls -A .git/hooks | grep -c '^\.hook-installation\.')|$(ls .git/hooks | grep -c '^pre-merge-commit$')|$(ls .git/hooks | grep -c '^pre-commit$')|$(grep -c 'Hook installé : pre-commit' <<<"$ih_sortie")|$([ -L .agents/skills ] && echo alias)" = "0|Hook pre-merge-commit non installé : écriture impossible ($(cd .git && pwd)/hooks/pre-merge-commit)|0|0|0|1|1|alias"

# ih_dossier_ferme : dossier de hooks non inscriptible (mktemp échoue) : code 0, message exact pour CHAQUE hook, aucun fichier .hook-installation.*, le reste de sync.sh a tourné (droits restaurés aussitôt, avant toute assertion)
d="$(depot_sync ih-dossier-ferme)"; cd "$d" || exit 1
mkdir -p .git/hooks; chmod 555 .git/hooks
ih_sortie="$(./factory/sync.sh 2>"$racine_tmp/ih-ferme.err")"; ih_code=$?
chmod 755 .git/hooks; ih_err="$(cat "$racine_tmp/ih-ferme.err")"
verifier "ih_dossier_ferme : dossier de hooks non inscriptible : code 0, message exact pour chaque hook sur stderr (rien d'autre), aucun hook ni fichier .hook-installation.*, alias de skills créés" 0 "" \
  test "$ih_code|$ih_err|$(ls -A .git/hooks | grep -c '^\.hook-installation\.')|$(ls .git/hooks | grep -c '^pre-\(merge-\)\{0,1\}commit$')|$(grep -c 'Hook installé' <<<"$ih_sortie")|$([ -L .agents/skills ] && echo alias)" = "0|Hook pre-merge-commit non installé : écriture impossible ($(cd .git && pwd)/hooks/pre-merge-commit)
Hook pre-commit non installé : écriture impossible ($(cd .git && pwd)/hooks/pre-commit)|0|0|0|alias"

# cs04 : liens symboliques vers un fichier hors du dépôt : ni les liens ni leurs cibles ne sont modifiés (empreintes identiques)
d="$(depot_sync ih-cs04)"; cd "$d" || exit 1
ih_cible_a="$racine_tmp/ih-cible-a"; ih_cible_b="$racine_tmp/ih-cible-b"; printf 'A\n' > "$ih_cible_a"; printf 'B\n' > "$ih_cible_b"; chmod 640 "$ih_cible_a" "$ih_cible_b"
mkdir -p .git/hooks; ln -s "$ih_cible_a" .git/hooks/pre-merge-commit; ln -s "$ih_cible_b" .git/hooks/pre-commit
ih_empreintes() { printf '%s|%s|%s|%s|%s|%s\n' "$(readlink .git/hooks/pre-merge-commit)" "$(readlink .git/hooks/pre-commit)" "$(cksum < "$ih_cible_a")" "$(cksum < "$ih_cible_b")" "$(ls -ld "$ih_cible_a" "$ih_cible_b" | cut -c1-10 | tr '\n' ' ')" "$(ls -l .git/hooks | grep -c -- '->')"; }
ih_avant="$(ih_empreintes)"; ih_lancer
verifier "cs04_liens_symboliques : liens vers un fichier hors du dépôt : liens et cibles inchangés (cible, empreinte, mode), les deux signalés, code 0" 0 "" \
  test "$ih_code|$([ "$ih_avant" = "$(ih_empreintes)" ] && echo identiques)|$(ih_conserve_ligne pre-merge-commit && ih_conserve_ligne pre-commit && echo signales)" = "0|identiques|signales"
verifier "cs04_liens_symboliques : le cas est réel, les empreintes comparées portent bien sur deux liens et deux cibles" 0 "" test "$ih_avant" = "$ih_cible_a|$ih_cible_b|$(cksum < "$ih_cible_a")|$(cksum < "$ih_cible_b")|-rw-r----- -rw-r----- |2"

# cs04 (suite) : lien symbolique vers un fichier qui CONTIENT la ligne marqueur : ce n'est pas un hook de la factory, le lien et sa cible restent inchangés et le lien est signalé
d="$(depot_sync ih-cs04-marqueur)"; cd "$d" || exit 1
ih_cible_m="$racine_tmp/ih-cible-marqueur"; printf '#!/bin/sh\n%s\necho cible\n' "$ih_marqueur" > "$ih_cible_m"; chmod 750 "$ih_cible_m"
mkdir -p .git/hooks; ln -s "$ih_cible_m" .git/hooks/pre-commit
ih_avant="$(readlink .git/hooks/pre-commit)|$(cksum < "$ih_cible_m")|$(ls -ld "$ih_cible_m" | cut -c1-10)"; ih_lancer
verifier "cs04_lien_vers_marqueur : lien vers un fichier portant la ligne marqueur : lien (reste un lien) et cible inchangés, lien signalé « existant conservé », pre-merge-commit installé, code 0" 0 "" \
  test "$ih_code|$([ -L .git/hooks/pre-commit ] && echo lien)|$([ "$ih_avant" = "$(readlink .git/hooks/pre-commit)|$(cksum < "$ih_cible_m")|$(ls -ld "$ih_cible_m" | cut -c1-10)" ] && echo identiques)|$(ih_conserve_ligne pre-commit && echo signale)|$(ih_installe pre-merge-commit && echo installe)" = "0|lien|identiques|signale|installe"

# cs07 : les quatre règles de refus de RG-20 à l'identique dans .claude/settings.json et son modèle, les règles d'avant inchangées, JSON valide ; --sans-claude ne crée rien sous .claude/
ih_deny() { # ih_deny : les règles de refus du fichier, une par ligne (JSON lu sur l'entrée standard) ; 2 sans python3 ni jq
  if command -v python3 >/dev/null 2>&1; then python3 -I -c 'import json,sys; print("\n".join(json.load(sys.stdin)["permissions"]["deny"]))'
  elif command -v jq >/dev/null 2>&1; then jq -r '.permissions.deny[]'
  else return 2; fi
}
ih_anciennes="Bash(git pu""sh *)|Bash(git reset --hard *)|Bash(git clean *)|Bash(git branch -D *)|Bash(git checkout -- *)|Bash(git restore *)|Read(./.env)|Read(./.env.*)|Read(./secrets/**)" # règles d'avant la livraison (texte de 018-03)
ih_nouvelles='Bash(git merge *--no-verify*)|Bash(git commit *--no-verify*)|Bash(git commit -n*)|Bash(git commit * -n*)' # règles de RG-20
for ih_f in .claude/settings.json factory/templates/.claude/settings.json; do
  lire_depot "$depot" "$ih_f" > "$racine_tmp/ih-settings.json"
  verifier "cs07_regles_de_refus : $ih_f est un JSON valide dont les 9 règles d'avant sont présentes, inchangées et dans leur ordre" 0 "" \
    test "$(ih_deny < "$racine_tmp/ih-settings.json" | grep -vxF -e 'Bash(git merge *--no-verify*)' -e 'Bash(git commit *--no-verify*)' -e 'Bash(git commit -n*)' -e 'Bash(git commit * -n*)' | paste -sd'|' -)" = "$ih_anciennes"
  verifier "cs07_regles_de_refus : $ih_f contient les quatre règles de RG-20, dans cet ordre et sans doublon" 0 "" \
    test "$(ih_deny < "$racine_tmp/ih-settings.json" | grep -xF -e 'Bash(git merge *--no-verify*)' -e 'Bash(git commit *--no-verify*)' -e 'Bash(git commit -n*)' -e 'Bash(git commit * -n*)' | paste -sd'|' -)" = "$ih_nouvelles"
done
verifier "cs07_regles_de_refus : les deux fichiers ont exactement les mêmes règles de refus" 0 "" test "$(lire_depot "$depot" .claude/settings.json | ih_deny | cksum)" = "$(lire_depot "$depot" factory/templates/.claude/settings.json | ih_deny | cksum)"
d="$(depot_sync ih-cs07)"; cd "$d" || exit 1
verifier "cs07_sans_claude : init-projet.sh --sans-claude dans un dépôt jetable : code 0 et rien n'est créé sous .claude/" 0 "" test "$(./factory/init-projet.sh --sans-claude >/dev/null 2>&1; echo $?)|$([ ! -e .claude ] && echo absent)" = "0|absent"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
