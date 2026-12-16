#!/usr/bin/env bash
# Tests de factory/scripts/suite-conteneur.sh (un fichier de tests par script testé, PRD 022 ; PRD 035, issues 035-04 et 035-05). Aucun vrai moteur : faux docker et faux podman.
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh
if section "suite-conteneur.sh (image, copie du commit, moteur, repli, verdict, durée, nettoyage, sécurité : PRD 035, issues 035-04 et 035-05)" \
  factory/scripts/suite-conteneur.sh scripts/suite-conteneur.sh factory/docker 'factory/docker*' factory/scripts/tests factory/scripts/lib-config.sh factory/scripts/lib-suite.sh scripts/verify-clean.sh; then
# sct_* : projets jetables et PATH fermé (liens vers les seuls outils nécessaires, puis les faux moteurs) : un vrai docker ou podman de la machine n'est jamais atteignable.
sct_d="$(mktemp -d "$racine_tmp/sct.XXXXXX")" && mkdir "$sct_d/base" "$sct_d/docker" "$sct_d/podman" "$sct_d/tmp" || exit 1
for sct_o in bash sh env git dirname basename awk sed od tr mkdir chmod rm cp ls cut cat grep wc cmp date tail tee mkfifo find sleep touch head; do ln -s "$(command -v "$sct_o")" "$sct_d/base/$sct_o"; done
faux_moteur "$sct_d/docker/docker"; faux_moteur "$sct_d/podman/podman"
sct_git() { garde_git sct_git "$@" || return $?; git -c user.name=g -c user.email=g@g -c commit.gpgsign=false "$@"; }
sct_projet() { # sct_projet : projet jetable commité (dépôt de la factory factice : marqueur, image livrée, suites factices) dans sct_p ; on s'y place
  garde_ecriture sct_projet || return $?
  sct_p="$(nouveau_projet)"; cd "$sct_p" || return 1
  mkdir -p factory/docker factory/scripts/tests && cp "$factory/docker/Dockerfile" factory/docker/Dockerfile 2>/dev/null
  rm -f scripts/verify-clean.sh
  printf '%s\n' '#!/bin/sh' 'echo "verify-clean machine : $*"' 'exit "${FAUX_MACHINE_CODE:-0}"' > scripts/verify-clean.sh
  printf '%s\n' '#!/bin/sh' 'echo "historique machine : $*"' 'exit "${FAUX_MACHINE_CODE:-0}"' > factory/scripts/tests/run.sh
  chmod +x scripts/verify-clean.sh factory/scripts/tests/run.sh
  : > .factory-depot; printf '.env\n.factory.local.conf\n' > .gitignore; echo suivi > suivi.txt
  sct_git init -q -b develop . && sct_git add -A && sct_git commit -qm base
}
# sct <dossiers de faux moteurs, séparés par des espaces> [VARIABLE=valeur...] -- <arguments de suite-conteneur.sh> : sorties dans sct_d/out et sct_d/err, appels dans
# sct_d/appels, captures dans sct_d/cap ; rend le code de la commande
sct() {
  local chemin="" d vars=(); for d in $1; do chemin="$chemin$sct_d/$d:"; done; shift
  while [ "$1" != "--" ]; do vars+=("$1"); shift; done; shift
  rm -rf "$sct_d/cap"; mkdir "$sct_d/cap"; : > "$sct_d/appels"
  env "PATH=$chemin$sct_d/base" "TMPDIR=$sct_d/tmp" "FAUX_JOURNAL=$sct_d/appels" "FAUX_CAPTURE=$sct_d/cap" ${vars[@]+"${vars[@]}"} scripts/suite-conteneur.sh "$@" > "$sct_d/out" 2> "$sct_d/err"
}
sct_attendu() { # sct_attendu <code> <sortie exacte> <erreur exacte> <arguments de sct...>
  local c="$1" o="$2" e="$3" code; shift 3
  sct "$@"; code=$?
  [ "$code" -eq "$c" ] && [ "$(cat "$sct_d/out")" = "$o" ] && [ "$(cat "$sct_d/err")" = "$e" ] && return 0
  echo "code $code ; out : $(head -c 400 "$sct_d/out") ; err : $(head -c 400 "$sct_d/err")"; return 1
}
sct_appels() { local r; r="$(tr '\n' '|' < "$sct_d/appels")"; [ "$r" = "$1" ] || { echo "appels : $r"; return 1; }; }

# CA-13 : construire
sct_projet
verifier "ca13_construire : code 0, la sortie est celle de la construction" 0 "" sct_attendu 0 "construction factice" "" docker -- construire
verifier "ca13_construire : un seul appel build, sur le Dockerfile de factory/docker, dont le dossier est le seul contexte" 0 "" sct_appels "docker info|docker build -t factory-suite:local -f Dockerfile .|"
verifier "ca13_construire : une variable de la machine n'entre pas dans les arguments de build" 0 "" sct_attendu 0 "construction factice" "" docker DOCKER_BUILD_ARGS=--no-cache FAKE_TOKEN=secret-essai -- construire
verifier "ca13_construire avec cette variable : mêmes arguments" 0 "" sct_appels "docker info|docker build -t factory-suite:local -f Dockerfile .|"
verifier "ca13_construire : un échec de la construction donne le code 1" 0 "" sct_attendu 1 "construction factice" "" docker FAUX_BUILD=17 -- construire
verifier "ca13_construire sans moteur utilisable : refus, code 1" 0 "" sct_attendu 1 "" "SUITE REFUSÉE : aucun moteur utilisable (docker ou podman)" docker FAUX_DOCKER_INFO=1 -- construire
mv factory/docker/Dockerfile "$sct_d/Dockerfile.cible"; ln -s "$sct_d/Dockerfile.cible" factory/docker/Dockerfile
verifier "ca13_construire : un Dockerfile remplacé par un lien symbolique est refusé" 0 "" sct_attendu 1 "" "SUITE REFUSÉE : factory/docker/Dockerfile absent ou non sûr" docker -- construire
verifier "ca13_lien symbolique : aucun appel au moteur" 0 "" sct_appels ""
mv factory/docker factory/docker.vrai; ln -s docker.vrai factory/docker; rm factory/docker.vrai/Dockerfile; cp "$sct_d/Dockerfile.cible" factory/docker.vrai/Dockerfile
verifier "ca13_construire : un dossier factory/docker en lien symbolique est refusé" 0 "" sct_attendu 1 "" "SUITE REFUSÉE : factory/docker/Dockerfile absent ou non sûr" docker -- construire
sct_projet
mv factory factory.vrai && ln -s factory.vrai factory || exit 1
verifier "ca13_construire : un dossier factory en lien symbolique est refusé" 0 "" sct_attendu 1 "" "SUITE REFUSÉE : factory/docker/Dockerfile absent ou non sûr" docker -- construire
verifier "ca13_dossier factory en lien symbolique : aucun appel au moteur" 0 "" sct_appels ""

# CA-13 : image absente : avis, puis la suite sur la machine ; jamais de construction implicite
sct_projet
sct_raison="image absente (scripts/suite-conteneur.sh construire)"
sct_avis() { echo "AVIS CONTAINER_SUITE : $1 ; la suite tourne sur la machine (une seule suite à la fois)."; }
verifier "ca13_image absente, verifier : avis exact, SUITE SUR LA MACHINE, puis verify-clean.sh sur la machine" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : $sct_raison
verify-clean machine : " "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 -- verifier
sct_sans_image='docker info|docker image inspect factory-suite:local|docker ps -a --filter name=factory-suite- --format {{.Names}} {{.Label "factory-suite.fin"}}|'
verifier "ca13_image absente, verifier : « image inspect » puis la recherche des restes, sans build ni run" 0 "" sct_appels "$sct_sans_image"
verifier "ca13_image absente : les arguments de build et le code de la suite sur la machine sont ceux d'avant" 0 "" sct_attendu 3 "SUITE SUR LA MACHINE : $sct_raison
verify-clean machine : -- -Dx=1 a b" "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 FAUX_MACHINE_CODE=3 -- verifier -- -Dx=1 "a b"
verifier "ca13_image absente, historique : avis puis factory/scripts/tests/run.sh sur la machine" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : $sct_raison
historique machine : " "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 -- historique
verifier "ca13_image absente, historique : sans build ni run" 0 "" sct_appels "$sct_sans_image"
for sct_args in "" "autre" "construire x" "historique x" "verifier x" "verifier -x"; do
  verifier "ca13_usage « $sct_args » : code 64, aucun appel au moteur" 64 "" sct docker -- $sct_args
  verifier "ca13_usage « $sct_args » : aucun appel" 0 "" sct_appels ""
done
verifier "ca13_configuration invalide : code 64, ni moteur ni suite" 64 "" sct docker FACTORY_CONTAINER_SUITE_ENGINE=rkt -- verifier
verifier "ca13_configuration invalide : aucun appel" 0 "" sct_appels ""

# CA-15 : la copie du commit HEAD. Dépôt avec historique, script exécutable, lien suivi, fichiers ignorés, non suivi (masqué par .git/info/exclude : un non suivi visible
# rend le dossier non propre, refusé plus bas), autre branche, remote avec identifiant, crochet, et une configuration Git « de la machine » hostile.
sct_projet
printf '#!/bin/sh\necho outil\n' > outil; chmod +x outil; ln -s suivi.txt lien; echo deux >> suivi.txt; sct_git add -A; sct_git commit -qm "second commit"
sct_git checkout -qb autre; echo SECRET_ESSAI > autre.txt; sct_git add -A; sct_git commit -qm "hors de HEAD"; sct_autre="$(git rev-parse HEAD)"; sct_git checkout -q develop
echo SECRET_ESSAI > .env; echo '# SECRET_ESSAI' > .factory.local.conf; echo non-suivi.txt >> .git/info/exclude; echo SECRET_ESSAI > non-suivi.txt
sct_git remote add origin "https://qui:SECRET_ESSAI@example.invalid/p.git"
# Étiquettes : les versions vX.Y.Z sont copiées, dont une posée hors de l'historique de HEAD (comme sur main) ; aucune autre forme, sur HEAD ou ailleurs
sct_git checkout -qb publication && sct_git commit -q --allow-empty -m publication && sct_git tag -a v1.0.0 -m "version 1.0.0" && sct_git checkout -q develop || exit 1
sct_git tag v10.20.30 HEAD~1
for sct_t in v1.0 v1.0.0-rc1 v1.0.0.1 v1a.0.0 va.b.c 1.0.0 V2.0.0 essai/v1.0.0 SECRET_ESSAI '$(touch${IFS}marque)'; do sct_git tag "$sct_t" "$sct_autre" || exit 1; done
sct_versions="$(git for-each-ref --format='%(objectname) %(refname)' refs/tags/v1.0.0 refs/tags/v10.20.30)"
printf '#!/bin/sh\n: > "%s/crochet-lance"\n' "$sct_d" > .git/hooks/post-checkout; chmod +x .git/hooks/post-checkout
mkdir -p "$sct_d/gabarit/hooks"; cp .git/hooks/post-checkout "$sct_d/gabarit/hooks/post-checkout"
printf '[user]\n\temail = SECRET_ESSAI@machine\n[init]\n\ttemplateDir = %s\n[core]\n\thooksPath = %s\n\tautocrlf = true\n' "$sct_d/gabarit" "$sct_d/gabarit/hooks" > "$sct_d/gitconfig"
sct_head="$(git rev-parse HEAD)"; sct_log="$(git log --format=%H)"; sct_versionnes="$(git ls-files | LC_ALL=C sort)"
sct_tmp="$(cd "$sct_d/tmp" && pwd -P)"
sct_machine=("GIT_CONFIG_GLOBAL=$sct_d/gitconfig" "GIT_TEMPLATE_DIR=$sct_d/gabarit")
sct_lancer_masque() { ( umask 077; sct docker "${sct_machine[@]}" -- verifier ); }
verifier "ca15_verifier avec image présente : code 0" 0 "" sct_lancer_masque
sct_m="$sct_d/montage"; rm -rf "$sct_m"; mv "$sct_d/cap/montage" "$sct_m" 2>/dev/null
cp "$sct_d/cap/args-run" "$sct_d/args-copie" 2>/dev/null; sct_droits="$(cat "$sct_d/cap/droits-parent" 2>/dev/null)"
sct_gm() { git --git-dir="$sct_m/.git" --work-tree="$sct_m" "$@"; }
verifier_exact "ca15_copie : son HEAD est le commit HEAD du dossier courant" 0 "$sct_head" sct_gm rev-parse HEAD
verifier_exact "ca15_copie : l'historique de HEAD est complet" 0 "$sct_log" sct_gm log --format=%H
verifier_exact "ca15_copie : fichiers extraits identiques au commit (contenu, droit d'exécution, lien)" 0 "" sct_gm status --porcelain
sct_fichiers() { (cd "$sct_m" && find . -path ./.git -prune -o ! -type d -print | sed 's|^\./||' | LC_ALL=C sort); }
verifier_exact "ca15_copie : les fichiers versionnés et eux seuls (ni ignoré ni non suivi)" 0 "$sct_versionnes" sct_fichiers
verifier "ca15_copie : le droit d'exécution et le lien sont gardés" 0 "" test -x "$sct_m/outil" -a -L "$sct_m/lien"
verifier_exact "ca15_copie : aucun secret (.env, configuration locale, URL du remote, étiquette, configuration de la machine)" 1 "" grep -r SECRET_ESSAI "$sct_m"
verifier_exact "ca15_copie : aucun chemin du dossier de travail réel" 1 "" grep -r "$(basename "$sct_p")" "$sct_m"
verifier_exact "ca15_copie : pour seules références les étiquettes de version vX.Y.Z (ni remote, ni branche, ni étiquette d'une autre forme)" 0 "$sct_versions" sct_gm for-each-ref --format='%(objectname) %(refname)'
verifier_exact "ca15_copie : le contrôle des versions de la suite retrouve les étiquettes" 0 "v1.0.0
v10.20.30" sct_gm tag --list 'v[0-9]*.[0-9]*.[0-9]*'
verifier "ca15_copie : un commit d'une autre branche n'y est pas" 128 "" sct_gm cat-file -e "$sct_autre^{commit}"
verifier_exact "ca15_copie : ni crochet ni journal des références" 0 "" sh -c 'ls -d "$1/.git/hooks"/* "$1/.git/logs" 2>/dev/null; true' sh "$sct_m"
verifier "ca15_copie : aucun crochet n'a tourné" 1 "" test -e "$sct_d/crochet-lance"
sct_cles() { git config --file "$sct_m/.git/config" --list --name-only | LC_ALL=C sort | tr '\n' ' '; }
verifier_exact "ca15_copie : la configuration Git ne contient que le nécessaire au dépôt" 0 "core.bare core.filemode core.logallrefupdates core.repositoryformatversion " sct_cles
verifier_exact "ca15_copie : lisible par l'utilisateur 1000 du conteneur même sous umask 077" 0 "" find "$sct_m" \( -type f ! -perm -004 \) -o \( -type d ! -perm -005 \)
verifier_exact "ca15_dossier temporaire : droits 700" 0 "drwx------" echo "$sct_droits"
# Le cas ci-dessus tourne sous umask 077, qui donnerait 700 de lui-même : les droits sont aussi relevés sous des masques ouverts
sct_droits_sous() { ( umask "$1"; sct docker -- verifier ) && cat "$sct_d/cap/droits-parent"; }
for sct_u in 022 000; do
  verifier_exact "ca15_dossier temporaire sous umask $sct_u : droits 700, les autres comptes ne lisent pas la copie" 0 "drwx------" sct_droits_sous "$sct_u"
done
sct_montages() { grep -c '^-v$' "$sct_d/args-copie"; grep -E ':/source' "$sct_d/args-copie" | sed -E "s|factory-suite-[0-9a-f]{12}|factory-suite-X|"; grep -cE '^(--volume|--mount)' "$sct_d/args-copie"; true; }
verifier_exact "ca15_montage : un seul, la copie sous un dossier au nom aléatoire, en lecture seule" 0 "1
$sct_tmp/factory-suite-X/depot:/source:ro
0" sct_montages
verifier_exact "ca15_fin : aucun dossier temporaire ne reste" 0 "" ls -A "$sct_d/tmp"
# Le programme du conteneur, rejoué hors conteneur (les deux chemins remplacés) : copie de travail à lui, puis la commande reçue avec ses arguments
sct_programme="$(awk 'p == "-c" { print; exit } { p = $0 }' "$sct_d/args-copie")"
sct_rejouer() {
  local x="$sct_d/rejeu"; rm -rf "$x"; mkdir "$x"; sct_programme="${sct_programme//\/source/$sct_m}"
  bash -c "${sct_programme//\/travail\/depot/$x/depot}" suite-conteneur sh -c 'pwd -P; printf "[%s]\n" "$@"; git log --oneline | wc -l | tr -d " "' sh -- "a b" '$(touch marque)' || return 1
  [ ! -e "$x/depot/marque" ]
}
verifier_exact "ca15_dans le conteneur : repère de démarrage, puis copie de travail jetable de /source, arguments transmis tels quels" 0 "FACTORY-SUITE-DEMARREE
$(cd "$sct_d" && pwd -P)/rejeu/depot
[--]
[a b]
[\$(touch marque)]
2" sct_rejouer
# Un worktree : la copie est celle de SON HEAD ; des variables Git héritées (crochet) ne détournent rien
sct_git worktree add -q -b feat/x "$sct_d/wt" develop && cd "$sct_d/wt" && echo wt > wt.txt && sct_git add -A && sct_git commit -qm worktree || exit 1
sct_wt="$(git rev-parse HEAD)"
verifier "ca15_worktree, GIT_DIR et GIT_WORK_TREE hérités : code 0" 0 "" sct docker "GIT_DIR=$sct_d/ailleurs" "GIT_WORK_TREE=$sct_d/ailleurs" -- historique
verifier_exact "ca15_worktree : la copie est celle du commit de ce dossier" 0 "$sct_wt" git --git-dir="$sct_d/cap/montage/.git" rev-parse HEAD
# Refus : dossier non propre, aucun commit, hors dépôt, copie impossible. Rien n'est lancé (ni conteneur ni suite sur la machine), rien ne reste.
cd "$sct_p" || exit 1
sct_refus() { # sct_refus <raison> <arguments de sct...> : code 1, message exact, aucun appel « run », dossier temporaire vide
  local m="$1"; shift
  sct_attendu 1 "" "SUITE REFUSÉE : $m" "$@" || return 1
  ! grep -qE '^(docker|podman) run' "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ]
}
sct_sale="arbre Git non propre : commitez ou ignorez ces fichiers"
echo trois >> suivi.txt
verifier "ca15_fichier suivi modifié : refus" 0 "" sct_refus "$sct_sale" docker -- verifier
verifier "ca15_dossier non propre : ni moteur ni suite sur la machine, même sans image" 0 "" sct_refus "$sct_sale" docker FAUX_IMAGE=1 -- historique
sct_git checkout -q suivi.txt; : > nouveau.txt
verifier "ca15_fichier non suivi non ignoré : refus" 0 "" sct_refus "$sct_sale" docker -- historique
sct_git config status.showUntrackedFiles no
verifier "ca15_status.showUntrackedFiles=no : un fichier non suivi est quand même refusé" 0 "" sct_refus "$sct_sale" docker -- historique
sct_git config --unset status.showUntrackedFiles
rm nouveau.txt
cp .git/index "$sct_d/index.sain"; echo illisible > .git/index
sct_illisible() { # état illisible (index corrompu) : code 1, le refus en dernière ligne d'erreur (après celles de Git), ni moteur ni suite
  local code; sct docker -- verifier; code=$?
  [ "$code" -eq 1 ] && [ ! -s "$sct_d/out" ] && [ "$(tail -n 1 "$sct_d/err")" = "SUITE REFUSÉE : $sct_sale" ] && sct_appels "" && return 0
  echo "code $code ; out : $(head -c 300 "$sct_d/out") ; err : $(head -c 300 "$sct_d/err")"; return 1
}
verifier "ca15_git status en échec : refus, jamais pris pour un dossier propre" 0 "" sct_illisible
cp "$sct_d/index.sain" .git/index
verifier "ca15_dossier temporaire inutilisable : refus" 0 "" sct_refus "copie temporaire impossible" docker "TMPDIR=$sct_d/absent" -- verifier
mkdir "$sct_d/a:b"
verifier "ca15_dossier temporaire contenant « : » (il casserait le montage) : refus" 0 "" sct_refus "copie temporaire impossible" docker "TMPDIR=$sct_d/a:b" -- verifier
mkdir "$sct_d/vide" && cd "$sct_d/vide" && git init -q . && ln -s "$sct_p/scripts" scripts && echo scripts >> .git/info/exclude || exit 1
verifier "ca15_aucun commit : refus" 0 "" sct_refus "aucun commit à tester" docker -- verifier
rm -rf .git
verifier "ca15_hors dépôt Git : refus" 0 "" sct_refus "le dossier courant n'est pas dans un dépôt Git" docker -- verifier
cd "$sct_p" || exit 1

# CS-05 : secrets de la machine et noms hostiles
sct_projet
sct_tmp="$(cd "$sct_d/tmp" && pwd -P)"
sct_secrets=(FAKE_TOKEN=secret-essai GITHUB_TOKEN=secret-essai-gh AWS_SECRET_ACCESS_KEY=secret-essai-aws "HOME=$sct_d/maison-secret-essai" \
  HTTP_PROXY=http://u:secret-essai@proxy.invalid https_proxy=http://u:secret-essai@proxy.invalid ALL_PROXY=secret-essai no_proxy=secret-essai)
sct_normaliser() { sed -E -e "s|$sct_tmp|TMP|g" -e 's/factory-suite-[0-9a-f]{12}/factory-suite-X/g' -e 's/factory-suite\.fin=[0-9]+/factory-suite.fin=N/g' "$@"; }
sct_noms() { grep -oE 'factory-suite-[^ /:]+' "$sct_d/appels" | LC_ALL=C sort -u; }
# git refuse un espace dans un nom de branche : les deux noms du critère sont écrits avec ${IFS}
sct_premier=""
for sct_b in 'feat/035-x;touch${IFS}marque' '$(touch${IFS}marque)'; do
  sct_git checkout -qb "$sct_b" || exit 1
  verifier "cs05_branche « $sct_b » et secrets : verifier, code 0" 0 "" sct docker "${sct_secrets[@]}" -- verifier
  verifier_exact "cs05_branche « $sct_b » : aucune valeur de la machine ni nom de branche dans les arguments du moteur" 1 "" grep -E 'secret-essai|035-x|marque|maison' "$sct_d/appels"
  verifier_exact "cs05_branche « $sct_b » : les cinq appels, arguments exacts (nom aléatoire, utilisateur 1000, sans réseau, une variable et des proxys vides, montage ro)" 0 \
    "docker info
docker image inspect factory-suite:local
docker ps -a --filter name=factory-suite- --format {{.Names}} {{.Label \"factory-suite.fin\"}}
docker run --rm --name factory-suite-X --label factory-suite.fin=N --pull=never --user 1000:1000 --network none --cap-drop ALL --security-opt no-new-privileges --pids-limit 4096 --cpus 4 --memory 3g --env FACTORY_EN_CONTENEUR=1 --env http_proxy= --env https_proxy= --env ftp_proxy= --env no_proxy= --env all_proxy= --env HTTP_PROXY= --env HTTPS_PROXY= --env FTP_PROXY= --env NO_PROXY= --env ALL_PROXY= -v TMP/factory-suite-X/depot:/source:ro factory-suite:local bash -c echo FACTORY-SUITE-DEMARREE && cp -R /source /travail/depot && cd /travail/depot && git config core.fileMode true && exec \"\$@\" suite-conteneur scripts/verify-clean.sh
docker rm -f factory-suite-X" sct_normaliser "$sct_d/appels"
  verifier_exact "cs05_branche « $sct_b » : le conteneur et le dossier temporaire ont un seul nom, de la forme factory-suite-<12 hex>" 0 "1" sh -c 'printf "%s\n" "$1" | grep -cxE "factory-suite-[0-9a-f]{12}"' sh "$(sct_noms)"
  verifier "cs05_branche « $sct_b » : le nom change à chaque lancement" 1 "" test "$(sct_noms)" = "$sct_premier"
  sct_premier="$(sct_noms)"
  verifier_exact "cs05_branche « $sct_b » : aucune variable de proxy dans l'environnement du « run » (podman les transmettrait)" 1 "" grep -iE '^[a-z_]*proxy=' "$sct_d/cap/env-run"
  verifier_exact "cs05_branche « $sct_b » : aucun fichier « marque »" 0 "" find "$sct_p" "$sct_d" -name marque
  sct_git checkout -q develop
done
# Docker ajoute de lui-même les proxys de ~/.docker/config.json à un conteneur, sauf pour une variable déjà donnée : chacune est forcée à vide, par les deux moteurs
sct_env() { awk 'p == "--env" { print } { p = $0 }' "$sct_d/cap/args-run"; }
for sct_c in docker podman; do
  verifier "cs05_$sct_c, proxys de la machine : code 0" 0 "" sct "$sct_c" "${sct_secrets[@]}" -- historique
  verifier_exact "cs05_$sct_c : les variables données au conteneur sont FACTORY_EN_CONTENEUR=1 et dix variables de proxy vides" 0 "FACTORY_EN_CONTENEUR=1
http_proxy=
https_proxy=
ftp_proxy=
no_proxy=
all_proxy=
HTTP_PROXY=
HTTPS_PROXY=
FTP_PROXY=
NO_PROXY=
ALL_PROXY=" sct_env
done
verifier "cs05_construire avec les mêmes secrets : code 0" 0 "" sct docker "${sct_secrets[@]}" -- construire
verifier_exact "cs05_construire : aucune valeur de la machine dans les arguments" 1 "" grep -E 'secret-essai|maison' "$sct_d/appels"

# CA-34 : Podman reçoit les mêmes appels que Docker (CA-13 à CA-15) et rend la sortie et le code du conteneur
sct_projet
sct_trace() { # sct_trace <moteur attendu> <dossiers de faux moteurs> [VARIABLE=valeur...] : appels de construire, verifier -- a et historique, moteur et noms normalisés
  local m="$1" dossiers="$2" cmd; shift 2
  for cmd in construire "verifier -- a" historique; do
    sct "$dossiers" "$@" -- $cmd || return 1
    sct_normaliser -e "s/^$m /MOTEUR /" "$sct_d/appels"
  done
}
sct_ref="$(sct_trace docker docker)"
verifier "ca34_référence docker : build, ps, run et rm (deux fois chacun) sont appelés" 0 "" test "$(printf '%s\n' "$sct_ref" | awk '{ print $2 }' | tr '\n' ' ')" = "info build info image ps run rm info image ps run rm "
verifier_exact "ca34_seul un faux podman : les mêmes appels, avec les mêmes arguments" 0 "$sct_ref" sct_trace podman podman
verifier_exact "ca34_CONTAINER_SUITE_ENGINE=podman, les deux présents : les mêmes appels, tous à podman" 0 "$sct_ref" sct_trace podman "docker podman" FACTORY_CONTAINER_SUITE_ENGINE=podman
verifier_exact "ca34_CONTAINER_SUITE_ENGINE=podman : le faux docker n'est jamais appelé" 1 "" grep '^docker ' "$sct_d/appels"
sct_octets() { # sct_octets <code> <sortie du conteneur (printf %b)> <commande> : « SUITE EN CONTENEUR : <nom> » puis la sortie du conteneur octet pour octet, son code
  local code
  sct podman "FAUX_RUN_CODE=$1" "FAUX_RUN_SORTIE=$2" -- "$3"; code=$?
  [ "$code" -eq "$1" ] && [ ! -s "$sct_d/err" ] || { echo "code $code ; err : $(head -c 300 "$sct_d/err")"; return 1; }
  { echo "SUITE EN CONTENEUR : $(sct_noms)"; printf '%b' "$2"; } | cmp - "$sct_d/out"
}
verifier "ca34_podman, verifier : succès, sortie octet pour octet et code 0" 0 "" sct_octets 0 'Tests : TESTS OK : 5 vérifications\nVERIFY OK\n' verifier
verifier "ca34_podman, historique : succès, sortie octet pour octet et code 0" 0 "" sct_octets 0 'TESTS OK : 5 vérifications\n' historique
for sct_c in verifier historique; do
  verifier "ca34_podman, $sct_c : échec, sortie sans saut de ligne final et code 1" 0 "" sct_octets 1 'TESTS EN ECHEC : 2 sur 7\nVERIFY ECHEC (code 1)' "$sct_c"
done
verifier "ca34_historique : la commande donnée au conteneur est la suite avec l'historique" 0 "" grep -qE ' suite-conteneur factory/scripts/tests/run.sh$' "$sct_d/appels"
verifier "ca34_moteur nommé absent du PATH : avis « moteur absent », suite sur la machine" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : moteur absent (docker ou podman)
verify-clean machine : " "$(sct_avis "moteur absent (docker ou podman)")" podman FACTORY_CONTAINER_SUITE_ENGINE=docker -- verifier
verifier "ca34_moteur nommé absent : l'autre n'est jamais appelé" 0 "" sct_appels ""

# Repli et appels du moteur : la suite sur la machine garde l'environnement de l'appelant ; une fonction shell héritée n'est pas le moteur ; un lien n'est pas exécuté
sct_projet
# « POSIX » : toujours disponible (aucune locale à installer, aucun avertissement setlocale) et distincte, comme texte, du « C » que le script ne doit pas imposer
printf '%s\n' '#!/bin/sh' 'echo "locale ${LC_ALL-absente}"' > factory/scripts/tests/run.sh; sct_git commit -qam locale
verifier "ca13_repli : la suite sur la machine reçoit la locale de l'appelant, inchangée" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : $sct_raison
locale POSIX" "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 LC_ALL=POSIX -- historique
for sct_c in construire verifier; do
  verifier "ca34_$sct_c : une fonction shell exportée « docker » ne remplace pas le moteur du PATH" 0 "" sct docker 'BASH_FUNC_docker%%=() { echo detourne >> "$FAUX_JOURNAL"; }' -- "$sct_c"
  verifier_exact "ca34_$sct_c : la fonction n'est jamais appelée" 1 "" grep detourne "$sct_d/appels"
done
mv factory/scripts/tests/run.sh "$sct_d/run.cible"; ln -s "$sct_d/run.cible" factory/scripts/tests/run.sh; sct_git commit -qam lien
verifier "ca13_repli historique : factory/scripts/tests/run.sh en lien symbolique n'est pas exécuté" 0 "" sct_attendu 1 "SUITE SUR LA MACHINE : $sct_raison" "$(sct_avis "$sct_raison")
SUITE REFUSÉE : factory/scripts/tests/run.sh absent ou non sûr" docker FAUX_IMAGE=1 -- historique

# CS-04 et CA-14 : options de sécurité et ressources du conteneur, pour les deux moteurs et les deux suites
sct_projet
sct_options() { # les arguments de « run » avant le montage, sans les « --env » (vérifiés par CS-05), un par ligne
  awk '$0 == "-v" { exit } saute { saute = 0; next } $0 == "--env" { saute = 1; next } { print }' "$sct_d/cap/args-run" | sct_normaliser
}
sct_options_attendues() { # sct_options_attendues <processeurs> <mémoire>
  printf '%s\n' run --rm --name factory-suite-X --label factory-suite.fin=N --pull=never --user 1000:1000 --network none --cap-drop ALL \
    --security-opt no-new-privileges --pids-limit 4096 --cpus "$1" --memory "$2"
}
sct_interdits() { # rien de ce que RG-12 exclut, dans aucun argument de « run »
  grep -E -e '^--privileged' -e '(docker|podman)\.sock' -e '^--env-file' -e '^(--volume|--mount|--device|--cap-add|--pid|--ipc|--userns)(=|$)' -e '^(-p|-P|--publish.*)$' \
    -e '^(host|--network=host|--net=.*)$' -e 'maison' -e "$(basename "$sct_p")" "$sct_d/cap/args-run"
}
sct_montage_ro() { awk 'p == "-v" { n++; if ($0 !~ /:ro$/) ko = 1 } { p = $0 } END { print n + 0, ko + 0 }' "$sct_d/cap/args-run"; }
for sct_c in docker podman; do
  for sct_s in verifier historique; do
    verifier "cs04_$sct_c, $sct_s : code 0" 0 "" sct "$sct_c" "HOME=$sct_d/maison" -- "$sct_s"
    verifier_exact "cs04_$sct_c, $sct_s : un seul appel run" 0 "1" grep -c "^$sct_c run " "$sct_d/appels"
    verifier_exact "cs04_$sct_c, $sct_s : --rm, sans réseau, capacités retirées, no-new-privileges, processus bornés, utilisateur 1000, ressources" 0 "$(sct_options_attendues 4 3g)" sct_options
    verifier_exact "cs04_$sct_c, $sct_s : un seul montage, en lecture seule" 0 "1 0" sct_montage_ro
    verifier_exact "cs04_$sct_c, $sct_s : ni --privileged, socket, fichier d'environnement, volume, port, réseau hôte, HOME ni dossier de travail" 1 "" sct_interdits
  done
done
verifier "ca14_CONTAINER_SUITE_CPUS=2 et MEMORY=1g : code 0" 0 "" sct docker FACTORY_CONTAINER_SUITE_CPUS=2 FACTORY_CONTAINER_SUITE_MEMORY=1g -- verifier
verifier_exact "ca14_ces clés : --cpus 2 et --memory 1g" 0 "$(sct_options_attendues 2 1g)" sct_options

# CA-17 : le verdict du conteneur est propagé octet pour octet, précédé de la seule ligne « SUITE EN CONTENEUR », avec son code
sct_projet
sct_verdict() { # sct_verdict <code> <sortie du conteneur (printf %b)> : comme sct_octets, avec docker et verifier
  local code
  sct docker "FAUX_RUN_CODE=$1" "FAUX_RUN_SORTIE=$2" -- verifier; code=$?
  [ "$code" -eq "$1" ] && [ ! -s "$sct_d/err" ] || { echo "code $code ; err : $(head -c 300 "$sct_d/err")"; return 1; }
  { echo "SUITE EN CONTENEUR : $(sct_noms)"; printf '%b' "$2"; } | cmp - "$sct_d/out"
}
verifier "ca17_succès : SUITE EN CONTENEUR puis la sortie du conteneur, code 0" 0 "" sct_verdict 0 'Tests : TESTS OK : 5 vérifications\nVERIFY OK\n'
verifier "ca17_échec : même chose, code 1, aucune ligne ajoutée" 0 "" sct_verdict 1 'TESTS EN ECHEC : 2 sur 7\nVERIFY ECHEC (code 1)\n'
verifier "ca17_octets quelconques (tabulation, retour chariot, octet non UTF-8, repère répété, ligne vide finale) inchangés" 0 "" sct_verdict 0 'a\tb\r\n\0377\nFACTORY-SUITE-DEMARREE\n  \\n\nVERIFY OK\n\n'
verifier "ca17_autre code de la suite (3) : propagé" 0 "" sct_verdict 3 'sans saut de ligne'
verifier "ca17_la sortie d'erreur du conteneur reste sur la sortie d'erreur" 0 "" sct docker 'FAUX_RUN_ERREUR=attention\n' -- verifier
verifier_exact "ca17_sortie d'erreur exacte" 0 "attention" cat "$sct_d/err"

# CA-16 : conteneur impossible à démarrer : avis, SUITE SUR LA MACHINE, puis la suite sur la machine avec son code et ses lignes
sct_repli() { # sct_repli <raison> <verifier|historique> <dossiers de faux moteurs> [VARIABLE=valeur...]
  local raison="$1" cmd="$2" dossiers="$3" ligne="verify-clean machine : "; shift 3
  [ "$cmd" = verifier ] || ligne="historique machine : "
  sct_attendu 3 "SUITE SUR LA MACHINE : $raison
$ligne" "$(sct_avis "$raison")" "$dossiers" FAUX_MACHINE_CODE=3 "$@" -- "$cmd" && [ -z "$(ls -A "$sct_d/tmp")" ]
}
for sct_c in verifier historique; do
  verifier "ca16_$sct_c, aucun moteur sur le PATH : repli" 0 "" sct_repli "moteur absent (docker ou podman)" "$sct_c" ""
  verifier "ca16_$sct_c, info en échec : repli « démon arrêté »" 0 "" sct_repli "démon arrêté" "$sct_c" "docker podman" FAUX_DOCKER_INFO=1 FAUX_PODMAN_INFO=1
  verifier "ca16_$sct_c, moteur nommé dont le démon est arrêté : repli « démon arrêté »" 0 "" sct_repli "démon arrêté" "$sct_c" "docker podman" FACTORY_CONTAINER_SUITE_ENGINE=podman FAUX_PODMAN_INFO=1
  verifier "ca16_$sct_c, image absente : repli" 0 "" sct_repli "$sct_raison" "$sct_c" docker FAUX_IMAGE=1
  verifier "ca16_$sct_c, run refusé (code 125) avant la suite : repli" 0 "" sct_repli "démarrage du conteneur refusé" "$sct_c" docker FAUX_RUN_REFUS=125
  verifier "ca16_$sct_c, run refusé : le conteneur est quand même supprimé par son nom" 0 "" grep -qE '^docker rm -f factory-suite-[0-9a-f]{12}$' "$sct_d/appels"
done
# Conteneur démarré (repère écrit) puis en échec ou arrêté : jamais de repli, jamais de succès
sct_arrete() { # sct_arrete <code attendu> <sortie attendue après « SUITE EN CONTENEUR » (vide : aucune ligne SUITE EN CONTENEUR si sct_sans=1)> <verifier|historique> [VARIABLE=valeur...]
  local c="$1" o="$2" cmd="$3" code tete; shift 3
  sct docker "$@" -- "$cmd"; code=$?
  tete="SUITE EN CONTENEUR : $(sct_noms)
"; [ -z "${sct_sans:-}" ] || tete=""
  [ "$code" -eq "$c" ] && [ "$(cat "$sct_d/out")" = "$tete$o" ] && [ ! -s "$sct_d/err" ] && [ -z "$(ls -A "$sct_d/tmp")" ] && return 0
  echo "code $code ; out : $(head -c 400 "$sct_d/out") ; err : $(head -c 400 "$sct_d/err")"; return 1
}
for sct_c in verifier historique; do
  verifier "ca16_$sct_c, conteneur démarré qui rend 1 : code 1, sa sortie seule, aucun repli" 0 "" sct_arrete 1 "rouge" "$sct_c" FAUX_RUN_CODE=1 'FAUX_RUN_SORTIE=rouge\n'
  verifier "ca16_$sct_c, code 137 : conteneur arrêté, code 1" 0 "" sct_arrete 1 "partiel
SUITE ECHEC : conteneur arrêté (code 137)" "$sct_c" FAUX_RUN_CODE=137 'FAUX_RUN_SORTIE=partiel\n'
  verifier "ca16_$sct_c, ligne coupée puis 137 : SUITE ECHEC sur sa propre ligne" 0 "" sct_arrete 1 "coupé
SUITE ECHEC : conteneur arrêté (code 137)" "$sct_c" FAUX_RUN_CODE=137 'FAUX_RUN_SORTIE=coupé'
  verifier "ca16_$sct_c, disparition (le client rend 125 après le démarrage) : conteneur arrêté, aucun repli" 0 "" sct_arrete 1 "SUITE ECHEC : conteneur arrêté (code 125)" "$sct_c" FAUX_RUN_CODE=125 FAUX_RUN_SORTIE=
  verifier "ca16_$sct_c, code 0 sans ligne de succès : échec" 0 "" sct_arrete 1 "presque
SUITE ECHEC : code 0 sans ligne de succès" "$sct_c" 'FAUX_RUN_SORTIE=presque\n'
done
verifier "ca16_verifier : la ligne de succès de l'autre suite ne compte pas" 0 "" sct_arrete 1 "TESTS OK : 5 vérifications
SUITE ECHEC : code 0 sans ligne de succès" verifier 'FAUX_RUN_SORTIE=TESTS OK : 5 vérifications\n'
verifier "ca16_historique : un succès partiel n'est pas un succès" 0 "" sct_arrete 1 "TESTS PARTIELS OK : 5 vérifications
SUITE ECHEC : code 0 sans ligne de succès" historique 'FAUX_RUN_SORTIE=TESTS PARTIELS OK : 5 vérifications\n'
verifier "ca16_verifier : VERIFY OK suivi d'une autre ligne n'est pas un succès" 0 "" sct_arrete 1 "VERIFY OK
après
SUITE ECHEC : code 0 sans ligne de succès" verifier 'FAUX_RUN_SORTIE=VERIFY OK\naprès\n'
sct_sans=1
verifier "ca16_client tué avant le repère (137) : le démarrage a pu avoir lieu, aucun repli" 0 "" sct_arrete 1 "SUITE ECHEC : conteneur arrêté (code 137)" verifier FAUX_RUN_REFUS=137
verifier "ca16_code 0 sans repère : jamais un succès, aucun repli" 0 "" sct_arrete 1 "SUITE ECHEC : conteneur arrêté (code 0)" verifier FAUX_RUN_REFUS=0
sct_sans=""
# Bornes des codes : 127 est le dernier code d'une commande, 128 le premier d'un conteneur tué ; avec et sans repère de démarrage
verifier "ca16_code 127 après le démarrage : code de la suite, propagé sans ligne ajoutée" 0 "" sct_arrete 127 "rouge" verifier FAUX_RUN_CODE=127 'FAUX_RUN_SORTIE=rouge\n'
verifier "ca16_code 128 après le démarrage : conteneur arrêté, code 1" 0 "" sct_arrete 1 "rouge
SUITE ECHEC : conteneur arrêté (code 128)" verifier FAUX_RUN_CODE=128 'FAUX_RUN_SORTIE=rouge\n'
for sct_n in 1 127; do
  verifier "ca16_code $sct_n sans repère : démarrage refusé, repli" 0 "" sct_repli "démarrage du conteneur refusé" verifier docker "FAUX_RUN_REFUS=$sct_n"
done
sct_sans=1
verifier "ca16_code 128 sans repère : aucun repli" 0 "" sct_arrete 1 "SUITE ECHEC : conteneur arrêté (code 128)" verifier FAUX_RUN_REFUS=128
sct_sans=""
# Projet autre que la factory (pas de .factory-depot, ou un lien à sa place) : repli sans contacter le moteur ; « historique » y est la suite complète du projet
sct_git rm -q .factory-depot; printf '%s\n' 'echo "suite du projet"; exit 3' > .factory-verify; sct_git add -A; sct_git commit -qm projet
sct_raison_projet="projet autre que la factory"
verifier "ca16_projet sans .factory-depot, verifier : repli" 0 "" sct_repli "$sct_raison_projet" verifier docker
verifier "ca16_projet sans .factory-depot : le moteur n'est pas appelé" 0 "" sct_appels ""
verifier "ca16_projet sans .factory-depot, historique : la commande de suite complète du projet, son code" 0 "" sct_attendu 3 "SUITE SUR LA MACHINE : $sct_raison_projet
suite du projet" "$(sct_avis "$sct_raison_projet")" docker -- historique
ln -s suivi.txt .factory-depot; sct_git add -A; sct_git commit -qm lien
verifier "ca16_.factory-depot en lien symbolique : le projet n'est pas la factory" 0 "" sct_repli "$sct_raison_projet" verifier docker
rm .factory-depot; : > .factory-verify; sct_git add -A; sct_git commit -qm vide
verifier "ca16_.factory-verify à la première ligne vide, historique : code 64, jamais un succès" 64 "" sct docker -- historique
sct_git rm -q .factory-verify; sct_git commit -qm sans-commande
verifier "ca16_projet sans aucune commande de suite complète, historique : code 64, aucun succès" 0 "" sct_attendu 64 "SUITE SUR LA MACHINE : $sct_raison_projet" "$(sct_avis "$sct_raison_projet")
Aucune commande de suite complète : créez .factory-verify (une ligne) ou définissez COMMANDE_VERIFY." docker -- historique

# CA-14 : durée maximale. Un faux « sleep » abrège la seule attente de cette durée (en secondes), et note qu'elle a été demandée : une minute simulée.
# PRD 040 (CA-06) : aucune durée n'est jugée. Les attentes que le code juste arrête (FAUX_DUREE_LONGUE : la durée maximale, qui donne aussi le feu vert au faux conteneur ;
# FAUX_SANS_FIN : durées en secondes) ne finissent pas seules ; à la limite de sécurité, 120 s au moins, un double laisse une trace d'abandon que chaque cas refuse
# (.abandon : le faux conteneur ; .abandon-attente : une attente). « .fin » libère les doubles après un cas interrompu (CS-02).
sct_projet
mkdir "$sct_d/temps"; sct_dormir="$(command -v sleep)"
cat > "$sct_d/temps/sleep" <<XEOF
#!/bin/sh
jusqu_a() { # jusqu_a <fichier> : l'attend, jusqu'à la libération (.fin) ou à la limite de sécurité (trace d'abandon)
  i=0
  while [ ! -e "\$1" ]; do
    [ ! -e "\$FAUX_RUN_ATTENTE.fin" ] || exit 1
    [ "\$i" -lt 2400 ] || { : > "\$FAUX_RUN_ATTENTE.abandon-attente"; exit 1; }
    '$sct_dormir' 0.05; i=\$((i + 1))
  done
}
if [ "\$1" = "\${FAUX_DUREE:-}" ]; then
  echo "\$PPID" > "\$FAUX_RUN_ATTENTE.minuteur"; jusqu_a "\${FAUX_TERME:-\$FAUX_RUN_ATTENTE.pret}"; exit 0
fi
sans_fin=""
case " \${FAUX_SANS_FIN:-} " in *" \$1 "*) echo "\$\$" > "\$FAUX_RUN_ATTENTE.arme-\$1"; sans_fin=1 ;; esac
if [ "\$1" = "\${FAUX_DUREE_LONGUE:-}" ]; then echo "\$\$" > "\$FAUX_RUN_ATTENTE"; sans_fin=1; fi
if [ -n "\$sans_fin" ]; then [ ! -e "\$FAUX_RUN_ATTENTE.abandon-attente" ] || exit 1; jusqu_a "\$FAUX_RUN_ATTENTE.jamais"; exit 0; fi
if [ "\$1" = "\${FAUX_BORNE:-}" ]; then
  i=0; while [ ! -e "\$FAUX_MUET_TRACE.pret" ]; do [ "\$i" -lt 2400 ] || exit 1; '$sct_dormir' 0.05; i=\$((i + 1)); done; rm -f "\$FAUX_MUET_TRACE.pret"; exit 0
fi
exec '$sct_dormir' "\$@"
XEOF
chmod +x "$sct_d/temps/sleep"
sct_att="$sct_d/attente"
sct_neuf() { rm -f "${sct_att:?}" "${sct_att:?}".*; }
sct_mort() { processus_fini "$(cat "$1")"; } # sct_mort <fichier du numéro de processus>
sct_numero_lu() { # sct_numero_lu <fichier> : le numéro d'un processus vivant, noté par un double ; sinon échec de préparation, aucun signal à envoyer
  local n; n="$(cat "$1" 2>/dev/null)"
  [[ "$n" =~ ^[1-9][0-9]*$ ]] && kill -0 "$n" 2>/dev/null || { echo "préparation : aucun processus vivant noté dans ${1##*/}" >&2; return 1; }
  echo "$n"
}
sct_sans_abandon() {
  [ ! -e "$sct_att.abandon" ] || { echo "le faux conteneur a abandonné à sa limite de sécurité : il a été attendu au lieu d'être arrêté"; return 1; }
  [ ! -e "$sct_att.abandon-attente" ] || { echo "une attente a abandonné à sa limite de sécurité : elle a été attendue au lieu d'être arrêtée"; return 1; }
}
sct_duree() { # sct_duree <minutes> <secondes attendues> [VARIABLE=valeur...] : le faux conteneur ne finit pas ; verdict, suppression par le nom, rien ne reste, sans attendre le faux conteneur
  local min="$1" s="$2" code nom; shift 2; sct_neuf
  sct "temps docker" "FAUX_DUREE=$s" "FAUX_RUN_ATTENTE=$sct_att" 'FAUX_RUN_SORTIE=partiel\n' ${min:+"FACTORY_CONTAINER_SUITE_TIMEOUT=$min"} "$@" -- verifier; code=$?
  nom="$(sct_noms)"
  sct_sans_abandon || return 1
  [ "$code" -eq 1 ] && [ "$(cat "$sct_d/out")" = "SUITE EN CONTENEUR : $nom
partiel
SUITE ECHEC : durée maximale dépassée" ] && [ ! -s "$sct_d/err" ] && grep -qx "docker rm -f $nom" "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ] \
    && sct_mort "$sct_att.pid" && return 0
  echo "code $code ; out : $(head -c 300 "$sct_d/out") ; err : $(head -c 300 "$sct_d/err")"; return 1
}
verifier "ca14_ca06_CONTAINER_SUITE_TIMEOUT=1 dépassé : rm -f, SUITE ECHEC : durée maximale dépassée, code 1" 0 "" sct_duree 1 60
verifier "ca14_ca06_défaut : la durée maximale est de 60 minutes" 0 "" sct_duree "" 3600
verifier "ca14_ca06_suppression sans effet : le client du moteur est tué, même verdict" 0 "" sct_duree 1 60 FAUX_RM_SANS_EFFET=1
sct_sans_reste() { # sct_sans_reste [VARIABLE=valeur...] : une suite finie dans les temps : code 0, et l'attente de la durée maximale est arrêtée avec elle
  sct_neuf; sct "temps docker" FAUX_DUREE_LONGUE=3600 "FAUX_RUN_ATTENTE=$sct_att" "$@" -- verifier && sct_sans_abandon && sct_mort "$sct_att"
}
verifier "ca14_suite finie à temps : aucune attente ne reste" 0 "" sct_sans_reste
sct_term_perdu() { # TERM ignoré à l'entrée : aucun processus fils ne peut le recevoir, comme celui que bash 5 perd s'il arrive à la création du fils ; 20 : borne des appels au moteur
  ( trap '' TERM; sct_sans_reste FAUX_SANS_FIN=20 ) && [ ! -s "$sct_d/err" ] && return 0
  echo "err : $(head -c 300 "$sct_d/err")"; return 1
}
verifier "ca14_ca06_TERM perdu par un fils : ni la durée maximale ni la borne des appels au moteur ne sont attendues, aucune attente ne reste" 0 "" sct_term_perdu
# Lanceur lancé en arrière-plan (sct_pid), signaux remis par défaut (un arrière-plan ignore INT). Les durées maximales (60 et 3600 s) ne finissent pas seules.
sct_perl="$(command -v perl)"
sct_demarrer() { # sct_demarrer <verifier|historique> [VARIABLE=valeur...]
  local cmd="$1"; shift; sct_neuf; rm -f "${sct_d:?}/terme"; : > "$sct_d/appels"
  env "PATH=$sct_d/temps:$sct_d/docker:$sct_d/base" "TMPDIR=$sct_d/tmp" "FAUX_JOURNAL=$sct_d/appels" "FAUX_RUN_ATTENTE=$sct_att" "$@" \
    "$sct_perl" -e '$SIG{HUP} = $SIG{INT} = $SIG{TERM} = "DEFAULT"; exec @ARGV' scripts/suite-conteneur.sh "$cmd" > "$sct_d/out" 2> "$sct_d/err" &
  sct_pid=$!
}
sct_arreter() { # sct_arreter : après un cas interrompu, rien ne reste (CS-02) : doubles libérés, lanceur (processus de ce test) terminé
  local attente_securite=2400
  : > "$sct_att.fin"; kill -CONT "$sct_pid" 2>/dev/null; kill -TERM "$sct_pid" 2>/dev/null
  attendre_securite "la fin du lanceur après TERM" processus_fini "$sct_pid" || kill -KILL "$sct_pid" 2>/dev/null
  : > "$sct_att"; wait "$sct_pid" 2>/dev/null
}
sct_attendre() { # sct_attendre <ce qui est attendu> <commande...> : attendre_securite ; à l'expiration, le lanceur et ses doubles sont arrêtés
  attendre_securite "$@" && return 0
  sct_arreter; return 1
}
# Lanceur tué par KILL (aucun nettoyage possible) : le minuteur lui survit ; le terme de la durée n'arrive qu'après sa mort
sct_tue() { # sct_tue [VARIABLE=valeur...] : KILL pendant que le faux conteneur attend, puis terme ; réussit quand le conteneur est supprimé par son nom
  sct_demarrer verifier FACTORY_CONTAINER_SUITE_TIMEOUT=1 FAUX_DUREE=60 "FAUX_TERME=$sct_d/terme" "$@"
  sct_attendre "préparation : le faux conteneur attend" test -e "$sct_att.pret" || return 1
  kill -KILL "$sct_pid"; wait "$sct_pid" 2>/dev/null
  ! grep -q '^docker rm ' "$sct_d/appels" || { sct_arreter; echo "suppression avant le terme"; return 1; }
  : > "$sct_d/terme"
  sct_attendre "la suppression du conteneur par son nom" grep -qx "docker rm -f $(sct_noms)" "$sct_d/appels"
}
sct_survie() { sct_tue && sct_attendre "la mort du client du moteur" sct_mort "$sct_att.pid" && sct_sans_abandon; }
verifier "ca14_lanceur tué par KILL : au terme de la durée, le conteneur est quand même supprimé par son nom" 0 "" sct_survie
sct_numero() { # le client vit encore après le terme : son numéro, que plus personne ne garde (il a pu être réattribué), n'est pas visé
  sct_tue FAUX_RM_SANS_EFFET=1 || return 1
  sct_attendre "la fin du minuteur" processus_fini "$(cat "$sct_att.minuteur")" || return 1
  : > "$sct_att"; sct_attendre "la fin du client du moteur" sct_mort "$sct_att.pid" || return 1
  [ -e "$sct_att.libere" ] || { echo "client tué par son numéro après la mort du lanceur"; return 1; }
}
verifier "ca14_lanceur tué par KILL : le minuteur ne tue aucun processus par son numéro" 0 "" sct_numero
rm -rf "${sct_d:?}/tmp"; mkdir "$sct_d/tmp"

# CA-18 : HUP, INT ou TERM pendant que le conteneur attend : conteneur supprimé par son nom, client arrêté, copie supprimée, code du signal
sct_signal() { # sct_signal <signal> <code attendu> <verifier|historique>
  local code nom
  sct_demarrer "$3" FAUX_SANS_FIN=3600
  sct_attendre "préparation : le faux conteneur attend" test -e "$sct_att.pret" || return 1
  kill "-$1" "$sct_pid"; wait "$sct_pid"; code=$?
  nom="$(sct_noms)"
  sct_sans_abandon || return 1
  [ "$code" -eq "$2" ] && grep -qx "docker rm -f $nom" "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ] && sct_mort "$sct_att.pid" \
    && ! grep -qE 'VERIFY|TESTS OK|MACHINE' <(sed -e 1,2d "$sct_d/out") && return 0
  echo "code $code ; appels : $(tr '\n' '|' < "$sct_d/appels") ; reste : $(ls -A "$sct_d/tmp") ; err : $(head -c 300 "$sct_d/err")"; return 1
}
verifier "ca18_ca06_TERM : rm -f, copie supprimée, code 143" 0 "" sct_signal TERM 143 verifier
verifier "ca18_ca06_INT : rm -f, copie supprimée, code 130" 0 "" sct_signal INT 130 historique
verifier "ca18_ca06_HUP : rm -f, copie supprimée, code 129" 0 "" sct_signal HUP 129 verifier
# Signal envoyé à tout le groupe (lancer-suite.sh) : le client meurt en même temps que le signal arrive. Ordre rejoué à coup sûr : lanceur suspendu, client terminé, TERM, reprise.
sct_dort() { # sct_dort <pid> : le processus est bloqué (ici le lanceur, sur son client : sa seule attente après le minuteur) ; sans « ps -o » (Git Bash), non vérifiable
  ps -o stat= -p "$$" >/dev/null 2>&1 || return 0
  case "$(ps -o stat= -p "$1")" in S*|I*) return 0 ;; *) return 1 ;; esac
}
sct_groupe() {
  local code nom client
  sct_demarrer verifier FACTORY_CONTAINER_SUITE_TIMEOUT=1 FAUX_SANS_FIN=60
  sct_attendre "préparation : le faux conteneur attend et la durée maximale est armée" test -e "$sct_att.pret" -a -e "$sct_att.arme-60" || return 1
  sct_attendre "préparation : le lanceur attend son client" sct_dort "$sct_pid" || return 1
  client="$(sct_numero_lu "$sct_att.pid")" || { sct_arreter; return 1; }
  kill -STOP "$sct_pid"; kill -TERM "$client"
  sct_attendre "la mort du client du moteur, lanceur suspendu" processus_fini "$client" || return 1
  kill -TERM "$sct_pid"; kill -CONT "$sct_pid"
  wait "$sct_pid"; code=$?
  nom="$(sct_noms)"
  sct_sans_abandon || return 1
  [ "$code" -eq 143 ] && grep -qx "docker rm -f $nom" "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ] && sct_mort "$sct_att.arme-60" && return 0
  echo "code $code ; appels : $(tr '\n' '|' < "$sct_d/appels") ; reste : $(ls -A "$sct_d/tmp")"; return 1
}
verifier "ca18_ca06_TERM à tout le groupe, client mort avant le piège : rm -f, copie supprimée, code 143, sans attendre la durée maximale" 0 "" sct_groupe
# CS-02 : une attente qui n'aboutit pas (limite abrégée ici) : le cas échoue en nommant ce qu'il attendait ; ni lanceur, ni client, ni durée maximale, ni copie ne reste.
sct_interrompu() {
  local q vus
  sct_demarrer verifier FAUX_SANS_FIN=3600
  sct_attendre "préparation : le faux conteneur attend et la durée maximale est armée" test -e "$sct_att.pret" -a -e "$sct_att.arme-3600" || return 1
  vus="$sct_pid $(cat "$sct_att.pid") $(cat "$sct_att.arme-3600")"
  attente_securite=10 sct_attendre "un fichier jamais écrit" test -e "$sct_d/jamais" > "$sct_d/expiree" && { echo "attente réussie"; return 1; }
  [ "$(cat "$sct_d/expiree")" = "limite de sécurité atteinte en attendant : un fichier jamais écrit" ] || { echo "message : $(cat "$sct_d/expiree")"; return 1; }
  for q in $vus; do attendre_securite "la fin du processus $q" processus_fini "$q" || return 1; done
  [ -z "$(ls -A "$sct_d/tmp")" ] || { echo "reste : $(ls -A "$sct_d/tmp")"; return 1; }
}
verifier "cs02_attente expirée : message qui nomme l'attendu, puis ni lanceur, ni faux conteneur, ni durée maximale, ni copie ne reste" 0 "" sct_interrompu
# Un fils de bash 5 tué dès sa création peut exécuter le piège hérité : non reproductible à la demande, la fonction est donc appelée depuis un fils (BASHPID, que bash 5
# donne de lui-même, est posé à la main pour bash 3.2 qui ne l'a pas). Elle finit ce fils avec le code du signal sans toucher au client du lanceur.
sct_fils() {
  bash -c 'eval "$(awk "/^interrompre\(\) \{/,/^}/" "$1")"; sleep 120 & client=$! filtre=""
    ( BASHPID=0; interrompre 143 ) 2>/dev/null; code=$?; kill "$client" 2>/dev/null; wait "$client" 2>/dev/null; echo "$code $?"' sh scripts/suite-conteneur.sh
}
verifier_exact "ca18_signal reçu par un processus fils : il finit avec le code du signal, le client du moteur n'est pas tué (il finit par le TERM du test, 143, et non par un KILL, 137)" 0 "143 143" sct_fils
sct_fin_normale() { # sct_fin_normale <code> : fin normale ou en échec : rm -f par le nom, aucun dossier temporaire
  sct docker "FAUX_RUN_CODE=$1" -- verifier; [ $? -eq "$1" ] && grep -qx "docker rm -f $(sct_noms)" "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ]
}
verifier "ca18_fin normale : conteneur et copie supprimés" 0 "" sct_fin_normale 0
verifier "ca18_échec de la suite : conteneur et copie supprimés" 0 "" sct_fin_normale 1

# CA-18 : au démarrage, les orphelins (plus vieux que la durée) sont supprimés avec un avis ; rien d'autre n'est touché
sct_copie_ancienne() { # sct_copie_ancienne <nom> [échéance] : dossier de copie daté de 2020
  mkdir -p "$sct_d/tmp/$1/depot"; [ $# -lt 2 ] || echo "$2" > "$sct_d/tmp/$1/fin"; touch -t 202001010000 "$sct_d/tmp/$1"
}
sct_orphelines() {
  sct_copie_ancienne factory-suite-aaaaaaaaaaaa; sct_copie_ancienne factory-suite-bbbbbbbbbbbb 1000000000; sct_copie_ancienne factory-suite-cccccccccccc 999999999999
  mkdir "$sct_d/tmp/factory-suite-dddddddddddd"; sct_copie_ancienne factory-suite-zzzz; sct_copie_ancienne autre
  mkdir -p "$sct_d/tmp/factory-suite-ffffffffffff"; echo 999999999999 > "$sct_d/echeance"; ln -s "$sct_d/echeance" "$sct_d/tmp/factory-suite-ffffffffffff/fin"; touch -t 202001010000 "$sct_d/tmp/factory-suite-ffffffffffff"
  mkdir -p "$sct_d/cible"; touch -t 202001010000 "$sct_d/cible"; ln -s "$sct_d/cible" "$sct_d/tmp/factory-suite-eeeeeeeeeeee"
}
sct_reste="autre
factory-suite-cccccccccccc
factory-suite-dddddddddddd
factory-suite-eeeeeeeeeeee
factory-suite-zzzz"
sct_avis_copies="AVIS CONTAINER_SUITE : copie orpheline supprimée : factory-suite-aaaaaaaaaaaa
AVIS CONTAINER_SUITE : copie orpheline supprimée : factory-suite-bbbbbbbbbbbb
AVIS CONTAINER_SUITE : copie orpheline supprimée : factory-suite-ffffffffffff"
sct_copies() { # sct_copies [VARIABLE=valeur...] : orphelines posées, une suite lancée ; les avis d'erreur et ce qui reste du dossier temporaire
  sct_orphelines; sct docker "$@" -- verifier >/dev/null
  grep -v '^AVIS CONTAINER_SUITE : image absente' "$sct_d/err"; LC_ALL=C ls "$sct_d/tmp"; test -d "$sct_d/cible"
}
verifier_exact "ca18_copies orphelines : les anciennes sans échéance à venir sont supprimées avec un avis ; une échéance en lien symbolique n'est pas lue ; récente, échéance à venir, dossier en lien et autre nom restent" 0 "$sct_avis_copies
$sct_reste" sct_copies
rm -rf "$sct_d/tmp"; mkdir "$sct_d/tmp"
verifier_exact "ca18_copies orphelines : supprimées aussi quand la suite est en repli" 0 "$sct_avis_copies
$sct_reste" sct_copies FAUX_IMAGE=1
rm -rf "$sct_d/tmp"; mkdir "$sct_d/tmp"
sct_ps='factory-suite-111111111111 1000000000\nfactory-suite-222222222222 999999999999\nautre 1000000000\nfactory-suite-333333333333;x 1000000000\nfactory-suite-444444444444 abc\nfactory-suite-555555555555 \nfactory-suite-666666666666 1000000000 x\n--all 1000000000\n'
for sct_c in docker podman; do
  verifier "ca18_$sct_c, conteneur orphelin : code 0" 0 "" sct "$sct_c" "FAUX_PS=$sct_ps" -- verifier
  verifier_exact "ca18_$sct_c : un avis pour le seul conteneur dont l'échéance est passée" 0 "AVIS CONTAINER_SUITE : conteneur orphelin supprimé : factory-suite-111111111111" cat "$sct_d/err"
  verifier_exact "ca18_$sct_c : rm -f de cet orphelin et du conteneur de la suite, d'aucun autre" 0 "$sct_c rm -f factory-suite-111111111111
$sct_c rm -f $(sct_noms | grep -v -e 111111111111)" grep ' rm ' "$sct_d/appels"
done

verifier "ca18_image absente, moteur qui répond : repli" 0 "" sct docker FAUX_IMAGE=1 'FAUX_PS=factory-suite-111111111111 1000000000\n' -- verifier
verifier "ca18_image absente : le conteneur orphelin est quand même supprimé, avec son avis" 0 "" sh -c 'grep -qx "docker rm -f factory-suite-111111111111" "$1/appels" && grep -qx "AVIS CONTAINER_SUITE : conteneur orphelin supprimé : factory-suite-111111111111" "$1/err"' sh "$sct_d"

# CA-16, CA-14, CA-18 : chaque appel au moteur qui ne répond pas est borné (20 s, abrégées ici jusqu'à ce que le faux moteur se taise) : le faux moteur est tué avant de finir
sct_muet() { # sct_muet <sous-commande> <vérification> [arguments] : la vérification reçoit à la fin les variables qui rendent la sous-commande muette
  local s="$1"; shift; rm -f "$sct_d/muet.vu" "$sct_d/muet.pret" "$sct_d/muet.fini"
  "$@" "FAUX_MUET=$s" "FAUX_MUET_TRACE=$sct_d/muet" FAUX_BORNE=20 || return 1
  [ -e "$sct_d/muet.vu" ] && [ ! -e "$sct_d/muet.fini" ] || { echo "« $s » non appelé, ou attendu jusqu'à sa fin"; return 1; }
}
sct_vert() { # sct_vert [VARIABLE=valeur...] : suite verte en conteneur, conteneur supprimé, aucune copie ne reste
  local code; sct "temps docker" "$@" -- verifier; code=$?
  [ "$code" -eq 0 ] && [ "$(cat "$sct_d/out")" = "SUITE EN CONTENEUR : $(sct_noms)
VERIFY OK" ] && [ ! -s "$sct_d/err" ] && grep -qx "docker rm -f $(sct_noms)" "$sct_d/appels" && [ -z "$(ls -A "$sct_d/tmp")" ] && return 0
  echo "code $code ; out : $(head -c 300 "$sct_d/out") ; err : $(head -c 300 "$sct_d/err")"; return 1
}
verifier "ca16_« info » sans réponse : repli « démon arrêté » sans attendre le moteur" 0 "" sct_muet info sct_repli "démon arrêté" verifier "temps docker"
verifier "ca16_« image inspect » sans réponse : repli « image absente » sans attendre le moteur" 0 "" sct_muet image sct_repli "$sct_raison" verifier "temps docker"
verifier "ca18_« ps » sans réponse : la suite tourne sans attendre la recherche des orphelins" 0 "" sct_muet ps sct_vert
verifier "ca18_« rm » sans réponse : le nettoyage de fin n'attend pas le moteur, verdict et copie inchangés" 0 "" sct_muet rm sct_vert

# CA-13 : le fichier livré
sct_df="$(lire_depot "$depot" factory/docker/Dockerfile)"
sct_lignes() { grep -E "$1" <<<"$sct_df"; return 0; }
verifier_exact "ca13_dockerfile : une seule base, désignée par son empreinte (jamais latest ni une étiquette)" 0 "FROM docker.io/library/debian@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e" sct_lignes '^[[:space:]]*[Ff][Rr][Oo][Mm] '
verifier "ca13_dockerfile : crée l'utilisateur d'identifiant 1000" 0 "" grep -qE 'useradd --uid 1000 --gid 1000 --create-home suite' <<<"$sct_df"
verifier_exact "ca13_dockerfile : l'utilisateur de l'image est 1000, jamais l'administrateur" 0 "USER 1000:1000" sct_lignes '^[[:space:]]*USER'
verifier_exact "ca13_dockerfile : ni COPY ni ADD (aucun .env, secret ni fichier du projet)" 0 "" sct_lignes '^[[:space:]]*(COPY|ADD|copy|add) '
verifier_exact "ca13_dockerfile : aucun ARG ni ENV (rien ne vient de la machine)" 0 "" sct_lignes '^[[:space:]]*(ARG|ENV) '
verifier "ca13_dockerfile : outils de la suite (RG-10)" 0 "" grep -qE 'apt-get install -y --no-install-recommends bash git perl gawk ca-certificates procps python3( |$)' <<<"$sct_df"
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
