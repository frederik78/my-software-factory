#!/usr/bin/env bash
# Tests de factory/scripts/worktree-issue.sh, dont le modèle de branches et la protection des branches (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "worktree-issue.sh : structure bare" \
  docs/issues/001-09-y.md docs/issues/001-12-y.md docs/prd/1.md factory/scripts/lib-issues.sh factory/scripts/statuts.table \
  factory/scripts/worktree-issue.sh factory/sync.sh scripts/worktree-issue.sh; then
p="$(nouveau_projet)"; cd "$p" || exit 1
reel="$(mktemp -d "$racine_tmp/reel.XXXXXX")/reel.git"
gc() { garde_git gc "$@" || return $?; git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .; printf '.env\n.factory.local.conf\n.agents/\n' > .gitignore
printf '#!/bin/sh\nmkdir -p "$(dirname "$0")/../.agents"; touch "$(dirname "$0")/../.agents/sync-lance"\n' > factory/sync.sh; chmod +x factory/sync.sh
issue_id "$p" 001-01 "À faire" docs/prd/1.md "[CA-1]" "[]"; issue_id "$p" 001-02 "À faire" docs/prd/1.md "[CA-2]" "[]"
git add -A; gc commit -qm init; git branch develop; printf 'SECRET=x\n' > .env
git clone -q --bare . "$reel"; git remote add origin "$reel"; git fetch -q origin
c="$(dirname "$reel")/conteneur"
avant="$(git rev-parse HEAD) $(git remote get-url origin) $(git status --porcelain | tr -d '\n')"
verifier "initialiser : conversion, fichiers non suivis rappelés" 0 "non suivis .*\.env" scripts/worktree-issue.sh initialiser "$p" "$c"
[ "$(git --git-dir="$c/.git" remote get-url origin)" = "$reel" ] && ok "initialiser : origin vise l'URL réelle" || ko "initialiser : origin vise l'URL réelle" "$(git --git-dir="$c/.git" remote get-url origin)"
[ "$(git --git-dir="$c/.git" config remote.origin.fetch)" = "+refs/heads/*:refs/remotes/origin/*" ] && git --git-dir="$c/.git" show-ref --verify --quiet refs/remotes/origin/develop && ok "initialiser : refspec de suivi et fetch faits" || ko "initialiser : refspec de suivi et fetch faits"
[ "$(git --git-dir="$c/.git" config --bool core.bare)" = true ] && [ ! -e "$c/.env" ] && [ -z "$(git --git-dir="$c/.git" grep -l SECRET HEAD 2>/dev/null)" ] && ok "initialiser : clone bare, .env non copié" || ko "initialiser : clone bare, .env non copié"
[ "$(git rev-parse HEAD) $(git remote get-url origin) $(git status --porcelain | tr -d '\n')" = "$avant" ] && ok "initialiser : source inchangée" || ko "initialiser : source inchangée"
verifier "initialiser : conteneur existant refusé" 1 "existe déjà" scripts/worktree-issue.sh initialiser "$p" "$c"
verifier "initialiser : source qui n'est pas un dépôt = 64" 64 "Pas un dépôt" scripts/worktree-issue.sh initialiser "$racine_tmp" "$c-2"
verifier "initialiser : arguments manquants = 64" 64 "" scripts/worktree-issue.sh initialiser "$p"
git --git-dir="$c/.git" worktree add -q "$c/develop" develop; cd "$c/develop" || exit 1
d1="$(cd "$c" && pwd -P)/feat-001-01-x"; d2="$(cd "$c" && pwd -P)/feat-001-02-x"
sortie_bare="$(scripts/worktree-issue.sh creer 001-01 2>&1)"; code=$?
[ "$code" -eq 0 ] && [ -d "$c/feat-001-01-x" ] && printf '%s' "$sortie_bare" | grep_entier "dossier : .*/feat-001-01-x" && ok "bare creer : dossier au même niveau que .git" || ko "bare creer : dossier au même niveau que .git" "$sortie_bare"
printf '%s' "$sortie_bare" | grep_entier "recommand" && ko "bare creer : pas d'avertissement" "$sortie_bare" || ok "bare creer : pas d'avertissement"
[ "$(git -C "$c/feat-001-01-x" rev-parse HEAD)" = "$(git rev-parse develop)" ] && ok "bare creer : branche partie de la base" || ko "bare creer : branche partie de la base"
[ -e "$c/feat-001-01-x/.agents/sync-lance" ] && ok "bare creer : sync.sh lancé dans le nouveau dossier" || ko "bare creer : sync.sh lancé dans le nouveau dossier"
cd "$c/feat-001-01-x" || exit 1
verifier "bare creer depuis un worktree de branche : pas d'imbrication" 0 "dossier : .*/conteneur/feat-001-02-x" scripts/worktree-issue.sh creer 001-02
[ -d "$c/feat-001-02-x" ] && [ ! -e "$c/feat-001-01-x/feat-001-02-x" ] && ok "bare : le dossier est dans le conteneur" || ko "bare : le dossier est dans le conteneur"
verifier "bare lister : worktrees du conteneur" 0 "feat-001-02-x" scripts/worktree-issue.sh lister
cd "$c/develop" || exit 1
gc -C "$c/feat-001-01-x" commit -q --allow-empty -m travail
verifier "bare nettoyer : refusé si non fusionné" 1 "n'est pas fusionnée" scripts/worktree-issue.sh nettoyer 001-01
[ -d "$c/feat-001-01-x" ] && ok "bare nettoyer refusé : dossier conservé" || ko "bare nettoyer refusé : dossier conservé"
gc merge -q --no-ff -m m feat/001-01-x
verifier "bare nettoyer : accepté après fusion" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-01 --branche
[ ! -e "$c/feat-001-01-x" ] && ok "bare nettoyer : dossier retiré" || ko "bare nettoyer : dossier retiré"
# Revue, itération 1
git --git-dir="$c/.git" config branch.develop.remote >/dev/null && [ "$(git --git-dir="$c/.git" config branch.develop.merge)" = refs/heads/develop ] && ok "initialiser : suivi amont des branches locales" || ko "initialiser : suivi amont des branches locales"
cd "$c/develop" || exit 1
issue_id "$c/develop" 001-04 "À faire" docs/prd/1.md "[CA-4]" "[]"; issue_id "$c/develop" 001-05 "À faire" docs/prd/1.md "[CA-5]" "[]"; issue_id "$c/develop" 001-06 "À faire" docs/prd/1.md "[CA-6]" "[]"; issue_id "$c/develop" 001-07 "À faire" docs/prd/1.md "[CA-7]" "[]"; git add -A; gc commit -qm issues
verifier "creer : préfixe ambigu refusé" 64 "Issue introuvable" scripts/worktree-issue.sh creer 00
printf -- '---\nid: 001-09\ntitre: Refacto\nprd: docs/prd/1.md\nstatut: À faire\ndepend_de: []\ncriteres: [CA-9]\nbranche: refactor/001-09-y\n---\n' > docs/issues/001-09-y.md; git add -A; gc commit -qm i9
verifier "creer : la branche vient du champ « branche » de l'issue" 0 "branche : refactor/001-09-y" scripts/worktree-issue.sh creer 001-09
[ -d "$c/refactor-001-09-y" ] && ok "creer : dossier nommé d'après la branche de l'issue" || ko "creer : dossier refactor-001-09-y absent" "$(ls "$c")"
gc -C "$c/refactor-001-09-y" commit -q --allow-empty -m travail; gc merge -q --no-ff -m m refactor/001-09-y
verifier "nettoyer : retrouve la branche du champ « branche »" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-09 --branche
printf -- '---\nid: 001-12\ntitre: T\nprd: docs/prd/1.md\nstatut: À faire\ndepend_de: []\ncriteres: [CA-12]\nbranche: ../x\n---\n' > docs/issues/001-12-y.md; git add -A; gc commit -qm i12
verifier "creer : champ « branche » invalide refusé" 64 "Branche invalide" scripts/worktree-issue.sh creer 001-12
scripts/worktree-issue.sh creer 001-04 >/dev/null 2>&1
git -C "$c/feat-001-04-x" checkout -q --detach; gc -C "$c/feat-001-04-x" commit -q --allow-empty -m perdu; git merge-base --is-ancestor feat/001-04-x develop || gc merge -q feat/001-04-x
verifier "nettoyer : HEAD détaché refusé" 1 "n'est pas sur la branche" scripts/worktree-issue.sh nettoyer 001-04
git -C "$c/feat-001-04-x" checkout -q feat/001-04-x
printf 'S=1\n' > "$c/feat-001-04-x/.env"; mkdir -p "$c/feat-001-04-x/.agents/cache"
sortie_n="$(scripts/worktree-issue.sh nettoyer 001-04 2>&1)"; code=$?
[ "$code" -eq 1 ] && printf '%s' "$sortie_n" | grep_entier '\.env' && ! printf '%s' "$sortie_n" | grep_entier 'S=1' && [ -f "$c/feat-001-04-x/.env" ] && ok "nettoyer : .env ignoré, refus et liste sans contenu" || ko "nettoyer : .env ignoré" "$sortie_n"
/bin/rm -f "$c/feat-001-04-x/.env"
verifier "nettoyer : artefacts connus admis" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-04
scripts/worktree-issue.sh creer 001-05 >/dev/null 2>&1; printf 'S=1\n' > "$c/feat-001-05-x/.env"
verifier "nettoyer --force passe outre les fichiers ignorés" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-05 --force
git push -q origin develop
scripts/worktree-issue.sh creer 001-06 >/dev/null 2>&1; gc -C "$c/feat-001-06-x" commit -q --allow-empty -m travail; git -C "$c/feat-001-06-x" push -q origin feat/001-06-x
distant="$(mktemp -d "$racine_tmp/dist.XXXXXX")"; git clone -q "$reel" "$distant/w"; gc -C "$distant/w" checkout -q develop; gc -C "$distant/w" merge -q --no-ff -m m origin/feat/001-06-x; git -C "$distant/w" push -q origin develop
verifier "nettoyer : fusion faite sur le distant reconnue" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-06
verifier "creer : develop en retard averti" 0 "develop a .* commit.* de retard" scripts/worktree-issue.sh creer 001-07
git -C "$c/feat-001-07-x" status >/dev/null
git --git-dir="$c/.git" remote set-url origin "$racine_tmp/absent.git"
issue_id "$c/develop" 001-08 "À faire" docs/prd/1.md "[CA-8]" "[]"; git add -A; gc commit -qm i8
verifier "creer : hors réseau, averti sans bloquer" 0 "fetch impossible" scripts/worktree-issue.sh creer 001-08
git --git-dir="$c/.git" remote set-url origin "$reel"
cd "$p" || exit 1
c2="$(dirname "$reel")/rel"; (cd "$(dirname "$reel")" && "$p/scripts/worktree-issue.sh" initialiser "$p" rel >/dev/null 2>&1); [ -d "$c2/.git" ] && ok "initialiser : chemin relatif résolu depuis le dossier d'appel" || ko "initialiser : chemin relatif résolu depuis le dossier d'appel"
verifier "initialiser : conteneur dans la source refusé" 64 "dans la source" scripts/worktree-issue.sh initialiser "$p" "$p/dedans"
git remote set-url origin "https://tok:SECRET@$(basename "$reel").invalid/x.git"
out="$(scripts/worktree-issue.sh initialiser "$p" "$c-m" 2>&1)"; printf '%s' "$out" | grep_entier SECRET && ko "initialiser : identifiants masqués" "$out" || ok "initialiser : identifiants masqués"
git remote set-url origin "$reel"
s2="$(mktemp -d "$racine_tmp/so.XXXXXX")"; git init -q "$s2"; gc -C "$s2" commit -q --allow-empty -m a
verifier "initialiser : sans origin, avertissement" 0 "origin vise le chemin local" scripts/worktree-issue.sh initialiser "$s2" "$s2-c"
verifier "initialiser : conteneur dans un parent absent de la source refusé" 64 "dans la source" scripts/worktree-issue.sh initialiser "$p" "$p/a/b"
out="$(scripts/worktree-issue.sh danser 2>&1)"; printf '%s' "$out" | grep_entier 'set -uo' && ko "usage : en-tête seul" "$out" || ok "usage : en-tête seul"
printf '%s' "$out" | grep_entier 'Code de sortie' && ok "usage : en-tête complet" || ko "usage : en-tête complet" "$out"
sortie_cl="$(scripts/worktree-issue.sh creer 001-01 2>&1)"; code=$?
nomp="$(basename "$p")"
[ "$code" -eq 0 ] && [ -d "../$nomp-001-01" ] && [ ! -e "../$nomp-001-01/.agents/sync-lance" ] && printf '%s' "$sortie_cl" | grep_entier "structure bare recommand" && ok "dépôt classique : emplacement inchangé, sans sync, avec avertissement" || ko "dépôt classique" "$sortie_cl"
fi

if section "worktree-issue.sh" \
  docs/prd/p.md factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/scripts/worktree-issue.sh scripts/worktree-issue.sh; then
w="$(nouveau_projet)"; cd "$w" || exit 1
git init -q -b main . && issue_id "$w" 001-01 "À faire" docs/prd/p.md "[CA-01]" "[]" && issue_id "$w" 001-02 "À faire" docs/prd/p.md "[CA-02]" "[001-01]"
git add -A >/dev/null && git commit -qm "socle"
nomw="$(basename "$w")"; dossier1="$(dirname "$w")/$nomw-001-01"; dossier2="$(dirname "$w")/$nomw-001-02"
verifier "creer : dossier, branche et base affichés" 0 "branche : feat/001-01-x" scripts/worktree-issue.sh creer 001-01
[ -d "$dossier1" ] && [ "$(git -C "$dossier1" rev-parse --abbrev-ref HEAD)" = "feat/001-01-x" ] && ok "le worktree est sur la branche de l'issue" || ko "le worktree est sur la branche de l'issue"
verifier "creer deux fois : refusé" 1 "existe déjà" scripts/worktree-issue.sh creer 001-01
verifier "creer : issue inconnue = 64" 64 "Issue introuvable" scripts/worktree-issue.sh creer 999
echo "travail" > "$dossier1/f.txt" && git -C "$dossier1" add -A && git -C "$dossier1" commit -qm "feat: travail"
verifier "creer --base (branches empilées)" 0 "branche : feat/001-02-x" scripts/worktree-issue.sh creer 001-02 --base feat/001-01-x
[ -f "$dossier2/f.txt" ] && ok "la branche empilée contient le travail de la précédente" || ko "la branche empilée contient le travail de la précédente"
verifier "nettoyer : refusé tant que la branche n'est pas fusionnée" 1 "n'est pas fusionnée" scripts/worktree-issue.sh nettoyer 001-01
git merge -q --no-ff feat/001-01-x -m "Merge feat/001-01-x" >/dev/null
verifier "nettoyer --branche après fusion" 0 "supprimé" scripts/worktree-issue.sh nettoyer 001-01 --branche
[ ! -d "$dossier1" ] && ! git show-ref --verify --quiet refs/heads/feat/001-01-x && ok "dossier et branche supprimés" || ko "dossier et branche supprimés"
verifier "lister" 0 "$nomw-001-02" scripts/worktree-issue.sh lister
verifier "commande inconnue = 64" 64 "" scripts/worktree-issue.sh danser
# branche_ascii, extraite du script et lancée par /bin/bash (3.2 sous macOS). « sans_temporaire » : ulimit -f 0, aucun fichier temporaire ne s'écrit (les tubes, si) ;
# une here-string n'y lance plus grep, et sa négation acceptait tout nom. La garde de texte tient aussi là où bash fait ses here-strings par un tube (bash 5.1+).
wa_juge() { # wa_juge <normal|sans_temporaire> <nom>
  /bin/bash -c 'eval "$(sed -n "/^branche_ascii()/,/^}/p" "$1")"
    ( if [ "$2" = sans_temporaire ]; then trap "" XFSZ; ulimit -f 0; fi
      if branche_ascii "$3"; then echo accepté; else echo refusé; fi ) 2>/dev/null | cat' _ "$w/scripts/worktree-issue.sh" "$1" "$2"
}
verifier_exact "branche_ascii sans temporaire inscriptible : « maſter » refusé" 0 "refusé" wa_juge sans_temporaire "maſter"
verifier_exact "branche_ascii sans temporaire inscriptible : « feat/a.b_c-1 » accepté" 0 "accepté" wa_juge sans_temporaire "feat/a.b_c-1"
verifier_exact "branche_ascii : saut de ligne au milieu refusé" 0 "refusé" wa_juge normal $'a\nb'
verifier_exact "branche_ascii : saut de ligne final refusé" 0 "refusé" wa_juge normal $'a\n'
verifier_exact "branche_ascii : valeur vide acceptée, comme avant" 0 "accepté" wa_juge normal ""
verifier_exact "branche_ascii : « maſter » refusé" 0 "refusé" wa_juge normal "maſter"
verifier_exact "branche_ascii : ni here-string ni tube vers grep" 0 "0" awk '/^branche_ascii\(\)/ { f = 1 } f && (/<<</ || /\|.*grep/) { n++ } f && /^}/ { exit } END { print n + 0 }' "$w/scripts/worktree-issue.sh"
fi

if section "modèle de branches (develop)" \
  'factory/stacks/*' .github/workflows/ci.yml docs/prd/p.md factory/scripts/lib-issues.sh \
  factory/scripts/statuts.table factory/scripts/worktree-issue.sh scripts/worktree-issue.sh; then
w="$(nouveau_projet)"; cd "$w" || exit 1
git init -q -b main . && issue_id "$w" 002-01 "À faire" docs/prd/p.md "[CA-01]" "[]" && issue_id "$w" 002-02 "À faire" docs/prd/p.md "[CA-02]" "[]" && issue_id "$w" 002-03 "À faire" docs/prd/p.md "[CA-03]" "[]"
git add -A >/dev/null && git commit -qm "socle"
nomw="$(basename "$w")"
verifier "creer sans develop : retombe sur main" 0 "\(main\)" scripts/worktree-issue.sh creer 002-01
git checkout -q -b develop && echo "d" > d.txt && git add -A >/dev/null && git commit -qm "chore: develop"
verifier "creer avec develop : la base par défaut est develop" 0 "\(develop\)" scripts/worktree-issue.sh creer 002-02
[ -f "$(dirname "$w")/$nomw-002-02/d.txt" ] && ok "la branche d'issue part de develop" || ko "la branche d'issue part de develop"
verifier "creer --base reste prioritaire sur develop" 0 "\(main\)" scripts/worktree-issue.sh creer 002-03 --base main
d2="$(dirname "$w")/$nomw-002-02"; echo "t" > "$d2/t.txt" && git -C "$d2" add -A && git -C "$d2" commit -qm "feat: travail"
git checkout -q main && git merge -q --no-ff feat/002-02-x -m "fusion dans main seulement" >/dev/null
verifier "nettoyer vérifie la fusion dans develop (pas main)" 1 "n'est pas fusionnée dans develop" scripts/worktree-issue.sh nettoyer 002-02
w="$(nouveau_projet)"; cd "$w" || exit 1
git init -q -b main . && issue_id "$w" 004-01 "À faire" docs/prd/p.md "[CA-01]" "[]"
git add -A >/dev/null && git commit -qm "socle"
distant="$(mktemp -d "$racine_tmp/distant.XXXXXX")"; git clone -q "$w" "$distant/d" && git -C "$distant/d" checkout -q -b develop && echo r > "$distant/d/r.txt" && git -C "$distant/d" add -A && git -C "$distant/d" commit -qm "chore: develop distante"
git remote add origin "$distant/d" && git fetch -q origin
! git show-ref --verify --quiet refs/heads/develop && verifier "creer sans develop locale : repli sur origin/develop" 0 "\(origin/develop\)" scripts/worktree-issue.sh creer 004-01 || ko "develop absente localement (préparation du test)"
[ -f "$(dirname "$w")/$(basename "$w")-004-01/r.txt" ] && ok "la branche d'issue part de origin/develop" || ko "la branche d'issue part de origin/develop"
w="$(nouveau_projet)"; cd "$w" || exit 1
git init -q -b tronc . && issue_id "$w" 005-01 "À faire" docs/prd/p.md "[CA-01]" "[]"
git add -A >/dev/null && git commit -qm "socle"
verifier "creer sans aucune base : message citant origin/develop" 64 "^Aucune base trouvée \(develop, origin/develop, origin/HEAD, main, master\) : passez --base\.$" scripts/worktree-issue.sh creer 005-01
for ci in .github/workflows/ci.yml $(cd "$depot" && ls factory/stacks/*/.github/workflows/ci.yml); do
  contenu="$(lire_depot "$depot" "$ci")"
  declencheurs="$(printf '%s\n' "$contenu" | awk '/^on:/ { dans = 1; next } dans && /^[^ ]/ { exit } dans { print }')"
  [ "$(printf '%s\n' "$declencheurs" | grep -A1 '^  push:$' | sed -n 2p)" = "    branches: [main, develop]" ] && [ "$(printf '%s\n' "$contenu" | grep -c 'branches:')" -eq 1 ] && printf '%s\n' "$declencheurs" | grep_entier '^  pull_request:$' && ok "CI : push sur main et develop, toute PR (même empilée), sans filtre de branche : $ci" || ko "CI : push main/develop et PR sans filtre : $ci" "$(printf '%s' "$declencheurs" | tr '\n' '|')"
done

# [A05] Aucune étape actions/checkout ne laisse le jeton dans .git/config : persist-credentials: false (aucun job ne pousse).
for ci in "$factory/../.github/workflows/ci.yml" "$factory"/stacks/*/.github/workflows/ci.yml; do
  bilan="$(awk '
    /^ *$/ { next }
    /- uses: actions\/checkout@/ { if (dans && !vu) manque++; n++; dans = 1; vu = 0; ind = index($0, "-"); next }
    dans { match($0, /[^ ]/); if (RSTART <= ind) { if (!vu) manque++; dans = 0 } else if ($0 ~ /^ +persist-credentials: false$/) vu = 1 }
    END { if (dans && !vu) manque++; print n + 0, manque + 0 }' "$ci")"
  [ "${bilan% *}" -gt 0 ] && [ "${bilan#* }" -eq 0 ] && ok "CI : chaque actions/checkout a persist-credentials: false : ${ci#"$factory"/../}" || ko "CI : persist-credentials: false sur chaque checkout : $ci" "étapes checkout / sans l'option : $bilan"
done

# Avant l'issue socle, un projet Java n'a pas de pom.xml : setup-java (cache: maven) et ./mvnw échoueraient sur chaque push.
ci_java="$factory/stacks/java-maven/.github/workflows/ci.yml"
etapes_java="$(grep -cE 'uses: actions/setup-java@|run: \./mvnw' "$ci_java")"
gardes_java="$(grep -cF "hashFiles('pom.xml') != ''" "$ci_java")"
[ "$etapes_java" -gt 0 ] && [ "$gardes_java" -eq "$etapes_java" ] && ok "CI java-maven : setup-java et mvnw ne s'exécutent que si pom.xml existe" || ko "CI java-maven : garde pom.xml manquante" "$gardes_java garde(s) pour $etapes_java étape(s)"
grep -qF "hashFiles('pom.xml') == ''" "$ci_java" && grep -q '::notice::' "$ci_java" && ok "CI java-maven : sans pom.xml, le job signale que la vérification est ignorée" || ko "CI java-maven : aucun signalement sans pom.xml"
fi

# PRD 009, issue 009-03 : règles à clé (3, 4, 5) dans la skill deliver ; worktree-issue.sh nettoyer refuse main, master, develop et le dossier de l'issue.
if section "règles à clé et protection des branches (PRD 009, issue 009-03)" \
  .claude/settings.json AGENTS.md docs/ docs/prd/1.md factory/scripts factory/scripts/config-factory.sh factory/scripts/etat-issues.sh \
  factory/scripts/lib-besoins.sh factory/scripts/lib-config.sh factory/scripts/lib-constats.sh factory/scripts/lib-dependances.sh \
  factory/scripts/lib-fusion.sh factory/scripts/lib-issues.sh factory/scripts/lib-preuves.sh factory/scripts/lib-verdict.sh factory/scripts/statuts.sh \
  factory/scripts/statuts.table factory/scripts/worktree-issue.sh factory/skills/deliver/* factory/templates/.claude/settings.json \
  scripts/config-factory.sh scripts/etat-issues.sh scripts/statuts.sh scripts/worktree-issue.sh; then
gw() { garde_git gw "$@" || return $?; git -c user.name=t -c user.email=t@t "$@"; }
w9_issue() { # w9_issue <dossier> <id> <branche (vide = défaut)>
  garde_ecriture w9_issue "$1/docs/issues" || return $?
  printf -- '---\nid: %s\ntitre: T\nprd: docs/prd/1.md\nstatut: À faire\ndepend_de: []\ncriteres: [CA-1]\nbranche: %s\n---\n' "$2" "$3" > "$1/docs/issues/$2-x.md"
}
w9_conteneur() { # w9_conteneur : conteneur bare jetable (worktrees develop, main, master) ; affiche son chemin physique
  garde_git w9_conteneur || return $?
  local d src c
  d="$(mktemp -d "$racine_tmp/w9.XXXXXX")"; src="$d/src"; mkdir -p "$src/factory" "$src/scripts" "$src/docs/issues"
  cp -R "$factory/scripts" "$src/factory/scripts"; rm -rf "$src/factory/scripts/tests"
  local s; for s in "$src"/factory/scripts/*.sh; do ln -s "../factory/scripts/$(basename "$s")" "$src/scripts/$(basename "$s")"; done
  printf '#!/bin/sh\nexit 0\n' > "$src/factory/sync.sh"; chmod +x "$src/factory/sync.sh"
  w9_issue "$src" 001-01 ""; w9_issue "$src" 001-02 ""; w9_issue "$src" 001-03 ""; w9_issue "$src" 001-04 ""
  w9_issue "$src" 001-20 develop; w9_issue "$src" 001-21 main; w9_issue "$src" 001-22 master
  w9_issue "$src" 001-23 Develop; w9_issue "$src" 001-24 MAIN; w9_issue "$src" 001-25 feat/garde
  git -C "$src" init -q -b develop . && git -C "$src" add -A && gw -C "$src" commit -qm init && git -C "$src" branch main && git -C "$src" branch master || return 1
  c="$d/conteneur"; "$src/scripts/worktree-issue.sh" initialiser "$src" "$c" >/dev/null 2>&1 || return 1
  for s in develop main master; do git --git-dir="$c/.git" worktree add -q "$c/$s" "$s" >/dev/null 2>&1 || return 1; done
  (cd "$c" && pwd -P)
}
w9_intact() { # w9_intact <conteneur> <branche> [<dossier>] : le dossier (défaut : la branche) et la branche existent encore
  [ -d "$1/${3:-$2}" ] && git --git-dir="$1/.git" show-ref --verify --quiet "refs/heads/$2"
}
w9c="$(w9_conteneur)" || ko "ca12_conteneur bare jetable" "création impossible"
w9_protegee="Branche protégée dans l'en-tête de l'issue %s (champ « branche ») : rien n'est supprimé, même avec --force."
# CA-12, CS-04 : main, master, develop refusés (même avec --force), code 1, rien supprimé, message exact sans le champ branche:.
for w9 in "001-20 develop main" "001-21 main develop" "001-22 master develop"; do
  read -r w9id w9b w9depuis <<<"$w9"
  for w9opt in "--branche" "--branche --force"; do
    verifier_exact "ca12_nettoyer $w9id $w9opt (branche: $w9b) : code 1, message exact sans le champ branche:" 1 "$(printf "$w9_protegee" "$w9id")" sh -c 'cd "$1" && shift && scripts/worktree-issue.sh "$@"' _ "$w9c/$w9depuis" nettoyer "$w9id" $w9opt
    verifier "cs04_nettoyer $w9id $w9opt (branche: $w9b) : ni le dossier ni la branche ne sont supprimés" 0 "" w9_intact "$w9c" "$w9b"
  done
done
# CS-04 : la casse ne contourne pas la protection (sur macOS, le dossier « Develop » est celui de develop) : code 1, message exact, rien supprimé.
for w9 in "001-23 Develop develop main" "001-24 MAIN main develop"; do
  read -r w9id w9b w9vraie w9depuis <<<"$w9"
  verifier_exact "cs04_nettoyer $w9id --branche --force (branche: $w9b) : protégée sans tenir compte de la casse, code 1, message exact" 1 "$(printf "$w9_protegee" "$w9id")" sh -c 'cd "$1" && shift && scripts/worktree-issue.sh "$@"' _ "$w9c/$w9depuis" nettoyer "$w9id" --branche --force
  verifier "cs04_nettoyer $w9id --branche --force (branche: $w9b) : ni le dossier ni la branche $w9vraie ne sont supprimés" 0 "" w9_intact "$w9c" "$w9vraie"
done
# CS-04 : dossier cible dont la branche active est protégée (master extrait aussi dans le dossier de l'issue 001-25) : refusé, même avec --force.
git --git-dir="$w9c/.git" worktree add -q -f "$w9c/feat-garde" master >/dev/null 2>&1
verifier_exact "cs04_nettoyer 001-25 --branche --force (dossier cible sur master) : code 1, message exact" 1 "Le dossier $w9c/feat-garde est sur une branche protégée : rien n'est supprimé, même avec --force." sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-25 --branche --force' _ "$w9c/develop"
verifier "cs04_nettoyer 001-25 --branche --force (dossier cible sur master) : ni le dossier ni master ne sont supprimés" 0 "" w9_intact "$w9c" master feat-garde
git --git-dir="$w9c/.git" worktree remove -f "$w9c/feat-garde" >/dev/null 2>&1
# CA-12 : branche d'issue fusionnée dans develop : dossier et branche supprimés (git branch -d), code 0.
(cd "$w9c/develop" && scripts/worktree-issue.sh creer 001-01 >/dev/null 2>&1 && gw -C "$w9c/feat-001-01-x" commit -q --allow-empty -m travail && gw merge -q --no-ff -m m feat/001-01-x)
verifier "ca12_nettoyer 001-01 --branche (fusionnée dans develop) : code 0" 0 "^supprimé : " sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-01 --branche' _ "$w9c/develop"
verifier "ca12_nettoyer 001-01 --branche (fusionnée) : dossier et branche supprimés" 0 "" test ! -e "$w9c/feat-001-01-x" -a -z "$(git --git-dir="$w9c/.git" branch --list feat/001-01-x)"
# CA-12, CS-04 : branche non fusionnée : code 1, message inchangé, rien supprimé.
(cd "$w9c/develop" && scripts/worktree-issue.sh creer 001-02 >/dev/null 2>&1 && gw -C "$w9c/feat-001-02-x" commit -q --allow-empty -m travail)
verifier_exact "ca12_nettoyer 001-02 --branche (non fusionnée) : code 1, message inchangé" 1 "La branche feat/001-02-x n'est pas fusionnée dans develop : rien n'est supprimé (--force pour passer outre)." sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-02 --branche' _ "$w9c/develop"
verifier "cs04_nettoyer 001-02 --branche (non fusionnée) : ni le dossier ni la branche ne sont supprimés" 0 "" w9_intact "$w9c" feat/001-02-x feat-001-02-x
# CS-04 : lancé depuis le dossier de l'issue (la branche du dossier courant) : code 1, rien supprimé, même avec --force.
(cd "$w9c/develop" && scripts/worktree-issue.sh creer 001-03 >/dev/null 2>&1 && gw -C "$w9c/feat-001-03-x" commit -q --allow-empty -m travail && gw merge -q --no-ff -m m feat/001-03-x)
for w9opt in "--branche" "--branche --force"; do
  verifier_exact "cs04_nettoyer 001-03 $w9opt lancé depuis le dossier de l'issue : code 1, message exact" 1 "Lancé depuis le dossier de l'issue 001-03 : rien n'est supprimé ; relancez-le depuis un autre dossier." sh -c 'cd "$1" && shift && scripts/worktree-issue.sh "$@"' _ "$w9c/feat-001-03-x" nettoyer 001-03 $w9opt
  verifier "cs04_nettoyer 001-03 $w9opt depuis le dossier de l'issue : ni le dossier ni la branche ne sont supprimés" 0 "" test -d "$w9c/feat-001-03-x" -a -n "$(git --git-dir="$w9c/.git" branch --list feat/001-03-x)"
done
verifier "cs04_nettoyer 001-03 --branche relancé depuis un autre dossier : supprimé" 0 "^supprimé : " sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-03 --branche' _ "$w9c/develop"
# CA-12 : les autres cas existants gardent leur sortie (dossier sorti de sa branche, --force).
(cd "$w9c/develop" && scripts/worktree-issue.sh creer 001-04 >/dev/null 2>&1 && git -C "$w9c/feat-001-04-x" checkout -q --detach && gw merge -q --no-ff -m m feat/001-04-x)
verifier_exact "ca12_nettoyer 001-04 (dossier sorti de sa branche) : sortie inchangée" 1 "Le dossier $w9c/feat-001-04-x n'est pas sur la branche feat/001-04-x (détaché) : ses commits seraient perdus, rien n'est supprimé (--force pour passer outre)." sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-04' _ "$w9c/develop"
verifier_exact "ca12_nettoyer 001-04 --force (dossier sorti de sa branche) : sortie inchangée" 0 "supprimé : $w9c/feat-001-04-x" sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-04 --force' _ "$w9c/develop"
# CS-04 : dossier cible qui est un lien symbolique vers le dossier de develop : refusé même avec --force (depuis le PRD 027, tout lien symbolique cible est refusé avant la garde par inode).
w9_issue "$w9c/main" 001-26 feat/lien; ln -s "$w9c/develop" "$w9c/feat-lien"
verifier_exact "cs04_nettoyer 001-26 --branche --force (dossier cible = lien symbolique vers develop) : code 1, message exact" 1 "Le dossier cible de l'issue 001-26 est un lien symbolique : rien n'est créé ni supprimé." sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-26 --branche --force' _ "$w9c/main"
verifier "cs04_nettoyer 001-26 --branche --force (lien vers develop) : le lien, le dossier develop et la branche develop sont intacts" 0 "" test -L "$w9c/feat-lien" -a -d "$w9c/develop/docs" -a -n "$(git --git-dir="$w9c/.git" branch --list develop)"
rm -f "$w9c/feat-lien"
# CS-04 (constat 8) : dossier cible dont la branche active est un nom hors ASCII (alias possible de master sous APFS, worktree fait à la main) : refusé, même avec --force.
w9_issue "$w9c/main" 001-39 feat/alias; git --git-dir="$w9c/.git" worktree add -q --detach "$w9c/feat-alias" develop >/dev/null 2>&1 && git -C "$w9c/feat-alias" symbolic-ref HEAD refs/heads/maſter
verifier_exact "cs04_nettoyer 001-39 --branche --force (dossier cible sur la branche maſter, hors ASCII) : code 1, message exact" 1 "Le dossier $w9c/feat-alias est sur une branche protégée : rien n'est supprimé, même avec --force." sh -c 'cd "$1" && scripts/worktree-issue.sh nettoyer 001-39 --branche --force' _ "$w9c/main"
verifier "cs04_nettoyer 001-39 --branche --force (dossier cible sur maſter) : le dossier est intact" 0 "" test -d "$w9c/feat-alias/docs"
git --git-dir="$w9c/.git" worktree remove -f "$w9c/feat-alias" >/dev/null 2>&1
# CS-04 : nom hors ASCII que le système de fichiers peut confondre avec master (APFS : « ſ » U+017F, ligature « ﬆ » U+FB06) : refusé, même avec --force.
# master sans worktree et en référence non compactée (fichier refs/heads/master) : sous APFS, git branch -d maſter supprimerait ce fichier.
git --git-dir="$w9c/.git" worktree remove -f "$w9c/master" >/dev/null 2>&1
w9_master="$(git --git-dir="$w9c/.git" rev-parse develop)"; git --git-dir="$w9c/.git" update-ref refs/heads/master "$w9_master"
verifier "cs04_préalable : master est une référence non compactée, sans worktree" 0 "" test -f "$w9c/.git/refs/heads/master" -a ! -e "$w9c/master"
w9_hors_ascii="Branche hors ASCII (lettres, chiffres, « . », « _ », « / », « - ») dans l'en-tête de l'issue %s (champ « branche ») : elle pourrait désigner main, master ou develop sur ce système de fichiers ; rien n'est supprimé, même avec --force."
w9n=26
for w9b in 'maſter' 'maﬆer' 'MAſTER'; do
  w9n=$((w9n + 1)); w9_issue "$w9c/develop" "001-$w9n" "$w9b"
  for w9opt in "--branche" "--branche --force"; do
    git --git-dir="$w9c/.git" update-ref refs/heads/master "$w9_master" # chaque cas part de la même référence master, même si un cas précédent l'a supprimée
    verifier_exact "cs04_nettoyer 001-$w9n $w9opt (branche: $w9b, hors ASCII) : code 1, message exact sans le champ branche:" 1 "$(printf "$w9_hors_ascii" "001-$w9n")" sh -c 'cd "$1" && shift && scripts/worktree-issue.sh "$@"' _ "$w9c/develop" nettoyer "001-$w9n" $w9opt
    verifier "cs04_nettoyer 001-$w9n $w9opt (branche: $w9b) : la référence master est intacte (même commit)" 0 "" test "$(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/master)" = "$w9_master"
  done
done
# CA-12 : l'en-tête du script reflète RG-14.
w9_entete="$(lire_depot "$depot" factory/scripts/worktree-issue.sh | awk 'NR > 1 && /^#/ { print; next } NR > 1 { exit }')"
verifier "ca12_en-tête de worktree-issue.sh : nettoyer se lance par l'utilisateur, ou par la session quand NETTOYAGE_APRES_FUSION=oui" 0 "" contient "$w9_entete" 'par l'"'"'utilisateur, ou par la session quand `NETTOYAGE_APRES_FUSION=oui`'
verifier "ca12_en-tête de worktree-issue.sh : nettoyer refuse main, master et develop, même avec --force" 0 "" contient "$w9_entete" 'refuse toujours `main`, `master` et `develop`, même avec --force'
verifier "ca12_en-tête de worktree-issue.sh : nettoyer refuse d'être lancé depuis le dossier de l'issue" 0 "" contient "$w9_entete" "refuse d'être lancé depuis le dossier de l'issue"
verifier "ca12_en-tête de worktree-issue.sh : plus de « À lancer par l'utilisateur après sa fusion »" 1 "" contient "$w9_entete" "À lancer par l'utilisateur après sa fusion"

# Règles à clé (3, 4, 5) dans la skill deliver : chaque consigne est ancrée par sa formulation exacte.
w9_bloc() { # w9_bloc <texte> <début de ligne, « - » de puce exclu> : la ligne et ses lignes de suite (jusqu'à une ligne vide, un titre, un paragraphe ou une puce en gras)
  awk -v t="$2" 'p && (/^$/ || /^## / || /^\*\*/ || /^- \*\*/) { exit } !p { l = $0; sub(/^- /, "", l); if (index(l, t) == 1) p = 1 } p' <<<"$1"
}
w9_regle3="$(w9_bloc "$(o9_section "$o9_deliver" '## Contrôle des statuts')" '**Règle 3 : clôture des besoins après fusion**')"
# CA-10 : règle 3 (clé BESOIN_FAIT_AUTO), écrite une seule fois, rendue conditionnelle.
for w9m in "après chaque fusion (demandée par l'utilisateur ou faite sous D-86), lance \`scripts/statuts.sh\`" 'clé `BESOIN_FAIT_AUTO`' 'en retard : toutes les issues sont Fait et fusionnées dans develop (attendu : Fait)' \
  'est clos dans `backlog.md` selon la table, sur une branche `docs/…`, seulement si `scripts/config-factory.sh --besoin-fait-auto` rend `oui`' 'la session fusionne cette branche dès sa relecture (D-86)' \
  "Avec \`non\`, ou sur le code 64, tu ne le clos pas et tu proposes la clôture à l'utilisateur."; do
  verifier "ca10_skill deliver, règle 3 : « $w9m »" 0 "" contient "$w9_regle3" "$w9m"
done
verifier "ca10_skill deliver : la clôture du besoin après fusion n'est écrite qu'une fois (règle 3)" 0 "" test "$(grep -cF 'en retard : toutes les issues sont Fait et fusionnées dans develop' <<<"$o9_deliver")" = 1
verifier "ca10_AGENTS.md : la phrase de l'étape 6 n'apparaît qu'une fois" 0 "" test "$(grep -cF 'en retard : toutes les issues sont Fait et fusionnées dans develop' <<<"$o9_agents")" = 1
# CS-02 : lecture des trois clés, échec sûr (non ou code 64 : action non faite, jamais lue comme oui, livraison poursuivie).
w9_cles="$(o9_section "$o9_deliver" '## Après une fusion demandée : règles à clé (3, 4 et 5)')"
for w9m in "Lis la clé au moment où la règle s'applique, jamais au démarrage pour toutes" \
  '`scripts/config-factory.sh --besoin-fait-auto` (règle 3), `--nettoyage-apres-fusion` (règle 4), `--demarrage-auto` (règle 5)' \
  "\`non\` : tu ne fais pas l'action et tu proposes à l'utilisateur ce que tu aurais fait" \
  "code 64 : tu ne fais pas l'action ; tu dis à l'utilisateur la clé à corriger et le fichier où la régler (\`.factory.conf\`, \`.factory.local.conf\` ou \`FACTORY_<CLÉ>\`), sans recopier la valeur, puis tu poursuis la livraison sans l'arrêter" \
  'Une valeur invalide n'"'"'est jamais lue comme `oui`.' "Seul \`oui\` fait l'action."; do
  verifier "cs02_skill deliver, lecture des clés : « $w9m »" 0 "" contient "$w9_cles" "$w9m"
done
verifier "cs02_skill deliver, règle 3 : non ou code 64, pas de clôture" 0 "" contient "$w9_regle3" 'ou sur le code 64, tu ne le clos pas'
# CA-11, CS-04 : règle 4 (clé NETTOYAGE_APRES_FUSION) : nettoyage des seules branches d'issues fusionnées, jamais forcé.
w9_regle4="$(w9_bloc "$w9_cles" '**Règle 4 : nettoyage (clé `NETTOYAGE_APRES_FUSION`)**')"
for w9m in 'Avec `oui`, après une fusion demandée et vérifiée (`git merge-base --is-ancestor <branche> develop` réussit), lance `scripts/worktree-issue.sh nettoyer <issue> --branche` depuis un autre dossier que celui de l'"'"'issue' \
  'Un refus du script (branche non fusionnée, branche protégée, dossier sorti de sa branche, fichiers ignorés à protéger, dossier de l'"'"'issue) est remonté à l'"'"'utilisateur avec son message, sans le contourner.' \
  'Portée : les branches d'"'"'issues seulement ; les autres branches fusionnées (`docs/…`, `fix/…`) sont listées à l'"'"'utilisateur, non supprimées.' \
  'Avec `non` ou code 64 : tu ne nettoies pas ; tu proposes le nettoyage à l'"'"'utilisateur (la commande ci-dessus).'; do
  verifier "ca11_skill deliver, règle 4 : « $w9m »" 0 "" contient "$w9_regle4" "$w9m"
done
for w9m in 'N'"'"'utilise jamais `--force`, `git branch -D`, `git worktree remove --force` ni `git clean` pour le nettoyage' \
  'ne touche jamais `main`, `master`, `develop`, la branche du dossier courant ni une branche non fusionnée' \
  '`.claude/settings.json` (règle de refus de `git branch -D`) reste inchangé'; do
  verifier "cs04_skill deliver, règle 4 : « $w9m »" 0 "" contient "$w9_regle4" "$w9m"
done
verifier "ca11_skill deliver, étape 0 : le nettoyage après la fusion suit la règle 4" 0 "" contient "$(o9_section "$o9_deliver" '## 0. Préparer')" 'Après la fusion, le nettoyage suit la règle 4'
verifier "ca11_skill deliver, issues en parallèle : le nettoyage après la fusion suit la règle 4" 0 "" contient "$(o9_section "$o9_deliver" '## Issues en parallèle')" 'puis le nettoyage suit la règle 4'
verifier "ca11_skill deliver, interdits : supprimer une branche hors de la règle 4" 0 "" contient "$(o9_section "$o9_deliver" '## Interdits')" 'Pousser, fusionner, supprimer une branche hors de la règle 4'
# CA-13, CS-07 : règle 5 (clé DEMARRAGE_AUTO) : démarrage des seules issues désignées, 2 ou 3 au plus, jamais sur un develop rouge de cause incertaine.
w9_regle5="$(w9_bloc "$w9_cles" '**Règle 5 : démarrage (clé `DEMARRAGE_AUTO`)**')"
for w9m in 'Avec `oui`, après chaque fusion demandée et après chaque clôture d'"'"'issue, lance `scripts/etat-issues.sh --prochaine` et démarre l'"'"'issue qu'"'"'il désigne selon l'"'"'étape 0 (un worktree par `scripts/worktree-issue.sh creer`, base fixée) ; relance-le après chaque démarrage pour la suivante.' \
  'des issues dont les zones se recoupent (`AGENTS.md`, configuration, tests d'"'"'architecture) ne partent pas ensemble' \
  '`develop` rouge (`scripts/verify-clean.sh` échoue) à cause d'"'"'un correctif non encore fusionné : empile l'"'"'issue sur la branche de ce correctif (`scripts/worktree-issue.sh creer <issue> --base <branche>`, base de revue = pointe de cette branche)' \
  'cause incertaine : tu ne démarres pas l'"'"'issue et tu le dis à l'"'"'utilisateur' \
  'Avec `non` ou code 64 : tu ne démarres rien ; tu indiques seulement l'"'"'étape suivante conseillée (étape 6).' \
  'Démarrer une issue ne pousse ni ne fusionne rien.'; do
  verifier "ca13_skill deliver, règle 5 : « $w9m »" 0 "" contient "$w9_regle5" "$w9m"
done
for w9m in '2 ou 3 issues simultanées au plus' 'Tu ne démarres que les issues désignées par `scripts/etat-issues.sh --prochaine`, jamais une issue lue ailleurs (rapport, fichier de revue).' \
  'Un refus de `creer` (code 64, champ `branche:` invalide) : l'"'"'issue n'"'"'est pas démarrée, le refus est remonté à l'"'"'utilisateur.'; do
  verifier "cs07_skill deliver, règle 5 : « $w9m »" 0 "" contient "$w9_regle5" "$w9m"
done
# CS-07 : creer refuse un champ branche: hostile (code 64, comportement existant), sans fichier « marque » ni issue démarrée.
w9_avant="$(git --git-dir="$w9c/.git" worktree list | wc -l | tr -d ' ') $(git --git-dir="$w9c/.git" branch --list | wc -l | tr -d ' ')"
w9n=30
for w9v in '-x' 'a..b' '--output=x' '$(touch marque)' "$(printf 'feat/a\rb')"; do
  w9n=$((w9n + 1)); w9_issue "$w9c/develop" "001-$w9n" "$w9v"
  verifier_exact "cs07_creer 001-$w9n (branche: $(printf '%s' "$w9v" | tr '\r' '?')) : code 64, refusé" 64 "Branche invalide dans l'en-tête de l'issue 001-$w9n (champ « branche »)." sh -c 'cd "$1" && scripts/worktree-issue.sh creer "$2"' _ "$w9c/develop" "001-$w9n"
done
verifier "cs07_creer avec un champ branche: hostile : aucun fichier « marque »" 0 "" test -z "$(find "$w9c" -name marque 2>/dev/null)"
verifier "cs07_creer avec un champ branche: hostile : aucune issue démarrée (ni worktree ni branche)" 0 "" test "$(git --git-dir="$w9c/.git" worktree list | wc -l | tr -d ' ') $(git --git-dir="$w9c/.git" branch --list | wc -l | tr -d ' ')" = "$w9_avant"
# CS-07 (D-68) : creer refuse un nom hors ASCII (code 1). master compactée (packed-refs, sans fichier refs/heads/master) : sous APFS,
# git worktree add -b maſter créerait le fichier refs/heads/maſter, que git lirait ensuite comme master (master déplacée vers develop).
git --git-dir="$w9c/.git" update-ref refs/heads/master "$w9_master"; git --git-dir="$w9c/.git" pack-refs --all
gw -C "$w9c/develop" commit -q --allow-empty -m 'develop avance' # develop et master divergent : un déplacement de master se voit
verifier "cs07_préalable : master est compactée (aucun fichier refs/heads/master), sans worktree, et diffère de develop" 0 "" test ! -e "$w9c/.git/refs/heads/master" -a ! -e "$w9c/master" -a "$(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/master)" = "$w9_master" -a "$(git --git-dir="$w9c/.git" rev-parse develop)" != "$w9_master"
w9_creer_hors_ascii="Branche hors ASCII (lettres, chiffres, « . », « _ », « / », « - ») dans l'en-tête de l'issue %s (champ « branche ») : elle pourrait désigner main, master ou develop sur ce système de fichiers ; rien n'est créé ni déplacé."
w9n=35
for w9b in 'maſter' 'maﬆer' 'feat/café'; do
  w9n=$((w9n + 1)); w9_issue "$w9c/develop" "001-$w9n" "$w9b"
  verifier_exact "cs07_creer 001-$w9n (branche: $w9b, hors ASCII) : code 1, message exact sans le champ branche:" 1 "$(printf "$w9_creer_hors_ascii" "001-$w9n")" sh -c 'cd "$1" && scripts/worktree-issue.sh creer "$2"' _ "$w9c/develop" "001-$w9n"
  verifier "cs07_creer 001-$w9n (branche: $w9b) : la branche master garde son commit" 0 "" test "$(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/master)" = "$w9_master"
  verifier "cs07_creer 001-$w9n (branche: $w9b) : aucune issue démarrée (ni worktree ni branche)" 0 "" test "$(git --git-dir="$w9c/.git" worktree list | wc -l | tr -d ' ') $(git --git-dir="$w9c/.git" branch --list | wc -l | tr -d ' ')" = "$w9_avant"
done
# CS-07 (D-72) : creer refuse une branche protégée quelle que soit la casse (code 1). main et master compactées : sous APFS,
# git worktree add -b MASTER (ou Main) créerait refs/heads/MASTER, que git lirait ensuite comme master (master déplacée vers develop).
rm -rf "$w9c/main"; git --git-dir="$w9c/.git" worktree prune # main sans worktree, comme master : seule la référence compactée reste
git --git-dir="$w9c/.git" update-ref refs/heads/main "$w9_master"; git --git-dir="$w9c/.git" pack-refs --all
w9_develop="$(git --git-dir="$w9c/.git" rev-parse develop)"
w9_avant="$(git --git-dir="$w9c/.git" worktree list | wc -l | tr -d ' ') $(git --git-dir="$w9c/.git" branch --list | wc -l | tr -d ' ')"
verifier "cs07_préalable : main et master sont compactées (aucun fichier refs/heads/main ni master), sans worktree, et diffèrent de develop" 0 "" test ! -e "$w9c/.git/refs/heads/master" -a ! -e "$w9c/.git/refs/heads/main" -a ! -e "$w9c/main" -a "$(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/main)" = "$w9_master" -a "$w9_develop" != "$w9_master"
w9_creer_protegee="Branche protégée dans l'en-tête de l'issue %s (champ « branche ») : rien n'est créé ni déplacé."
w9n=40
for w9b in 'MASTER' 'Main' 'develop' 'DEVELOP' 'main' 'master'; do
  w9n=$((w9n + 1)); w9_issue "$w9c/develop" "001-$w9n" "$w9b"
  verifier_exact "cs07_creer 001-$w9n (branche: $w9b, protégée) : code 1, message exact sans le champ branche:" 1 "$(printf "$w9_creer_protegee" "001-$w9n")" sh -c 'cd "$1" && scripts/worktree-issue.sh creer "$2"' _ "$w9c/develop" "001-$w9n"
  verifier "cs07_creer 001-$w9n (branche: $w9b) : main, master et develop gardent leur commit" 0 "" test "$(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/main) $(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/master) $(git --git-dir="$w9c/.git" rev-parse -q --verify refs/heads/develop)" = "$w9_master $w9_master $w9_develop"
  verifier "cs07_creer 001-$w9n (branche: $w9b) : aucune issue démarrée (ni worktree ni branche)" 0 "" test "$(git --git-dir="$w9c/.git" worktree list | wc -l | tr -d ' ') $(git --git-dir="$w9c/.git" branch --list | wc -l | tr -d ' ')" = "$w9_avant"
done
# PRD 027, issue 027-01 : creer et nettoyer ne touchent que la branche que l'issue nomme exactement (casse, préfixes, lien symbolique, détaché).
x27_etat() { # x27_etat <conteneur> : références, worktrees, contenu et nombre d'entrées du conteneur, avant / après un refus
  git --git-dir="$1/.git" for-each-ref; git --git-dir="$1/.git" worktree list --porcelain
  (cd "$1" && ls -A && find . -path ./.git -prune -o -print | LC_ALL=C sort | wc -l && cat cible-fichier 2>/dev/null)
}
x27_res() { # x27_res <dossier de lancement> <arguments> : « code sortie » (stdout et stderr mêlés)
  local d="$1" r; shift; r="$(cd "$d" && scripts/worktree-issue.sh "$@" 2>&1)"; printf '%s %s' "$?" "$r"
}
x27_commit() { # x27_commit <conteneur> <branche> : crée la branche sur un commit absent de develop
  garde_git x27_commit --git-dir="$1/.git" || return $?
  local t; t="$(gw --git-dir="$1/.git" commit-tree -m x -p develop "develop^{tree}")" && git --git-dir="$1/.git" update-ref "refs/heads/$2" "$t"
}
x27_sha() { git --git-dir="$1/.git" rev-parse -q --verify "refs/heads/$2"; }
x27_casse="Branche de l'en-tête de l'issue %s : une branche existante n'en diffère que par la casse ; rien n'est créé ni déplacé."
x27_casse_n="Branche de l'en-tête de l'issue %s : seule une branche qui n'en diffère que par la casse existe ; rien n'est supprimé, même avec --force."
x27_invalide="Branche invalide dans l'en-tête de l'issue %s (champ « branche »)."
x27_lien="Le dossier cible de l'issue %s est un lien symbolique : rien n'est créé ni supprimé."
x27_detache="Le dossier de l'issue %s est un worktree détaché dont le chemin réel n'est pas celui attendu : rien n'est supprimé, même avec --force."
x27c="$(w9_conteneur)" || ko "ca01_conteneur bare jetable" "création impossible"
x27d="$x27c/develop"
# CA-01 : variante de casse de la branche de l'issue : creer refuse (code 1), rien n'est créé ni déplacé.
x27_commit "$x27c" feat/y; x27_y="$(x27_sha "$x27c" feat/y)"
x27n=0
for x27b in 'FEAT/y' 'feat/Y' 'Feat/y'; do
  x27n=$((x27n + 1)); x27i="002-0$x27n"; w9_issue "$x27d" "$x27i" "$x27b"; x27_av="$(x27_etat "$x27c")"
  verifier "ca01_creer $x27i (branche: $x27b, feat/y existe) : code 1, message exact sans le champ branche:" 0 "" test "$(x27_res "$x27d" creer "$x27i")" = "1 $(printf "$x27_casse" "$x27i")"
  verifier "ca01_creer $x27i (branche: $x27b) : aucun dossier ni branche créé, feat/y au même commit" 0 "" test "$(x27_etat "$x27c")" = "$x27_av" -a "$(x27_sha "$x27c" feat/y)" = "$x27_y"
done
git --git-dir="$x27c/.git" pack-refs --all; w9_issue "$x27d" 002-04 'FEAT/y'; x27_av="$(x27_etat "$x27c")"
verifier "ca01_creer 002-04 (branche: FEAT/y, feat/y compactée) : code 1, message exact" 0 "" test "$(x27_res "$x27d" creer 002-04)" = "1 $(printf "$x27_casse" 002-04)"
verifier "ca01_creer 002-04 (feat/y compactée) : rien créé, feat/y au même commit" 0 "" test "$(x27_etat "$x27c")" = "$x27_av" -a "$(x27_sha "$x27c" feat/y)" = "$x27_y"
w9_issue "$x27d" 002-05 'feat/y'
verifier "ca01_creer 002-05 (branche exacte feat/y existante) : « existe déjà » inchangé, code 1" 0 "" test "$(x27_res "$x27d" creer 002-05)" = "1 La branche feat/y existe déjà : reprenez-la (git worktree add <dossier> feat/y) ou supprimez-la."
w9_issue "$x27d" 002-06 'feat/n'
verifier "ca01_creer 002-06 (aucune variante) : la création réussit comme avant" 0 "" test "$(x27_res "$x27d" creer 002-06 | head -c1)" = "0" -a -d "$x27c/feat-n" -a -n "$(x27_sha "$x27c" feat/n)"
# CA-02 : nettoyer refuse quand seule une variante de casse existe, avec ou sans --force, avec ou sans --branche.
x27_commit "$x27c" feat/z; x27_z="$(x27_sha "$x27c" feat/z)"; mkdir "$x27c/feat-z" "$x27c/FEAT-z"; w9_issue "$x27d" 002-10 'FEAT/z'
for x27o in "" "--force" "--branche" "--branche --force"; do
  x27_av="$(x27_etat "$x27c")"
  verifier "ca02_nettoyer 002-10 $x27o (branche: FEAT/z, seule feat/z existe) : code 1, message exact" 0 "" test "$(x27_res "$x27d" nettoyer 002-10 $x27o)" = "1 $(printf "$x27_casse_n" 002-10)"
  verifier "ca02_nettoyer 002-10 $x27o : feat/z au même commit, aucun dossier supprimé" 0 "" test "$(x27_etat "$x27c")" = "$x27_av" -a "$(x27_sha "$x27c" feat/z)" = "$x27_z" -a -d "$x27c/feat-z"
done
w9_issue "$x27d" 002-11 'feat/m'; (cd "$x27d" && scripts/worktree-issue.sh creer 002-11 >/dev/null 2>&1 && gw -C "$x27c/feat-m" commit -q --allow-empty -m travail && gw merge -q --no-ff -m m feat/m)
verifier "ca02_nettoyer 002-11 --branche (branche exacte fusionnée) : supprimée comme avant" 0 "" test "$(x27_res "$x27d" nettoyer 002-11 --branche | head -c1)" = "0" -a ! -e "$x27c/feat-m" -a -z "$(x27_sha "$x27c" feat/m)"
w9_issue "$x27d" 002-12 'feat/u'; (cd "$x27d" && scripts/worktree-issue.sh creer 002-12 >/dev/null 2>&1 && gw -C "$x27c/feat-u" commit -q --allow-empty -m travail)
verifier "ca02_nettoyer 002-12 --branche (branche exacte non fusionnée) : refus actuel inchangé" 0 "" test "$(x27_res "$x27d" nettoyer 002-12 --branche)" = "1 La branche feat/u n'est pas fusionnée dans develop : rien n'est supprimé (--force pour passer outre)." -a -d "$x27c/feat-u"
# CA-03 : premier composant refs ou heads (casse ignorée) = nom invalide, code 64 ; refs ou heads ailleurs dans le nom : accepté.
x27n=20
for x27b in 'refs/heads/main' 'refs/x' 'heads/x' 'REFS/heads/x' 'Heads/x' 'refs'; do
  x27n=$((x27n + 1)); x27i="002-$x27n"; w9_issue "$x27d" "$x27i" "$x27b"; x27_av="$(x27_etat "$x27c")"
  verifier "ca03_creer $x27i (branche: $x27b) : code 64, message de branche invalide" 0 "" test "$(x27_res "$x27d" creer "$x27i")" = "64 $(printf "$x27_invalide" "$x27i")"
  verifier "ca03_nettoyer $x27i --force --branche (branche: $x27b) : code 64, message de branche invalide" 0 "" test "$(x27_res "$x27d" nettoyer "$x27i" --force --branche)" = "64 $(printf "$x27_invalide" "$x27i")"
  verifier "ca03_$x27i (branche: $x27b) : rien créé ni supprimé" 0 "" test "$(x27_etat "$x27c")" = "$x27_av"
done
x27n=30
for x27b in 'feat/refs/x' 'refsx/y' 'headsup/z'; do
  x27n=$((x27n + 1)); x27i="002-$x27n"; w9_issue "$x27d" "$x27i" "$x27b"
  verifier "ca03_creer $x27i (branche: $x27b) : champ accepté, création réussie" 0 "" test "$(x27_res "$x27d" creer "$x27i" | head -c1)" = "0" -a -n "$(x27_sha "$x27c" "$x27b")"
done
# CA-04 : dossier cible lien symbolique (vers un dossier, un fichier, un autre worktree, ou pendant) : creer et nettoyer refusent, même avec --force.
mkdir "$x27c/cible-dir"; printf 'contenu\n' > "$x27c/cible-dir/f"; printf 'fichier\n' > "$x27c/cible-fichier"
w9_issue "$x27d" 002-40 'feat/lk'; w9_issue "$x27d" 002-41 'feat/lk2'; x27_commit "$x27c" feat/lk2; git --git-dir="$x27c/.git" worktree add -q "$x27c/feat-autre" feat/lk2 --detach 2>/dev/null
for x27t in cible-dir cible-fichier feat-autre introuvable; do
  /bin/rm -f "$x27c/feat-lk" "$x27c/feat-lk2"; ln -s "$x27c/$x27t" "$x27c/feat-lk"; ln -s "$x27c/$x27t" "$x27c/feat-lk2"; x27_av="$(x27_etat "$x27c")"
  for x27o in "--force" "--branche --force"; do
    verifier "ca04_nettoyer 002-41 $x27o (lien symbolique vers $x27t) : code 1, message de lien symbolique exact" 0 "" test "$(x27_res "$x27d" nettoyer 002-41 $x27o)" = "1 $(printf "$x27_lien" 002-41)"
  done
  verifier "ca04_creer 002-40 (lien symbolique vers $x27t) : code 1, message de lien symbolique exact" 0 "" test "$(x27_res "$x27d" creer 002-40)" = "1 $(printf "$x27_lien" 002-40)"
  verifier "ca04_liens vers $x27t : liens, cibles et branches inchangés (contenu, nombre d'entrées)" 0 "" test "$(x27_etat "$x27c")" = "$x27_av" -a -L "$x27c/feat-lk" -a -L "$x27c/feat-lk2" -a -n "$(x27_sha "$x27c" feat/lk2)" -a -z "$(x27_sha "$x27c" feat/lk)"
done
/bin/rm -f "$x27c/feat-lk" "$x27c/feat-lk2"
# CA-05 : worktree détaché enregistré par Git sous un chemin passant par un lien symbolique du conteneur : nettoyer --force refuse.
x27_enregistrer() { printf '%s\n' "$2/.git" > "$1/.git/worktrees/$3/gitdir"; } # x27_enregistrer <conteneur> <chemin enregistré> <nom du worktree>
ln -s "$x27c" "$(dirname "$x27c")/lnkc"; x27l="$(dirname "$x27c")/lnkc"
w9_issue "$x27d" 002-50 'feat/dt'; x27_commit "$x27c" feat/dt; git --git-dir="$x27c/.git" worktree add -q --detach "$x27c/feat-dt" develop; x27_enregistrer "$x27c" "$x27l/feat-dt" feat-dt
x27_av="$(x27_etat "$x27c")"
verifier "ca05_préalable : Git enregistre le chemin passant par le lien symbolique" 0 "" test -n "$(git --git-dir="$x27c/.git" worktree list --porcelain | grep -Fx "worktree $x27l/feat-dt")"
verifier "ca05_nettoyer 002-50 --force (détaché, chemin enregistré par un lien) : code 1, message exact" 0 "" test "$(x27_res "$x27d" nettoyer 002-50 --force)" = "1 $(printf "$x27_detache" 002-50)"
verifier "ca05_nettoyer 002-50 --force --branche : rien supprimé (dossier, référence, worktree)" 0 "" test "$(x27_res "$x27d" nettoyer 002-50 --force --branche)" = "1 $(printf "$x27_detache" 002-50)" -a "$(x27_etat "$x27c")" = "$x27_av" -a -d "$x27c/feat-dt"
w9_issue "$x27d" 002-51 'feat/dt2'; git --git-dir="$x27c/.git" branch feat/dt2 develop; git --git-dir="$x27c/.git" worktree add -q --detach "$x27c/feat-dt2" develop
verifier "ca05_nettoyer 002-51 (détaché au chemin attendu, sans --force) : refus actuel « pas sur la branche » inchangé" 0 "" test "$(x27_res "$x27d" nettoyer 002-51)" = "1 Le dossier $x27c/feat-dt2 n'est pas sur la branche feat/dt2 (détaché) : ses commits seraient perdus, rien n'est supprimé (--force pour passer outre)."
verifier "ca05_nettoyer 002-51 --force (détaché au chemin attendu) : supprimé comme avant" 0 "" test "$(x27_res "$x27d" nettoyer 002-51 --force)" = "0 supprimé : $x27c/feat-dt2" -a ! -e "$x27c/feat-dt2"
# CS-01 : le nom n'est jamais un motif, une option ni une commande ; comparaison littérale.
x27_commit "$x27c" 'feat/a.b'; x27_commit "$x27c" 'feat/$(touch-pwned)'; x27_commit "$x27c" 'feat/x{1}'; x27_commit "$x27c" 'feat/ÿ'
x27_ab="$(x27_sha "$x27c" feat/a.b)"; w9_issue "$x27d" 002-60 'feat/axb'; w9_issue "$x27d" 002-61 'FEAT/A.B'; w9_issue "$x27d" 002-62 'feat/$(touch pwned)'; w9_issue "$x27d" 002-63 'feat/$(touch-pwned)'
verifier "cs01_creer 002-60 (feat/axb, feat/a.b existe) : pas confondu avec feat/a.b (littéral), création réussie" 0 "" test "$(x27_res "$x27d" creer 002-60 | head -c1)" = "0" -a -n "$(x27_sha "$x27c" feat/axb)" -a -d "$x27c/feat-axb" -a "$(x27_sha "$x27c" feat/a.b)" = "$x27_ab"
x27_av="$(x27_etat "$x27c")"
verifier "cs01_creer 002-61 (FEAT/A.B) : variante de casse refusée, code 1, message exact" 0 "" test "$(x27_res "$x27d" creer 002-61)" = "1 $(printf "$x27_casse" 002-61)"
verifier "cs01_nettoyer 002-61 --force --branche (FEAT/A.B) : variante de casse refusée, code 1, message exact" 0 "" test "$(x27_res "$x27d" nettoyer 002-61 --force --branche)" = "1 $(printf "$x27_casse_n" 002-61)"
verifier "cs01_creer 002-62 (feat/\$(touch pwned)) : champ invalide, code 64" 0 "" test "$(x27_res "$x27d" creer 002-62)" = "64 $(printf "$x27_invalide" 002-62)"
verifier "cs01_nettoyer 002-62 (feat/\$(touch pwned)) : champ invalide, code 64" 0 "" test "$(x27_res "$x27d" nettoyer 002-62 --force)" = "64 $(printf "$x27_invalide" 002-62)"
verifier "cs01_creer 002-63 (feat/\$(touch-pwned)) : refusé comme hors ASCII, code 1, rien lancé" 0 "" test "$(x27_res "$x27d" creer 002-63 | head -c1)" = "1"
verifier "cs01_nettoyer 002-63 --force (feat/\$(touch-pwned)) : refusé, code 1, rien supprimé" 0 "" test "$(x27_res "$x27d" nettoyer 002-63 --force | head -c1)" = "1" -a "$(x27_etat "$x27c")" = "$x27_av"
verifier "cs01_aucune commande lancée : aucun fichier pwned créé" 0 "" test -z "$(find "$x27c" "$x27d" -name 'pwned*' 2>/dev/null)" -a -n "$(x27_sha "$x27c" 'feat/ÿ')" -a -n "$(x27_sha "$x27c" 'feat/x{1}')"
# CS-02 : worktree de develop en rebase interrompu (HEAD détaché), enregistré sous un chemin qui désigne le dossier cible : jamais supprimé.
x27r="$(w9_conteneur)" || ko "cs02_conteneur bare jetable" "création impossible"
git --git-dir="$x27r/.git" worktree remove -f "$x27r/develop" >/dev/null 2>&1; git --git-dir="$x27r/.git" worktree add -q "$x27r/feat-rb" develop
(cd "$x27r/feat-rb" && git checkout -q -b autre && printf 'b\n' > f && git add f && gw commit -qm b && git checkout -q develop && printf 'a\n' > f && git add f && gw commit -qm a && printf 'sale\n' > notes.txt && gw rebase autre >/dev/null 2>&1)
ln -s "$x27r" "$(dirname "$x27r")/lnkr"; x27_enregistrer "$x27r" "$(dirname "$x27r")/lnkr/feat-rb" feat-rb
w9_issue "$x27r/main" 002-70 'feat/rb'; git --git-dir="$x27r/.git" branch feat/rb autre; x27_av="$(x27_etat "$x27r")"; x27_f="$(cat "$x27r/feat-rb/f")"
verifier "cs02_préalable : develop est en rebase interrompu (HEAD détaché, conflit) dans le dossier cible" 0 "" test -d "$x27r/.git/worktrees/feat-rb/rebase-merge" -a -z "$(git -C "$x27r/feat-rb" symbolic-ref -q HEAD)" -a -n "$(git -C "$x27r/feat-rb" ls-files -u)"
verifier "cs02_nettoyer 002-70 --force --branche (develop en rebase sous un autre chemin) : code 1, rien supprimé" 0 "" test "$(x27_res "$x27r/main" nettoyer 002-70 --force --branche)" = "1 $(printf "$x27_detache" 002-70)" -a -d "$x27r/.git/worktrees/feat-rb/rebase-merge" -a -f "$x27r/feat-rb/notes.txt" -a "$(cat "$x27r/feat-rb/f")" = "$x27_f" -a -n "$(x27_sha "$x27r" develop)" -a -n "$(x27_sha "$x27r" feat/rb)"
verifier "cs02_nettoyer 002-70 : références, worktrees et contenu du conteneur inchangés" 0 "" test "$(x27_etat "$x27r")" = "$x27_av"
ln -s "$x27c/cible-dir" "$x27c/feat-lk"; ln -s "$x27c/cible-dir" "$x27c/feat-lk2"
x27_sortie="$(x27_res "$x27c/develop" creer 002-40) $(x27_res "$x27c/develop" nettoyer 002-41 --force)"; /bin/rm -f "$x27c/feat-lk" "$x27c/feat-lk2"
verifier "cs02_messages de refus sur lien symbolique : ni le chemin du lien, ni celui de sa cible, ni le champ branche:" 0 "" test -z "$(printf '%s' "$x27_sortie" | grep -F -e "$x27c" -e cible-dir -e 'feat/lk')"
fi
# Partagée par les sections des PRD 027 et 042, chacune lançable seule.
f9_confondus() { # f9_confondus <nom> <variante> : vrai si le système de fichiers des tests tient les deux noms pour un seul fichier
  local t; t="$(mktemp -d "$racine_tmp/f9fs.XXXXXX")"; : > "$t/$1"; [ -e "$t/$2" ]
}
if section "worktree-issue.sh : fetch d'une variante de casse d'une base (PRD 027, issue 027-03)" \
  docs/prd/1.md factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/scripts/worktree-issue.sh scripts/worktree-issue.sh; then
f9g() { garde_git f9g "$@" || return $?; git -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
f9_distant() { # f9_distant <distant bare> <branche>:<commit>... : le distant ne porte que ces branches, en références compactées (les deux casses coexistent même sans système de fichiers sensible)
  local d="$1" r; shift
  garde_ecriture f9_distant "$d" || return $?
  /bin/rm -rf "$d/refs/heads"; mkdir -p "$d/refs/heads"
  { printf '# pack-refs with: peeled fully-peeled sorted \n'; for r in "$@"; do printf '%s refs/heads/%s\n' "${r#*:}" "${r%%:*}"; done | LC_ALL=C sort -k2; } > "$d/packed-refs"
}
# f9_cas <base> <variante> : distant local portant <base>, clone, branche d'issue feat/f (un commit) créée dans son dossier, puis le distant gagne
# <variante> à ce commit (fusion de feat/f dans la seule variante). Positionne f9_p (clone), f9_d (distant), f9_b (commit de la base), f9_w (commit de feat/f).
f9_cas() {
  garde_git f9_cas || return $?
  local src t
  src="$(nouveau_projet)"; t="$(mktemp -d "$racine_tmp/f9.XXXXXX")"; f9_d="$t/distant.git"; f9_p="$t/clone"
  printf -- '---\nid: 001-01\ntitre: T\nprd: docs/prd/1.md\nstatut: À faire\ndepend_de: []\ncriteres: [CA-1]\nbranche: feat/f\n---\n' > "$src/docs/issues/001-01-x.md"
  git -C "$src" init -q -b "$1" . && git -C "$src" add -A && f9g -C "$src" commit -qm init &&
    f9g clone -q --bare "$src" "$f9_d" && f9g clone -q "$f9_d" "$f9_p" || return 1 # distant et clone : chemins locaux jetables, aucun réseau
  f9_p="$(cd "$f9_p" && pwd -P)"; f9_b="$(git -C "$f9_p" rev-parse HEAD)"
  (cd "$f9_p" && scripts/worktree-issue.sh creer 001-01 >/dev/null 2>&1) && f9g -C "$f9_p-001-01" commit -q --allow-empty -m travail || return 1
  f9_w="$(git -C "$f9_p" rev-parse refs/heads/feat/f)"
  git -C "$f9_p" push -q origin feat/f && f9_distant "$f9_d" "$1:$f9_b" "$2:$f9_w"
}
f9_mesure() { # f9_mesure <base> <variante> : ce que fait un fetch ordinaire d'origin (sur une copie du clone) ; mesure complète ou cas équivalent selon le système de fichiers
  local c lu
  c="$(mktemp -d "$racine_tmp/f9m.XXXXXX")/copie"; cp -R "$f9_p" "$c" || return 1
  git -C "$c" fetch -q origin || return 1
  lu="$(git -C "$c" rev-parse "refs/remotes/origin/$1")"
  if f9_confondus "$1" "$2"; then # insensible : le défaut est là, origin/<base> se lit comme la variante
    [ "$lu" = "$f9_w" ] || { echo "origin/$1 = $lu, attendu le commit de $2 ($f9_w)"; return 1; }
  else # sensible : les deux références coexistent, origin/<base> reste la base du distant
    [ "$lu" = "$f9_b" ] && [ "$(git -C "$c" rev-parse "refs/remotes/origin/$2")" = "$f9_w" ] || { echo "origin/$1 = $lu, attendu $f9_b, et origin/$2 = $f9_w"; return 1; }
  fi
}
f9_nettoyer() { # f9_nettoyer : « code sortie » de nettoyer 001-01 --branche dans le clone, sans les avertissements du fetch
  local r c; r="$(cd "$f9_p" && scripts/worktree-issue.sh nettoyer 001-01 --branche 2>&1)"; c=$?
  printf '%s %s' "$c" "$(printf '%s\n' "$r" | grep -v '^Avertissement : ')"
}
f9_intact() { [ -d "$f9_p-001-01" ] && [ "$(git -C "$f9_p" rev-parse -q --verify refs/heads/feat/f)" = "$f9_w" ]; }
f9_origine() { git -C "$f9_p" rev-parse -q --verify "refs/remotes/origin/$1"; }
f9_refus() { printf "1 La branche feat/f n'est pas fusionnée dans %s : rien n'est supprimé (--force pour passer outre)." "$1"; }
# CA-09 : base locale (sans origin/HEAD) ; la variante d'une base protégée, par la casse ou par une lettre hors ASCII, ne vaut jamais fusion.
for f9 in "master MASTER" "master maſter" "develop DEVELOP" "main MAIN"; do
  read -r f9n f9v <<<"$f9"
  f9_cas "$f9n" "$f9v" || ko "ca09_préalable $f9v : distant et clone jetables" "création impossible"
  git -C "$f9_p" remote set-head origin -d
  verifier "ca09_mesure $f9v : après un fetch ordinaire, origin/$f9n (écrasé si le système confond les noms, intact sinon)" 0 "" f9_mesure "$f9n" "$f9v"
  verifier_exact "ca09_nettoyer $f9v (base $f9n) : fusionnée dans la seule variante, refus sans --force, code 1" 0 "$(f9_refus "$f9n")" f9_nettoyer
  verifier "ca09_nettoyer $f9v (base $f9n) : origin/$f9n vaut le commit de $f9n du distant" 0 "" test "$(f9_origine "$f9n")" = "$f9_b"
  verifier "ca09_nettoyer $f9v (base $f9n) : ni le dossier ni la branche ne sont supprimés" 0 "" f9_intact
done
for f9v in MASTER maſter; do
  # Base lue sur le distant (origin/HEAD) : même refus.
  f9_cas master "$f9v" || ko "ca09_préalable $f9v : distant et clone jetables" "création impossible"
  verifier_exact "ca09_nettoyer $f9v (base origin/master) : refus, code 1" 0 "$(f9_refus origin/master)" f9_nettoyer
  verifier "ca09_nettoyer $f9v (base origin/master) : origin/master vaut le commit de master du distant, branche intacte" 0 "" eval '[ "$(f9_origine master)" = "$f9_b" ] && f9_intact'
  # Un fetch ordinaire a déjà eu lieu avant nettoyer (référence peut-être déjà écrasée).
  f9_cas master "$f9v" && git -C "$f9_p" fetch -q origin && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable $f9v : fetch préalable" "création impossible"
  verifier_exact "ca09_nettoyer $f9v après un fetch déjà fait : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
  verifier "ca09_nettoyer $f9v après un fetch déjà fait : origin/master réparé, branche intacte" 0 "" eval '[ "$(f9_origine master)" = "$f9_b" ] && f9_intact'
  # Le même, distant devenu injoignable : la référence gardée en local ne sert pas à conclure.
  f9_cas master "$f9v" && git -C "$f9_p" fetch -q origin && git -C "$f9_p" remote set-head origin -d && git -C "$f9_p" remote set-url origin "$racine_tmp/f9-absent.git" || ko "ca09_préalable $f9v : distant injoignable" "création impossible"
  verifier_exact "ca09_nettoyer $f9v, distant injoignable : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
  verifier "ca09_nettoyer $f9v, distant injoignable : branche intacte" 0 "" f9_intact
  f9_cas master "$f9v" && git -C "$f9_p" fetch -q origin && git -C "$f9_p" remote set-url origin "$racine_tmp/f9-absent.git" || ko "ca09_préalable $f9v : distant injoignable" "création impossible"
  verifier_exact "ca09_nettoyer $f9v, distant injoignable (base origin/master) : refus, code 1" 0 "$(f9_refus origin/master)" f9_nettoyer
  verifier "ca09_nettoyer $f9v, distant injoignable (base origin/master) : branche intacte" 0 "" f9_intact
  # origin/HEAD vise la variante elle-même : elle n'est pas une base protégée.
  f9_cas master "$f9v" && git -C "$f9_p" fetch -q origin && git -C "$f9_p" symbolic-ref refs/remotes/origin/HEAD "refs/remotes/origin/$f9v" || ko "ca09_préalable $f9v : origin/HEAD" "création impossible"
  verifier_exact "ca09_nettoyer $f9v quand origin/HEAD vise $f9v : refus, code 1" 0 "$(f9_refus "origin/$f9v")" f9_nettoyer
  verifier "ca09_nettoyer $f9v quand origin/HEAD vise $f9v : branche intacte" 0 "" f9_intact
done
# Revue 1 : étiquettes homonymes, fetch concurrent, seules écritures, noms hors ASCII, branche locale « origin/… ».
f9_etiquette() { # f9_etiquette <distant bare> <nom> <commit> : étiquette compactée (les deux casses coexistent) ; à appeler après f9_distant
  garde_ecriture f9_etiquette "$1" || return $?
  printf '%s refs/tags/%s\n' "$3" "$2" >> "$1/packed-refs"
}
f9_refs() { git -C "$f9_p" for-each-ref --format='%(refname) %(objectname)' | grep -v -E "^refs/remotes/origin/(HEAD|$1) "; }
# CA-09 : la base et la branche sont lues par leur nom complet ; une étiquette de même nom (à la casse près ou non) ne vaut jamais fusion.
for f9v in master MASTER; do
  f9_cas master autre && git -C "$f9_p" push -q -u origin feat/f 2>/dev/null && f9_distant "$f9_d" "master:$f9_b" "feat/f:$f9_w" && f9_etiquette "$f9_d" "$f9v" "$f9_w" && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable étiquette $f9v" "création impossible"
  verifier_exact "ca09_nettoyer, étiquette $f9v du distant sur le commit non fusionné : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
  verifier "ca09_nettoyer, étiquette $f9v : ni le dossier ni la branche ne sont supprimés" 0 "" f9_intact
done
f9_cas master autre && git -C "$f9_p" tag feat/f "$f9_b" && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable étiquette feat/f" "création impossible"
verifier_exact "ca09_nettoyer, étiquette du nom de la branche sur un commit fusionné : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
verifier "ca09_nettoyer, étiquette du nom de la branche : ni le dossier ni la branche ne sont supprimés" 0 "" f9_intact
git -C "$f9_p" merge -q --ff-only refs/heads/feat/f >/dev/null && git -C "$f9_p" remote set-head origin -d && git -C "$f9_p" config --unset branch.feat/f.merge || ko "ca09_préalable étiquette feat/f fusionnée" "fusion impossible" # un git récent recrée origin/HEAD au fetch ; « git branch -d » lirait sinon le suivi
verifier "ca09_nettoyer, étiquette du nom de la branche, branche vraiment fusionnée : supprimée, code 0" 0 "" eval '[ "$(f9_nettoyer | head -n 1)" = "0 supprimé : $f9_p-001-01" ] && [ ! -e "$f9_p-001-01" ] && ! git -C "$f9_p" rev-parse -q --verify refs/heads/feat/f >/dev/null'
# CA-09 : un autre fetch, entre le fetch ciblé et la lecture du commit reçu, ne change pas la conclusion.
f9_cas main autre && f9_distant "$f9_d" "main:$f9_b" "feat/f:$f9_w" && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable fetch concurrent" "création impossible"
f9_bin="$(mktemp -d "$racine_tmp/f9bin.XXXXXX")"; f9_git="$(command -v git)"
printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in *+refs/heads/*) "%s" fetch -q origin feat/f && : > "%s/concurrent" ;; esac\nexit $code\n' "$f9_git" "$f9_git" "$f9_bin" > "$f9_bin/git"; chmod +x "$f9_bin/git"
verifier_exact "ca09_nettoyer avec un fetch concurrent d'une autre branche : refus, code 1" 0 "$(f9_refus main)" eval 'PATH="$f9_bin:$PATH" f9_nettoyer'
verifier "ca09_nettoyer avec un fetch concurrent : il a bien eu lieu, origin/main reste la base du distant, branche intacte" 0 "" eval '[ -e "$f9_bin/concurrent" ] && [ "$(f9_origine main)" = "$f9_b" ] && f9_intact'
# CA-09 : le contrôle de fusion n'écrit que refs/remotes/origin/<base> (ni la branche locale de base, ni référence temporaire laissée).
f9_cas master autre && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable seules écritures" "création impossible"
f9_n="$(f9g --git-dir="$f9_d" commit-tree -m avance -p "$f9_b" "$f9_b^{tree}")" && f9_distant "$f9_d" "master:$f9_n" || ko "ca09_préalable seules écritures" "base du distant non avancée"
f9_avant="$(f9_refs master)"
verifier_exact "ca09_nettoyer, base du distant avancée : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
verifier "ca09_nettoyer n'écrit que origin/master : branche locale de base inchangée, aucune référence ajoutée" 0 "" eval '[ "$(f9_refs master)" = "$f9_avant" ] && [ "$(f9_origine master)" = "$f9_n" ]'
# CA-09 : origin/<base> transformée à la main en référence symbolique : la branche visée n'est pas déplacée.
f9_cas master autre && git -C "$f9_p" branch cible "$f9_b" && git -C "$f9_p" symbolic-ref refs/remotes/origin/master refs/heads/cible && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable référence symbolique" "création impossible"
f9_n="$(f9g --git-dir="$f9_d" commit-tree -m avance -p "$f9_b" "$f9_b^{tree}")" && f9_distant "$f9_d" "master:$f9_n" || ko "ca09_préalable référence symbolique" "base du distant non avancée"
verifier_exact "ca09_nettoyer, origin/master symbolique : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
verifier "ca09_nettoyer, origin/master symbolique : la branche locale visée garde son commit" 0 "" eval '[ "$(git -C "$f9_p" rev-parse refs/heads/cible)" = "$f9_b" ]'
# CA-09 : branche de base absente du distant : la référence gardée en local ne sert pas, la base locale reste lue.
f9_cas master autre && f9_distant "$f9_d" "autre:$f9_w" && git -C "$f9_p" update-ref refs/remotes/origin/master "$f9_w" && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable base absente du distant" "création impossible"
verifier_exact "ca09_nettoyer, base absente du distant, origin/master ancienne contenant la branche : refus, code 1" 0 "$(f9_refus master)" f9_nettoyer
verifier "ca09_nettoyer, base absente du distant : branche intacte" 0 "" f9_intact
git -C "$f9_p" merge -q --ff-only refs/heads/feat/f >/dev/null || ko "ca09_préalable base locale fusionnée" "fusion impossible"
verifier "ca09_nettoyer, base absente du distant, base locale qui contient la branche : supprimée, code 0" 0 "" eval '[ "$(f9_nettoyer | head -n 1)" = "0 supprimé : $f9_p-001-01" ] && [ ! -e "$f9_p-001-01" ]'
# CA-09 : seules les imitations de main, master et develop sont écartées (casse, et les trois caractères que APFS confond : ſ, ﬅ, ﬆ).
for f9v in maﬆer maﬅer MAſTER Main Develop; do
  f9_cas master "$f9v" && git -C "$f9_p" fetch -q origin && git -C "$f9_p" symbolic-ref refs/remotes/origin/HEAD "refs/remotes/origin/$f9v" || ko "ca09_préalable origin/HEAD $f9v" "création impossible"
  f9_lue="origin/$f9v"; [ "$f9v" != Develop ] || ! f9_confondus develop Develop || f9_lue=origin/develop # la base par défaut est alors origin/develop, absente du distant
  verifier_exact "ca09_nettoyer quand origin/HEAD vise $f9v (imitation d'une base protégée) : refus, code 1" 0 "$(f9_refus "$f9_lue")" f9_nettoyer
  verifier "ca09_nettoyer quand origin/HEAD vise $f9v : branche intacte" 0 "" f9_intact
done
for f9v in intégration maître; do
  f9_cas "$f9v" autre && f9_distant "$f9_d" "$f9v:$f9_w" && git -C "$f9_p" checkout -q -b suite "$f9_w" || ko "ca09_préalable base $f9v" "création impossible"
  verifier "ca09_nettoyer, base par défaut $f9v (hors ASCII, n'imite aucune base protégée) : fusion reconnue sur origin, supprimée" 0 "" eval '[ "$(f9_nettoyer | head -n 1)" = "0 supprimé : $f9_p-001-01" ] && [ ! -e "$f9_p-001-01" ]'
done
# CA-09 : une branche locale « origin/trunk » rend le nom court ambigu ; la référence distante n'est pas lue sans actualisation.
f9_cas trunk autre && git -C "$f9_p" branch origin/trunk "$f9_b" && git -C "$f9_p" update-ref refs/remotes/origin/trunk "$f9_w" && git -C "$f9_p" remote set-url origin "$racine_tmp/f9-absent.git" || ko "ca09_préalable branche locale origin/trunk" "création impossible"
verifier_exact "ca09_nettoyer, branche locale origin/trunk et distant injoignable : refus, code 1" 0 "$(f9_refus origin/trunk)" f9_nettoyer
verifier "ca09_nettoyer, branche locale origin/trunk : branche intacte" 0 "" f9_intact
# Revue 2 : origin/<base> réécrite par un autre fetch après coup, arrêt en cours de contrôle, étiquette apparue pendant le contrôle.
f9_enveloppe() { # f9_enveloppe <motif des arguments> <commande sh> : pose f9_bin/git, qui lance le vrai git puis, si les arguments portent le motif, la commande et la marque f9_bin/lancee
  f9_bin="$(mktemp -d "$racine_tmp/f9bin.XXXXXX")"
  printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in *"%s"*) : > "%s/lancee"; %s ;; esac\nexit $code\n' "$(command -v git)" "$1" "$f9_bin" "$2" > "$f9_bin/git"; chmod +x "$f9_bin/git"
}
# CA-09 : origin/<base> remise sur le commit non fusionné juste après sa réécriture (fetch d'un IDE) : la conclusion porte sur le commit reçu.
for f9n in master origin/master; do
  f9_cas master autre || ko "ca09_préalable réécriture concurrente ($f9n)" "création impossible"
  [ "$f9n" != master ] || git -C "$f9_p" remote set-head origin -d
  f9_enveloppe "update-ref --no-deref" "\"$(command -v git)\" -C \"$f9_p\" update-ref refs/remotes/origin/master $f9_w"
  verifier_exact "ca09_nettoyer, origin/master réécrite par un autre après coup (base $f9n) : refus, code 1" 0 "$(f9_refus "$f9n")" eval 'PATH="$f9_bin:$PATH" f9_nettoyer'
  verifier "ca09_nettoyer, origin/master réécrite après coup (base $f9n) : la réécriture a bien eu lieu, branche intacte" 0 "" eval '[ -e "$f9_bin/lancee" ] && [ "$(f9_origine master)" = "$f9_w" ] && f9_intact'
done
# CA-09 : arrêt du contrôle juste après le fetch ciblé : aucune référence temporaire ne reste.
f9_cas master autre && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable arrêt en cours de contrôle" "création impossible"
f9_enveloppe "+refs/heads/master:refs/factory/" 'kill -TERM $PPID'
verifier_exact "ca09_nettoyer arrêté pendant le contrôle de fusion : refus, code 1" 0 "$(f9_refus master)" eval 'PATH="$f9_bin:$PATH" f9_nettoyer | grep "La branche" | sed "s/^.*La branche/1 La branche/"'
verifier "ca09_nettoyer arrêté pendant le contrôle de fusion : l'arrêt a bien eu lieu, aucune référence temporaire, branche intacte" 0 "" eval '[ -e "$f9_bin/lancee" ] && [ -z "$(git -C "$f9_p" for-each-ref refs/factory)" ] && f9_intact'
# CA-09 : le fetch ciblé ne rapporte aucune étiquette, même apparue sur le distant après le fetch d'ensemble.
f9_cas master autre && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable étiquette tardive" "création impossible"
f9_enveloppe "fetch -q origin" "case \"\$*\" in *+refs/*) ;; *) printf '%s refs/tags/tardive\\n' $f9_b >> \"$f9_d/packed-refs\" ;; esac"
verifier_exact "ca09_nettoyer, étiquette apparue sur le distant après le fetch d'ensemble : refus, code 1" 0 "$(f9_refus master)" eval 'PATH="$f9_bin:$PATH" f9_nettoyer'
verifier "ca09_nettoyer n'écrit aucune étiquette par son fetch ciblé" 0 "" eval 'grep -q " refs/tags/tardive$" "$f9_d/packed-refs" && [ -z "$(git -C "$f9_p" for-each-ref refs/tags)" ]'
# Non-régression : fusionnée dans la vraie master du distant, avec une variante à côté, la branche est toujours reconnue fusionnée.
f9_cas master MASTER && f9_distant "$f9_d" "master:$f9_w" "MASTER:$f9_b" && git -C "$f9_p" remote set-head origin -d || ko "ca09_préalable : fusion dans la vraie master" "création impossible"
git -C "$f9_p" checkout -q -b autre "$f9_w" # HEAD contient la branche, pour que « git branch -d » la supprime ; la master locale ne la contient pas
verifier "ca09_nettoyer : fusionnée dans la master du distant (variante à côté) : supprimée, code 0" 0 "" eval '[ "$(f9_nettoyer | head -n 1)" = "0 supprimé : $f9_p-001-01" ] && [ ! -e "$f9_p-001-01" ] && ! git -C "$f9_p" rev-parse -q --verify refs/heads/feat/f >/dev/null'
fi
# PRD 042, issue 042-01 : creer part de la branche exacte, jamais d'une étiquette homonyme ni d'une variante de casse locale.
if section "worktree-issue.sh : base locale exacte de creer (PRD 042, issue 042-01)" \
  docs/prd/1.md factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/scripts/worktree-issue.sh scripts/worktree-issue.sh; then
b42g() { garde_git b42g "$@" || return $?; git -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
# b42_depot <branche> : dépôt jetable sans origin, deux commits sur <branche>. Positionne b42_p (dossier), b42_0 (commit ancien), b42_1 (commit de la branche).
b42_depot() {
  garde_git b42_depot || return $?
  b42_p="$(nouveau_projet)"; cd "$b42_p" || exit 1
  git init -q -b "$1" . && issue_id "$b42_p" 001-01 "À faire" docs/prd/1.md "[CA-1]" "[]" && git add -A && b42g commit -qm ancien || return 1
  b42_0="$(git rev-parse HEAD)"
  b42g commit -q --allow-empty -m courant || return 1
  b42_1="$(git rev-parse HEAD)"
  b42_p="$(pwd -P)"
}
b42_creer() { # b42_creer [--base <valeur>] : « code » puis la dernière ligne de la sortie de creer 001-01
  garde_git b42_creer || return $?
  local r c; r="$(scripts/worktree-issue.sh creer 001-01 "$@" 2>&1)"; c=$?
  printf '%s %s' "$c" "${r##*$'\n'}"
}
b42_cree() { printf '0 base    : %s  (%s)' "$1" "$2"; } # b42_cree <commit> <base affichée>
b42_part_de() { [ "$(git rev-parse -q --verify refs/heads/feat/001-01-x)" = "$1" ] && [ "$(git -C "$b42_p-001-01" rev-parse HEAD)" = "$1" ]; }
b42_rien() { [ -z "$(git for-each-ref refs/heads/feat)" ] && [ ! -e "$b42_p-001-01" ]; }
b42_inconnue() { printf '64 Base inconnue : %s' "$1"; }
# CA-01 : étiquette du nom de la base sur un commit ancien, pour chaque maillon de la chaîne par défaut.
for b42n in develop main master; do
  b42_depot "$b42n" && git tag "$b42n" "$b42_0" || ko "ca01_préalable $b42n" "création impossible"
  verifier_exact "ca01_creer, étiquette $b42n ancienne : la ligne base affiche le commit de la branche $b42n" 0 "$(b42_cree "$b42_1" "$b42n")" b42_creer
  verifier "ca01_creer, étiquette $b42n ancienne : la branche créée pointe sur la branche $b42n" 0 "" b42_part_de "$b42_1"
  verifier "ca01_creer, étiquette $b42n ancienne : étiquette inchangée" 0 "" test "$(git rev-parse "refs/tags/$b42n")" = "$b42_0"
done
# Maillons distants (suivi posé à la main, sans origin : aucun fetch).
b42_depot tronc && git update-ref refs/remotes/origin/develop "$b42_1" && git tag origin/develop "$b42_0" || ko "ca01_préalable origin/develop" "création impossible"
verifier_exact "ca01_creer, étiquette origin/develop ancienne : la base est le suivi distant" 0 "$(b42_cree "$b42_1" origin/develop)" b42_creer
verifier "ca01_creer, étiquette origin/develop ancienne : la branche créée pointe sur le suivi distant" 0 "" b42_part_de "$b42_1"
b42_depot tronc && git update-ref refs/remotes/origin/defaut "$b42_1" && git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/defaut && git tag origin/defaut "$b42_0" || ko "ca01_préalable origin/HEAD" "création impossible"
verifier_exact "ca01_creer, étiquette homonyme de la branche visée par origin/HEAD : la base est le suivi distant" 0 "$(b42_cree "$b42_1" origin/defaut)" b42_creer
verifier "ca01_creer, étiquette homonyme de la branche visée par origin/HEAD : la branche créée y pointe" 0 "" b42_part_de "$b42_1"
# CA-02 : --base <nom> avec une branche et une étiquette de même nom : la branche ; sinon la valeur est lue comme avant.
b42_depot tronc && git branch feat/001-00-x "$b42_1" && git tag feat/001-00-x "$b42_0" || ko "ca02_préalable branche et étiquette" "création impossible"
verifier_exact "ca02_creer --base, branche locale et étiquette de même nom : la base est la branche" 0 "$(b42_cree "$b42_1" feat/001-00-x)" b42_creer --base feat/001-00-x
verifier "ca02_creer --base, branche locale et étiquette de même nom : la branche créée pointe sur la branche" 0 "" b42_part_de "$b42_1"
verifier "ca02_creer --base, branche locale et étiquette de même nom : étiquette inchangée" 0 "" test "$(git rev-parse refs/tags/feat/001-00-x)" = "$b42_0"
b42_depot tronc && git update-ref refs/remotes/origin/suite "$b42_1" && git tag origin/suite "$b42_0" || ko "ca02_préalable suivi distant et étiquette" "création impossible"
verifier_exact "ca02_creer --base, suivi distant et étiquette de même nom : la base est le suivi distant" 0 "$(b42_cree "$b42_1" origin/suite)" b42_creer --base origin/suite
verifier "ca02_creer --base, suivi distant et étiquette de même nom : la branche créée y pointe" 0 "" b42_part_de "$b42_1"
b42_depot tronc && git tag seule "$b42_0" || ko "ca02_préalable étiquette seule" "création impossible"
verifier_exact "ca02_creer --base, étiquette sans branche homonyme : acceptée comme avant" 0 "$(b42_cree "$b42_0" seule)" b42_creer --base seule
b42_depot tronc || ko "ca02_préalable somme de contrôle" "création impossible"
verifier_exact "ca02_creer --base, somme de contrôle d'un commit : acceptée comme avant" 0 "$(b42_cree "$b42_0" "$b42_0")" b42_creer --base "$b42_0"
b42_depot develop || ko "ca02_préalable develop^" "création impossible"
verifier_exact "ca02_creer --base develop^ : acceptée comme avant" 0 "$(b42_cree "$b42_0" "develop^")" b42_creer --base "develop^"
b42_depot tronc || ko "ca02_préalable HEAD~1" "création impossible"
verifier_exact "ca02_creer --base HEAD~1 : acceptée comme avant" 0 "$(b42_cree "$b42_0" "HEAD~1")" b42_creer --base "HEAD~1"
# CA-03, CA-04 : une branche locale qui ne diffère que par la casse n'est jamais la base. Aucun cas ignoré : sous un système insensible, la référence en fichier
# se lit sous les deux noms (le défaut) ; sous un système sensible, elle ne se lit que sous le sien ; la base attendue est la même.
b42_refs() { git for-each-ref --format='%(refname) %(objectname)'; }
b42_compacter() { # b42_compacter <branche>:<commit>... : ces seules branches locales, compactées (les deux casses coexistent même sans système de fichiers sensible)
  local r
  garde_git b42_compacter || return $?
  /bin/rm -rf "$b42_p/.git/refs/heads"; mkdir -p "$b42_p/.git/refs/heads"
  { printf '# pack-refs with: peeled fully-peeled sorted \n'; for r in "$@"; do printf '%s refs/heads/%s\n' "${r#*:}" "${r%%:*}"; done | LC_ALL=C sort -k2; } > "$b42_p/.git/packed-refs"
}
b42_mesure() { # b42_mesure : ce que git lit sous « develop » quand seule DEVELOP existe, en fichier
  local lu; lu="$(git rev-parse -q --verify refs/heads/develop)"
  if f9_confondus develop DEVELOP; then [ "$lu" = "$b42_1" ] || { echo "refs/heads/develop lu « $lu », attendu le commit de DEVELOP ($b42_1)"; return 1; }
  else [ -z "$lu" ] || { echo "refs/heads/develop lu « $lu », attendu rien"; return 1; }
  fi
}
b42_depot DEVELOP && git branch main "$b42_0" || ko "ca04_préalable DEVELOP et main" "création impossible"
verifier "ca04_mesure : git show-ref et rev-parse lisent DEVELOP sous le nom develop si et seulement si le système confond les noms" 0 "" b42_mesure
verifier "ca04_la liste des branches locales ne contient pas refs/heads/develop" 0 "" eval 'case $'"'"'\n'"'"'"$(git for-each-ref --format="%(refname)" refs/heads)"$'"'"'\n'"'"' in *$'"'"'\nrefs/heads/develop\n'"'"'*) exit 1 ;; esac'
verifier_exact "ca03_creer sans --base, DEVELOP seule et main : la base est le candidat suivant, main" 0 "$(b42_cree "$b42_0" main)" b42_creer
verifier "ca04_creer sans --base, DEVELOP seule : la branche créée ne part pas du commit de DEVELOP" 0 "" b42_part_de "$b42_0"
b42_depot DEVELOP || ko "ca03_préalable DEVELOP sans autre base" "création impossible"
b42_avant="$(b42_refs)"
verifier_exact "ca03_creer sans --base, DEVELOP seule et aucun autre candidat : code 64, aucune base" 0 "64 Aucune base trouvée (develop, origin/develop, origin/HEAD, main, master) : passez --base." b42_creer
verifier "ca03_creer sans --base, DEVELOP seule et aucun autre candidat : ni branche ni dossier" 0 "" b42_rien
verifier_exact "ca03_creer --base develop, DEVELOP seule : code 64" 0 "$(b42_inconnue develop)" b42_creer --base develop
verifier "ca03_creer --base develop, DEVELOP seule : ni branche ni dossier, aucune référence changée" 0 "" eval 'b42_rien && [ "$(b42_refs)" = "$b42_avant" ]'
verifier_exact "ca03_creer --base refs/heads/develop, DEVELOP seule : code 64" 0 "$(b42_inconnue refs/heads/develop)" b42_creer --base refs/heads/develop
verifier "ca03_creer --base refs/heads/develop, DEVELOP seule : ni branche ni dossier" 0 "" b42_rien
b42_depot MAIN || ko "ca03_préalable MAIN seule" "création impossible"
verifier_exact "ca03_creer sans --base, MAIN seule : main n'est pas une base" 0 "64 Aucune base trouvée (develop, origin/develop, origin/HEAD, main, master) : passez --base." b42_creer
b42_depot MASTER || ko "ca03_préalable MASTER seule" "création impossible"
verifier_exact "ca03_creer sans --base, MASTER seule : master n'est pas une base" 0 "64 Aucune base trouvée (develop, origin/develop, origin/HEAD, main, master) : passez --base." b42_creer
verifier_exact "ca03_creer --base maſter, master absente mais MASTER présente : code 64" 0 "$(b42_inconnue maſter)" b42_creer --base maſter
b42_depot tronc && git branch main "$b42_0" && git update-ref refs/remotes/origin/DEVELOP "$b42_1" || ko "ca03_préalable origin/DEVELOP seule" "création impossible"
verifier_exact "ca03_creer --base origin/develop, seul le suivi origin/DEVELOP existe : code 64" 0 "$(b42_inconnue origin/develop)" b42_creer --base origin/develop
verifier "ca03_creer --base origin/develop, seul le suivi origin/DEVELOP existe : ni branche ni dossier" 0 "" b42_rien
verifier_exact "ca03_creer sans --base, seul le suivi origin/DEVELOP existe : la base est le candidat suivant, main" 0 "$(b42_cree "$b42_0" main)" b42_creer
b42_depot tronc && git branch main "$b42_0" && git update-ref refs/remotes/origin/DEFAUT "$b42_1" && git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/defaut || ko "ca03_préalable origin/HEAD vers une variante" "création impossible"
if f9_confondus defaut DEFAUT; then
  verifier_exact "ca03_creer sans --base, origin/HEAD vise defaut et seul DEFAUT existe (fichier lu sous les deux noms) : la base est le candidat suivant, main" 0 "$(b42_cree "$b42_0" main)" b42_creer
else
  verifier_exact "ca03_creer sans --base, origin/HEAD vise defaut et seul DEFAUT existe (référence pendante) : base inconnue, comme avant" 0 "$(b42_inconnue origin/defaut)" b42_creer
fi
b42_depot tronc && b42_compacter "tronc:$b42_1" "develop:$b42_0" "DEVELOP:$b42_1" || ko "ca03_préalable develop et DEVELOP" "création impossible"
verifier_exact "ca03_creer sans --base, develop et DEVELOP à des commits différents : la base est develop" 0 "$(b42_cree "$b42_0" develop)" b42_creer
verifier "ca03_creer sans --base, develop et DEVELOP : la branche créée pointe sur develop" 0 "" b42_part_de "$b42_0"
b42_depot tronc && b42_compacter "tronc:$b42_1" "develop:$b42_0" "DEVELOP:$b42_1" || ko "ca03_préalable develop et DEVELOP, --base" "création impossible"
verifier_exact "ca03_creer --base develop, develop et DEVELOP à des commits différents : la base est develop" 0 "$(b42_cree "$b42_0" develop)" b42_creer --base develop
b42_depot V1 && git tag v1 "$b42_0" || ko "ca02_préalable étiquette v1 et branche V1" "création impossible"
verifier_exact "ca02_creer --base v1, étiquette v1 et branche V1 : l'étiquette exacte est acceptée" 0 "$(b42_cree "$b42_0" v1)" b42_creer --base v1
# CA-03, revue 1 : la base compactée et sa variante en fichier. Une référence en fichier l'emporte sur packed-refs : sous un système insensible, git lit la
# variante sous le nom exact ; la base reste le commit que la liste donne au nom exact.
b42_melange() { # b42_melange <référence exacte> <variante> : <référence exacte> compactée sur b42_0, <variante> en fichier sur b42_1
  garde_git b42_melange || return $?
  b42_depot tronc && git update-ref "$1" "$b42_0" && git pack-refs --all && git update-ref "$2" "$b42_1"
}
for b42cas in "develop DEVELOP" "develop DEVELOP --base develop" "develop DEVELOP --base refs/heads/develop" "develop DEVELOP --base heads/develop" "main MAIN" "master MASTER"; do
  read -r b42n b42v b42o b42a <<< "$b42cas"
  b42_melange "refs/heads/$b42n" "refs/heads/$b42v" || ko "ca03_préalable $b42n compactée et $b42v en fichier" "création impossible"
  b42_avant="$(b42_refs | grep -v refs/heads/feat/)"
  verifier_exact "ca03_creer $b42o $b42a, $b42n compactée et $b42v en fichier : la base affichée est le commit de $b42n" 0 "$(b42_cree "$b42_0" "${b42a:-$b42n}")" b42_creer $b42o $b42a
  verifier "ca03_creer $b42o $b42a, $b42n compactée et $b42v en fichier : la branche créée pointe sur $b42n" 0 "" b42_part_de "$b42_0"
  verifier "ca03_creer $b42o $b42a, $b42n compactée et $b42v en fichier : aucune référence existante changée" 0 "" test "$(b42_refs | grep -v refs/heads/feat/)" = "$b42_avant"
done
# Même chose pour un suivi distant, dont le suivi amont de la branche créée est gardé (origin configuré, injoignable : aucun fetch n'aboutit).
for b42cas in "" "--base origin/develop" "--base remotes/origin/develop" "origin/HEAD"; do
  b42_melange refs/remotes/origin/develop refs/remotes/origin/DEVELOP && git remote add origin "$racine_tmp/b42-absent.git" || ko "ca03_préalable origin/develop compactée et origin/DEVELOP en fichier" "création impossible"
  b42_nom="${b42cas#--base }"; b42_args="$b42cas"
  case "$b42cas" in
    "") b42_nom=origin/develop ;;
    origin/HEAD) b42_nom=origin/develop; b42_args=""; git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop ;;
  esac
  verifier_exact "ca03_creer ${b42cas:-sans --base}, origin/develop compactée et origin/DEVELOP en fichier : la base affichée est le commit de origin/develop" 0 "$(b42_cree "$b42_0" "$b42_nom")" b42_creer $b42_args
  verifier "ca03_creer ${b42cas:-sans --base}, origin/develop compactée et origin/DEVELOP en fichier : la branche créée y pointe" 0 "" b42_part_de "$b42_0"
  verifier "ca03_creer ${b42cas:-sans --base}, origin/develop compactée et origin/DEVELOP en fichier : suivi amont sur develop d'origin" 0 "" test "$(git config branch.feat/001-01-x.remote) $(git config branch.feat/001-01-x.merge)" = "origin refs/heads/develop"
done
# CA-03, revue 1 : git complète aussi heads/<n> et remotes/<r>/<n> ; ce sont des noms de branche, pas des expressions.
b42_depot DEVELOP || ko "ca03_préalable DEVELOP seule, heads/" "création impossible"
verifier_exact "ca03_creer --base heads/develop, DEVELOP seule : code 64" 0 "$(b42_inconnue heads/develop)" b42_creer --base heads/develop
verifier "ca03_creer --base heads/develop, DEVELOP seule : ni branche ni dossier" 0 "" b42_rien
b42_depot tronc && git update-ref refs/remotes/origin/DEVELOP "$b42_1" || ko "ca03_préalable origin/DEVELOP seule, remotes/" "création impossible"
verifier_exact "ca03_creer --base remotes/origin/develop, seul le suivi origin/DEVELOP existe : code 64" 0 "$(b42_inconnue remotes/origin/develop)" b42_creer --base remotes/origin/develop
verifier "ca03_creer --base remotes/origin/develop, seul le suivi origin/DEVELOP existe : ni branche ni dossier" 0 "" b42_rien
# CA-03, décision de l'utilisateur du 2026-12-15 : le nom en tête d'une expression de révision est soumis à la même règle.
for b42e in 'develop^' 'develop~1' 'develop^{commit}' 'develop@{0}' 'heads/develop^' 'refs/heads/develop~1'; do
  b42_depot DEVELOP || ko "ca03_préalable DEVELOP seule, expression" "création impossible"
  verifier_exact "ca03_creer --base $b42e, DEVELOP seule : code 64" 0 "$(b42_inconnue "$b42e")" b42_creer --base "$b42e"
  verifier "ca03_creer --base $b42e, DEVELOP seule : ni branche ni dossier" 0 "" b42_rien
done
for b42e in 'origin/develop^' 'remotes/origin/develop~1'; do
  b42_depot tronc && git update-ref refs/remotes/origin/DEVELOP "$b42_1" || ko "ca03_préalable origin/DEVELOP seule, expression" "création impossible"
  verifier_exact "ca03_creer --base $b42e, seul le suivi origin/DEVELOP existe : code 64" 0 "$(b42_inconnue "$b42e")" b42_creer --base "$b42e"
  verifier "ca03_creer --base $b42e, seul le suivi origin/DEVELOP existe : ni branche ni dossier" 0 "" b42_rien
done
b42_depot tronc && git update-ref refs/heads/develop "$b42_1" && git pack-refs --all && b42_2="$(b42g commit-tree -m variante -p "$b42_1" "$b42_1^{tree}")" && git update-ref refs/heads/DEVELOP "$b42_2" || ko "ca03_préalable expression sur une base masquée" "création impossible"
verifier_exact "ca03_creer --base develop^, develop compactée et DEVELOP en fichier : la base est le parent de develop" 0 "$(b42_cree "$b42_0" "develop^")" b42_creer --base "develop^"
verifier "ca03_creer --base develop^, develop compactée et DEVELOP en fichier : la branche créée y pointe" 0 "" b42_part_de "$b42_0"
b42_depot V1 && git tag v1 "$b42_1" || ko "ca02_préalable étiquette v1 et branche V1, expression" "création impossible"
verifier_exact "ca02_creer --base v1^, étiquette v1 et branche V1 : lue depuis l'étiquette exacte" 0 "$(b42_cree "$b42_0" "v1^")" b42_creer --base "v1^"
# CS-01 : la valeur de --base est un texte, ni commande, ni motif, ni option. Une branche develop existe (cible d'un motif), et une branche « -x » (cible d'une valeur en tiret).
b42_depot develop && git update-ref refs/heads/-x "$b42_0" && git update-ref refs/remotes/-x "$b42_0" || ko "cs01_préalable" "création impossible"
b42_avant="$(b42_refs)"
for b42v in '-x' '$(touch pwned)' 'develop*' 'de{1}' 'develop;touch pwned'; do
  verifier_exact "cs01_creer --base « $b42v » : code 64, Base inconnue" 0 "$(b42_inconnue "$b42v")" b42_creer --base "$b42v"
  verifier "cs01_creer --base « $b42v » : ni branche, ni dossier, ni fichier pwned, aucune référence changée" 0 "" eval 'b42_rien && [ ! -e "$b42_p/pwned" ] && [ -z "$(find "$b42_p" -name pwned)" ] && [ "$(b42_refs)" = "$b42_avant" ]'
done
fi
# PRD 042, issue 042-02 : une base « origin/… » est la branche exacte reçue du distant, et l'avertissement de retard lit la même.
# Aucun cas ignoré : le distant porte ses deux casses en références compactées ; sous un système insensible, le fetch du clone écrase origin/develop (le défaut),
# sous un système sensible les deux suivis coexistent ; la base attendue est la même.
if section "worktree-issue.sh : base distante exacte de creer (PRD 042, issue 042-02)" \
  docs/prd/1.md factory/scripts/lib-issues.sh factory/scripts/statuts.table factory/scripts/worktree-issue.sh scripts/worktree-issue.sh; then
d42g() { garde_git d42g "$@" || return $?; git -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
d42_distant() { # d42_distant <branche>:<commit>... : le distant ne porte que ces branches, en références compactées
  local r
  garde_ecriture d42_distant "$d42_d" || return $?
  /bin/rm -rf "$d42_d/refs/heads"; mkdir -p "$d42_d/refs/heads"
  { printf '# pack-refs with: peeled fully-peeled sorted \n'; for r in "$@"; do printf '%s refs/heads/%s\n' "${r#*:}" "${r%%:*}"; done | LC_ALL=C sort -k2; } > "$d42_d/packed-refs"
}
d42_suite() { # d42_suite <commit> <n> [<message>] : commit du distant <n> commits après <commit> ; deux messages différents donnent deux histoires différentes, même dans la même seconde
  garde_git d42_suite || return $?
  local c="$1" i=0
  while [ "$i" -lt "$2" ]; do c="$(d42g --git-dir="$d42_d" commit-tree -m "${3:-suite}" -p "$c" "$c^{tree}")" || return 1; i=$((i + 1)); done
  printf '%s' "$c"
}
# d42_cas : distant local jetable (tronc et develop) et son clone sur tronc, sans develop locale. Positionne d42_d (distant), d42_p (clone), d42_0 (commit de tronc), d42_1 (commit de develop).
d42_cas() {
  garde_git d42_cas || return $?
  local src t
  src="$(nouveau_projet)"; t="$(mktemp -d "$racine_tmp/d42.XXXXXX")"; d42_d="$t/distant.git"; d42_p="$t/clone"
  git -C "$src" init -q -b tronc . && issue_id "$src" 001-01 "À faire" docs/prd/1.md "[CA-1]" "[]" && git -C "$src" add -A && d42g -C "$src" commit -qm init &&
    d42g clone -q --bare "$src" "$d42_d" || return 1
  d42_0="$(git --git-dir="$d42_d" rev-parse refs/heads/tronc)"
  d42_1="$(d42_suite "$d42_0" 1)" && d42_distant "tronc:$d42_0" "develop:$d42_1" &&
    d42g clone -q "$d42_d" "$d42_p" || return 1 # chemins locaux jetables, aucun réseau
  d42_p="$(cd "$d42_p" && pwd -P)"; cd "$d42_p" || return 1
}
d42_creer() { # d42_creer [--base <valeur>] : le code, puis les sorties mêlées sans les lignes du dossier, de la branche ni de la structure bare
  garde_git d42_creer || return $?
  local r c l; r="$(scripts/worktree-issue.sh creer 001-01 "$@" 2>&1)"; c=$?
  printf '%s' "$c"
  while IFS= read -r l; do
    case "$l" in "dossier : "*|"branche : "*|*"structure bare recommandée"*) ;; *) printf '\n%s' "$l" ;; esac
  done <<<"$r"
}
d42_cree() { printf '0\nbase    : %s  (%s)' "$1" "$2"; } # d42_cree <commit> <base affichée>
d42_retard() { printf '0\nAvertissement : develop a %s commit(s) de retard sur origin/develop ; mettez-la à jour (git %s dans son worktree).\nbase    : %s  (develop)' "$1" pull "$2"; }
d42_inconnue() { printf '64\nBase inconnue : %s' "$1"; }
d42_part_de() { [ "$(git rev-parse -q --verify refs/heads/feat/001-01-x)" = "$1" ] && [ "$(git -C "$d42_p-001-01" rev-parse HEAD)" = "$1" ]; }
d42_rien() { [ -z "$(git for-each-ref refs/heads/feat)" ] && [ ! -e "$d42_p-001-01" ]; }
d42_origine() { git rev-parse -q --verify "refs/remotes/origin/$1"; }
# d42_prepare <ancien|avance> : le distant gagne DEVELOP après le clone. « avance » : un fetch a déjà eu lieu, puis develop avance (sous un système insensible,
# le nouveau commit s'écrit alors dans le fichier de DEVELOP et la valeur compactée d'origin/develop est ancienne). Positionne d42_e, le commit attendu.
d42_prepare() {
  garde_git d42_prepare || return $?
  d42_cas && d42_2="$(d42_suite "$d42_0" 2 variante)" && d42_distant "tronc:$d42_0" "develop:$d42_1" "DEVELOP:$d42_2" || return 1
  d42_e="$d42_1"
  [ "$1" = avance ] || return 0
  git -C "$d42_p" fetch -q origin && d42_e="$(d42_suite "$d42_1" 1)" && d42_distant "tronc:$d42_0" "develop:$d42_e" "DEVELOP:$d42_2"
}
# CA-05 : le distant porte develop et DEVELOP à des commits différents.
for d42o in "" "--base origin/develop" "--base refs/remotes/origin/develop" "--base remotes/origin/develop"; do
  for d42a in ancien avance; do
    d42_prepare "$d42a" || ko "ca05_préalable $d42a" "création impossible"
    d42_nom="${d42o#--base }"; d42_nom="${d42_nom:-origin/develop}"
    d42_att="$(d42_cree "$d42_e" "$d42_nom")"
    # Système insensible, develop avancée : le fetch d'ensemble échoue sur le fichier partagé par les deux suivis, après son avertissement habituel.
    if [ "$d42a" = avance ] && f9_confondus develop DEVELOP; then d42_att=$'0\nAvertissement : fetch impossible, références distantes peut-être anciennes.\n'"${d42_att#*$'\n'}"; fi
    verifier_exact "ca05_creer ${d42o:-sans --base}, distant develop et DEVELOP ($d42a) : la base est le commit de develop du distant" 0 "$d42_att" d42_creer $d42o
    verifier "ca05_creer ${d42o:-sans --base}, distant develop et DEVELOP ($d42a) : la branche créée y pointe" 0 "" d42_part_de "$d42_e"
    verifier "ca05_creer ${d42o:-sans --base}, distant develop et DEVELOP ($d42a) : origin/develop vaut ce commit après la commande" 0 "" test "$(d42_origine develop)" = "$d42_e"
    verifier "ca05_creer ${d42o:-sans --base}, distant develop et DEVELOP ($d42a) : suivi amont sur develop d'origin" 0 "" test "$(git config branch.feat/001-01-x.remote) $(git config branch.feat/001-01-x.merge)" = "origin refs/heads/develop"
  done
done
# Base origin/HEAD visant origin/tronc : même traitement.
d42_cas && git config remote.origin.followRemoteHEAD never && d42_2="$(d42_suite "$d42_0" 2 variante)" && d42_distant "tronc:$d42_0" "TRONC:$d42_2" || ko "ca05_préalable origin/HEAD" "création impossible"
git checkout -q -b travail && git update-ref -d refs/heads/tronc
verifier_exact "ca05_creer sans --base, origin/HEAD vise tronc, distant tronc et TRONC : la base est le commit de tronc du distant" 0 "$(d42_cree "$d42_0" origin/tronc)" d42_creer
verifier "ca05_creer sans --base, origin/HEAD vise tronc, distant tronc et TRONC : origin/tronc vaut ce commit" 0 "" test "$(d42_origine tronc)" = "$d42_0"
d42_cas && git config remote.origin.followRemoteHEAD never && d42_2="$(d42_suite "$d42_0" 2 variante)" && d42_distant "tronc:$d42_0" "TRONC:$d42_2" || ko "ca05_préalable --base origin/HEAD" "création impossible"
verifier_exact "ca05_creer --base origin/HEAD visant tronc, distant tronc et TRONC : la base est le commit de tronc du distant" 0 "$(d42_cree "$d42_0" origin/HEAD)" d42_creer --base origin/HEAD
# La base est le commit reçu : origin/develop remise ailleurs par un autre fetch, juste après sa réécriture, ne la change pas.
d42_cas || ko "ca05_préalable réécriture concurrente" "création impossible"
d42_bin="$(mktemp -d "$racine_tmp/d42bin.XXXXXX")"; d42_git="$(command -v git)"
printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in *"update-ref --no-deref refs/remotes/origin/develop"*) : > "%s/lancee"; "%s" update-ref refs/remotes/origin/develop %s ;; esac\nexit $code\n' "$d42_git" "$d42_bin" "$d42_git" "$d42_0" > "$d42_bin/git"; chmod +x "$d42_bin/git"
verifier_exact "ca05_creer, origin/develop réécrite par un autre juste après la réception : la base reste le commit reçu" 0 "$(d42_cree "$d42_1" origin/develop)" eval 'PATH="$d42_bin:$PATH" d42_creer'
verifier "ca05_creer, origin/develop réécrite par un autre : la réécriture a bien eu lieu, la branche créée pointe sur le commit reçu" 0 "" eval '[ -e "$d42_bin/lancee" ] && d42_part_de "$d42_1"'
# CA-07 : le distant répond et ne porte pas develop (DEVELOP seule, ou rien) ; le clone garde un origin/develop ancien.
for d42v in DEVELOP rien; do
  for d42cas in "origin/HEAD vise tronc" "sans origin/HEAD" "origin/HEAD vise develop" "--base origin/develop" "--base remotes/origin/develop" "--base origin/HEAD"; do
    d42_cas && git config remote.origin.followRemoteHEAD never && git branch main "$d42_0" && d42_2="$(d42_suite "$d42_0" 2 variante)" || ko "ca07_préalable $d42v, $d42cas" "création impossible"
    if [ "$d42v" = DEVELOP ]; then d42_distant "tronc:$d42_0" "DEVELOP:$d42_2"; else d42_distant "tronc:$d42_0"; fi
    d42_args=()
    case "$d42cas" in
      "origin/HEAD vise tronc") d42_att="$(d42_cree "$d42_0" origin/tronc)" ;;
      "sans origin/HEAD") git symbolic-ref --delete refs/remotes/origin/HEAD; d42_att="$(d42_cree "$d42_0" main)" ;;
      "origin/HEAD vise develop") git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop; d42_att="$(d42_cree "$d42_0" main)" ;;
      "--base origin/HEAD") git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop; d42_args=(--base origin/HEAD); d42_att="$(d42_inconnue origin/HEAD)" ;;
      *) d42_args=(--base "${d42cas#--base }"); d42_att="$(d42_inconnue "${d42cas#--base }")" ;;
    esac
    verifier_exact "ca07_creer, distant sans develop ($d42v), $d42cas : origin/develop n'est pas la base" 0 "$d42_att" d42_creer ${d42_args[@]+"${d42_args[@]}"}
    case "$d42cas" in --base*) verifier "ca07_creer, distant sans develop ($d42v), $d42cas : ni branche ni dossier" 0 "" d42_rien ;; esac
  done
done
# CA-06 : l'avertissement de retard compte contre develop du distant, jamais contre DEVELOP.
# d42_local <retard> <commit de DEVELOP : 0 = cinq commits avant develop, 1 = trois commits après> : develop locale en retard de <retard> sur develop du distant, puis le distant gagne DEVELOP.
d42_local() {
  garde_git d42_local || return $?
  local v
  d42_cas && d42_e="$(d42_suite "$d42_1" 5)" && d42_distant "tronc:$d42_0" "develop:$d42_e" && git -C "$d42_p" fetch -q origin && git pack-refs --all || return 1
  if [ "$1" -eq 0 ]; then d42_l="$d42_e"; else d42_l="$(git rev-parse "$d42_e~$1")" || return 1; fi
  git branch --no-track develop "$d42_l" || return 1
  if [ "$2" -eq 0 ]; then v="$d42_1"; else v="$(d42_suite "$d42_e" 3 variante)" || return 1; fi
  d42_distant "tronc:$d42_0" "develop:$d42_e" "DEVELOP:$v"
}
for d42o in "" "--base develop"; do
  d42_local 2 0 || ko "ca06_préalable retard de 2" "création impossible"
  verifier_exact "ca06_creer ${d42o:-sans --base}, develop en retard de 2 et DEVELOP en retard de 5 sur le distant : l'avertissement annonce 2 commits" 0 "$(d42_retard 2 "$d42_l")" d42_creer $d42o
  verifier "ca06_creer ${d42o:-sans --base}, develop en retard de 2 : la branche créée part de develop locale" 0 "" d42_part_de "$d42_l"
  d42_local 0 1 || ko "ca06_préalable à jour" "création impossible"
  verifier_exact "ca06_creer ${d42o:-sans --base}, develop à jour et DEVELOP en avance : aucun avertissement" 0 "$(d42_cree "$d42_e" develop)" d42_creer $d42o
done
# Le distant ne porte plus develop, ou ne répond pas : aucun décompte à partir du suivi gardé en local.
d42_cas && d42_e="$(d42_suite "$d42_1" 2)" && d42_distant "tronc:$d42_0" "develop:$d42_e" && git -C "$d42_p" fetch -q origin && git branch --no-track develop "$d42_1" && d42_distant "tronc:$d42_0" || ko "ca06_préalable distant sans develop" "création impossible"
verifier_exact "ca06_creer, develop locale et suivi ancien en avance, distant sans develop : aucun avertissement" 0 "$(d42_cree "$d42_1" develop)" d42_creer
d42_cas && d42_e="$(d42_suite "$d42_1" 2)" && d42_distant "tronc:$d42_0" "develop:$d42_e" && git -C "$d42_p" fetch -q origin && git branch --no-track develop "$d42_1" && git remote set-url origin "$racine_tmp/d42-absent.git" || ko "ca06_préalable distant injoignable" "création impossible"
verifier_exact "ca06_creer, develop locale et suivi ancien en avance, distant injoignable : l'avertissement de fetch seul" 0 "$(printf '0\nAvertissement : fetch impossible, références distantes peut-être anciennes.\nbase    : %s  (develop)' "$d42_1")" d42_creer
# CA-08 : étiquette develop du distant sur un commit sans rapport ; elle arrive par le fetch d'ensemble, sans effet sur la base ni sur le décompte.
d42_cas && d42_2="$(d42_suite "$d42_0" 1 etiquette)" && d42_e="$(d42_suite "$d42_1" 1)" && d42_distant "tronc:$d42_0" "develop:$d42_e" "autre:$d42_2" && printf '%s refs/tags/develop\n' "$d42_2" >> "$d42_d/packed-refs" &&
  git -C "$d42_p" fetch -q origin && git branch --no-track develop "$d42_1" || ko "ca08_préalable étiquette develop" "création impossible"
verifier "ca08_préalable : le clone porte l'étiquette develop du distant" 0 "" test "$(git rev-parse -q --verify refs/tags/develop)" = "$d42_2"
# Une étiquette apparaît sur le distant juste après le fetch d'ensemble : la réception ciblée ne la rapporte pas.
d42_bin="$(mktemp -d "$racine_tmp/d42bin.XXXXXX")"
printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in "fetch -q origin") printf "%%s refs/tags/tardive\\n" %s >> "%s/packed-refs" ;; esac\nexit $code\n' "$d42_git" "$d42_0" "$d42_d" > "$d42_bin/git"; chmod +x "$d42_bin/git"
d42_tags="$(git for-each-ref refs/tags)"
verifier_exact "ca08_creer, étiquette develop du distant et develop en retard de 1 : l'avertissement annonce 1 commit, la base est la branche" 0 "$(d42_retard 1 "$d42_1")" eval 'PATH="$d42_bin:$PATH" d42_creer'
verifier "ca08_creer : la branche créée part de la branche develop" 0 "" d42_part_de "$d42_1"
verifier "ca08_creer : aucune étiquette supprimée ni ajoutée par la réception ciblée" 0 "" eval 'grep " refs/tags/tardive$" "$d42_d/packed-refs" >/dev/null && [ "$(git for-each-ref refs/tags)" = "$d42_tags" ]'
# CA-09 : distant injoignable : origin/<n> est lue telle quelle, après le seul avertissement de fetch.
for d42o in "" "--base origin/develop" "origin/HEAD"; do
  d42_cas && mv "$d42_d" "$d42_d.supprime" || ko "ca09_préalable ${d42o:-sans --base}" "création impossible"
  d42_nom=origin/develop; d42_e="$d42_1"; d42_args="$d42o"
  if [ "$d42o" = origin/HEAD ]; then
    git update-ref -d refs/remotes/origin/develop; d42_nom=origin/tronc; d42_e="$d42_0"; d42_args=""
  fi
  verifier_exact "ca09_creer ${d42o:-sans --base}, distant supprimé après le clone : avertissement de fetch une seule fois, $d42_nom lue telle quelle, code 0" 0 "$(printf '0\nAvertissement : fetch impossible, références distantes peut-être anciennes.\nbase    : %s  (%s)' "$d42_e" "$d42_nom")" d42_creer $d42_args
  verifier "ca09_creer ${d42o:-sans --base}, distant supprimé : la branche créée y pointe" 0 "" d42_part_de "$d42_e"
done
# Le distant répond et porte la branche, mais la réception ciblée échoue : aucune conclusion non plus, et l'avertissement le dit.
d42_cas || ko "ca09_préalable réception en échec" "création impossible"
d42_bin="$(mktemp -d "$racine_tmp/d42bin.XXXXXX")"
printf '#!/bin/sh\ncase "$*" in *"+refs/heads/develop:refs/factory/"*) exit 128 ;; esac\nexec "%s" "$@"\n' "$d42_git" > "$d42_bin/git"; chmod +x "$d42_bin/git"
verifier_exact "ca09_creer, réception ciblée en échec alors que le distant porte develop : avertissement de fetch, origin/develop lue telle quelle" 0 "$(printf '0\nAvertissement : fetch impossible, références distantes peut-être anciennes.\nbase    : %s  (origin/develop)' "$d42_1")" eval 'PATH="$d42_bin:$PATH" d42_creer'
# CS-02 : avant et après, les références ne diffèrent que par origin/develop (base reçue) et la branche de l'issue ; le dossier est créé.
# d42_cs02 <base locale | base origin> <retard : 0 ou 1> : develop du distant avance de <retard> après le clone ; étiquettes et branches locales en place.
d42_cs02() {
  garde_git d42_cs02 || return $?
  d42_cas && git tag v1 "$d42_0" && d42g tag -a -m annotée v2 "$d42_1" && git branch autre "$d42_0" || return 1
  if [ "$1" = "base locale" ]; then git branch --no-track develop "$d42_1" || return 1; fi
  d42_e="$d42_1"
  [ "$2" -eq 0 ] || { d42_e="$(d42_suite "$d42_1" 1)" && d42_distant "tronc:$d42_0" "develop:$d42_e"; }
}
d42_autres() { git for-each-ref --format='%(refname) %(objectname)' | grep -v -E '^refs/(remotes/origin/develop|heads/feat/001-01-x) '; }
for d42b in "base locale" "base origin"; do
  for d42r in 0 1; do
    d42_cs02 "$d42b" "$d42r" || ko "cs02_préalable $d42b, retard $d42r" "création impossible"
    d42_avant="$(d42_autres)"; d42_att="$(d42_cree "$d42_e" origin/develop)"
    if [ "$d42b" = "base locale" ]; then
      d42_att="$(d42_cree "$d42_1" develop)"; [ "$d42r" -eq 0 ] || d42_att="$(d42_retard 1 "$d42_1")"
    fi
    verifier_exact "cs02_creer, $d42b, retard $d42r : sortie et base" 0 "$d42_att" d42_creer
    verifier "cs02_creer, $d42b, retard $d42r : aucune autre référence changée (étiquettes, branches locales, autres suivis)" 0 "" test "$(d42_autres)" = "$d42_avant"
    verifier "cs02_creer, $d42b, retard $d42r : origin/develop vaut le commit de develop du distant" 0 "" test "$(d42_origine develop)" = "$d42_e"
    verifier "cs02_creer, $d42b, retard $d42r : aucune référence temporaire de réception" 0 "" test -z "$(git for-each-ref refs/factory)"
    verifier "cs02_creer, $d42b, retard $d42r : la branche de l'issue et son dossier sont créés" 0 "" test -d "$d42_p-001-01" -a -n "$(git rev-parse -q --verify refs/heads/feat/001-01-x)"
  done
done
# CS-02 : develop du distant avance entre le fetch d'ensemble et la réception : la base et origin/develop sont le commit reçu.
d42_cas && d42_e="$(d42_suite "$d42_1" 1)" || ko "cs02_préalable avance après le fetch d'ensemble" "création impossible"
d42_bin="$(mktemp -d "$racine_tmp/d42bin.XXXXXX")"
printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in "fetch -q origin") printf "%%s refs/heads/develop\\n%%s refs/heads/tronc\\n" %s %s > "%s/packed-refs" ;; esac\nexit $code\n' "$d42_git" "$d42_e" "$d42_0" "$d42_d" > "$d42_bin/git"; chmod +x "$d42_bin/git"
verifier_exact "cs02_creer, develop du distant avancée après le fetch d'ensemble : la base est le commit reçu par la réception ciblée" 0 "$(d42_cree "$d42_e" origin/develop)" eval 'PATH="$d42_bin:$PATH" d42_creer'
verifier "cs02_creer, develop du distant avancée après le fetch d'ensemble : origin/develop réécrite avec ce commit, la branche créée y pointe" 0 "" eval '[ "$(d42_origine develop)" = "$d42_e" ] && d42_part_de "$d42_e"'
# CS-02 : arrêt juste après la réception ciblée : la référence temporaire ne reste pas.
d42_cas || ko "cs02_préalable arrêt pendant la réception" "création impossible"
d42_bin="$(mktemp -d "$racine_tmp/d42bin.XXXXXX")"
printf '#!/bin/sh\n"%s" "$@"; code=$?\ncase "$*" in *"+refs/heads/develop:refs/factory/"*) [ -e "%s/lancee" ] || { : > "%s/lancee"; kill -TERM $PPID; } ;; esac\nexit $code\n' "$d42_git" "$d42_bin" "$d42_bin" > "$d42_bin/git"; chmod +x "$d42_bin/git"
verifier "cs02_creer arrêté pendant la réception : l'arrêt a bien eu lieu, aucune référence temporaire ne reste" 0 "" eval 'PATH="$d42_bin:$PATH" d42_creer >/dev/null 2>&1; [ -e "$d42_bin/lancee" ] && [ -z "$(git for-each-ref refs/factory)" ]'
fi
# PRD 027, issue 027-03 : en-tête, version, CHANGELOG, UPGRADE (CA-10) et fichiers touchés par le besoin (CS-04).
if section "worktree-issue.sh : documentation, version et périmètre du PRD 027 (issue 027-03)" \
  backlog.md docs/issues/ docs/x.md factory/CHANGELOG.md factory/UPGRADE.md factory/VERSION factory/init-projet.sh factory/prompts/developer.md factory/sync.sh factory/scripts/criteres-sans-test.sh factory/scripts/lib-issues.sh factory/scripts/tests/* factory/scripts/worktree-issue.sh scripts/criteres-sans-test.sh scripts/worktree-issue.sh; then
d27_dit() { # d27_dit <texte> <phrase>... : chaque phrase y figure telle quelle (littéral, casse comprise)
  local texte="$1" p; shift
  for p in "$@"; do grep -qF -e "$p" <<<"$texte" || { echo "absent : $p"; return 1; }; done
}
d27_entete="$(lire_depot "$depot" factory/scripts/worktree-issue.sh | awk '/^set -/ { exit } NR > 1 { sub(/^# ? ? ?/, ""); print }')"
verifier "ca10_en_tete_creer_refuse_la_variante_de_casse" 0 "" d27_dit "$d27_entete" "creer : une branche locale existante ne diffère de celle de l'issue que par la casse (la branche exacte existante garde « existe déjà »)"
verifier "ca10_en_tete_nettoyer_refuse_quand_seule_la_variante_existe" 0 "" d27_dit "$d27_entete" "nettoyer : seule une branche qui n'en diffère que par la casse existe"
verifier "ca10_en_tete_le_prefixe_refs_ou_heads_est_invalide" 0 "" d27_dit "$d27_entete" "Un champ \`branche:\` qui commence par \`refs/\` ou \`heads/\` (casse ignorée) est invalide (code 64)."
verifier "ca10_en_tete_le_dossier_cible_lien_symbolique_est_refuse" 0 "" d27_dit "$d27_entete" "creer et nettoyer : le dossier cible est un lien symbolique (même pendant)"
verifier "ca10_en_tete_le_worktree_detache_au_chemin_inattendu_est_refuse" 0 "" d27_dit "$d27_entete" "nettoyer : un worktree détaché est enregistré sous un autre chemin que le dossier attendu"
verifier "ca10_en_tete_ces_refus_valent_meme_avec_force" 0 "" d27_dit "$d27_entete" "Refus (code 1, rien n'est créé, déplacé ni supprimé, même avec --force)"
verifier "ca10_en_tete_dit_comment_la_fusion_sur_origin_est_lue" 0 "" d27_dit "$d27_entete" "nettoyer ne lit origin/<base> qu'après un fetch de cette seule branche, réécrite avec le commit reçu" "distant injoignable ou branche absente du distant : aucune conclusion à partir d'origin"
verifier "ca10_en_tete_distant_injoignable_et_base_origin_reseau_ou_force" 0 "" d27_dit "$d27_entete" "Une base locale (develop, ou main et master sans origin/HEAD) reste lue ; quand la base est « origin/… » (origin/develop sans develop locale, ou la branche d'origin/HEAD), il faut le réseau ou --force."
verifier "ca10_en_tete_imitations_et_branche_par_defaut_master" 0 "" d27_dit "$d27_entete" "Une base « origin/… » qui imite main, master ou develop (casse, ſ, ﬅ, ﬆ), par exemple une branche par défaut \`Master\`, \`Main\` ou \`Develop\`, n'est jamais lue : seul --force passe."
verifier "ca10_en_tete_la_limite_des_noms_hors_ascii" 0 "" d27_dit "$d27_entete" "Limite : une branche locale existante au nom hors ASCII que le système de fichiers confond avec un nom ASCII (\`feat/ſy\` et \`feat/sy\` sous APFS) n'est pas détectée."
d27_p="$(nouveau_projet)"; git -C "$d27_p" init -q .
d27_usage() { (cd "$d27_p" && scripts/worktree-issue.sh danser 2>&1); } # projet jetable : en copie propre, le dépôt n'a pas de .git
verifier "ca10_usage_affiche_l_en_tete_entier_sans_le_code" 0 "" eval 'u="$(d27_usage)"; grep -qF "Code de sortie : " <<<"$u" && grep -qF "n'\''est pas détectée." <<<"$u" && ! grep -qF "set -uo" <<<"$u"'
d27_version="$(lire_depot "$depot" factory/VERSION | head -n1)"
d27_cl="$(lire_depot "$depot" factory/CHANGELOG.md | awk '/^## 1\.41\.0$/ { p = 1; next } /^## / { p = 0 } p')"
d27_up="$(lire_depot "$depot" factory/UPGRADE.md | awk '/^## .*\(1\.41\.0\)$/ { p = 1; next } /^## / { p = 0 } p')"
verifier "ca10_changelog_et_upgrade_distant_injoignable_reseau_ou_force_quand_la_base_est_origin" 0 "" eval 'for z in "$d27_cl" "$d27_up"; do d27_dit "$z" "quand la base est \`origin/…\`, il faut le réseau ou \`--force\`" "branche par défaut \`Master\`, \`Main\` ou \`Develop\`" "seul \`--force\` passe" || exit 1; done'
verifier "ca10_plus_de_conseil_faux_sur_la_base_locale" 0 "" eval '! grep -qF -e "mettez la base locale à jour" -e "(la base locale reste lue)" <<<"$d27_cl$d27_up$d27_entete"'
verifier "ca10_version_au_moins_1_41_0" 0 "" plus_recente_ou_egale "$d27_version" 1.41.0
verifier "ca10_changelog_1_41_0_decrit_le_changement" 0 "" d27_dit "$d27_cl" "F-20" "PRD 027" "n'en diffère que par la casse" "\`refs/\` ou \`heads/\`" "lien symbolique" "worktree détaché" "\`init-projet.sh\` n'écrit jamais à travers un lien symbolique" \
  "tout fichier \`.md\` en lien symbolique sous \`.claude/agents\` est refusé, même un agent que la factory n'écrit pas" "\`MASTER\`" "\`maſter\`" "Changement de comportement" "factory/UPGRADE.md"
verifier "ca10_changelog_1_41_0_precede_1_40_0" 0 "" test "$(lire_depot "$depot" factory/CHANGELOG.md | grep -E '^## ' | grep -A1 -x -F '## 1.41.0' | tr '\n' ' ')" = "## 1.41.0 ## 1.40.0 "
verifier "ca10_upgrade_1_41_0_decrit_le_changement_et_la_migration" 0 "" d27_dit "$d27_up" "Changement de comportement" "distant injoignable" "tout fichier \`.md\` en lien symbolique sous \`.claude/agents\` est refusé, même un agent que la factory n'écrit pas" "code 1" "remplacez \`factory/\`"
# Fichiers modifiés par les commits du besoin, lus dans l'historique (sans historique : sans objet ; la suite avec historique le fait)
d27_historique() { depot_git "$depot" && git -C "$depot" rev-parse -q --verify develop >/dev/null; }
d27_fichiers() {
  local m b r
  r="$(git -C "$depot" log --merges --format=%H --grep="^Merge branch '[a-z]*/027-0" | while read -r m; do echo "$m^1..$m^2"; done)"
  b="$(git -C "$depot" rev-parse --abbrev-ref HEAD)"
  case "$b" in */027-03-*) r="$r $(git -C "$depot" merge-base develop HEAD)..HEAD" ;; esac
  for m in $r; do git -C "$depot" log --no-merges --format= --name-only "$m"; done | grep -v '^$' | LC_ALL=C sort -u
}
d27_hors_perimetre() { # filtre : les fichiers que CS-04 ne permet pas
  local f; while IFS= read -r f; do
    case "$f" in factory/scripts/worktree-issue.sh|factory/init-projet.sh|factory/scripts/tests/*|docs/*|factory/VERSION|factory/CHANGELOG.md|factory/UPGRADE.md|backlog.md) ;; *) echo "$f" ;; esac
  done
}
verifier "cs04_le_filtre_voit_un_prompt_une_regle_de_refus_et_un_autre_script" 0 "" test "$(printf '%s\n' factory/prompts/developer.md .claude/settings.json factory/sync.sh factory/init-projet.sh docs/x.md backlog.md | d27_hors_perimetre | tr '\n' ' ')" = "factory/prompts/developer.md .claude/settings.json factory/sync.sh "
d27_perimetre() { d27_historique || return 0; local h; h="$(d27_fichiers | d27_hors_perimetre)"; [ -z "$h" ] || { echo "$h"; return 1; }; }
verifier "cs04_les_commits_du_besoin_ne_modifient_que_les_fichiers_permis" 0 "" d27_perimetre
d27_sans_test() { local i s r=0; for i in 027-01 027-02 027-03; do s="$(cd "$depot" && scripts/criteres-sans-test.sh $i)" || r=1; grep -q '^OK ' <<<"$s" || { echo "$s"; r=1; }; done; return $r; }
verifier "ca10_criteres_sans_test_ne_rend_rien_pour_les_issues_du_prd_027" 0 "" d27_sans_test
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
