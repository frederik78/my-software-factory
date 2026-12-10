#!/usr/bin/env bash
# Tests de factory/scripts/suite-conteneur.sh (un fichier de tests par script testé, PRD 022 ; PRD 035, issue 035-04). Aucun vrai moteur : faux docker et faux podman.
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh
if section "suite-conteneur.sh (image, copie du commit, moteur Docker ou Podman : PRD 035, issue 035-04)" \
  factory/scripts/suite-conteneur.sh scripts/suite-conteneur.sh factory/docker/Dockerfile factory/scripts/lib-config.sh scripts/verify-clean.sh; then
# sct_* : projets jetables et PATH fermé (liens vers les seuls outils nécessaires, puis les faux moteurs) : un vrai docker ou podman de la machine n'est jamais atteignable.
sct_d="$(mktemp -d "$racine_tmp/sct.XXXXXX")" && mkdir "$sct_d/base" "$sct_d/docker" "$sct_d/podman" "$sct_d/tmp" || exit 1
for sct_o in bash sh env git dirname basename awk sed od tr mkdir chmod rm cp ls cut cat; do ln -s "$(command -v "$sct_o")" "$sct_d/base/$sct_o"; done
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

# CA-13 : image absente : avis, puis la suite sur la machine ; jamais de construction implicite
sct_projet
sct_raison="image absente (scripts/suite-conteneur.sh construire)"
sct_avis() { echo "AVIS CONTAINER_SUITE : $1 ; la suite tourne sur la machine (une seule suite à la fois)."; }
verifier "ca13_image absente, verifier : avis exact, SUITE SUR LA MACHINE, puis verify-clean.sh sur la machine" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : $sct_raison
verify-clean machine : " "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 -- verifier
verifier "ca13_image absente, verifier : « image inspect » seul, sans build ni run" 0 "" sct_appels "docker info|docker image inspect factory-suite:local|"
verifier "ca13_image absente : les arguments de build et le code de la suite sur la machine sont ceux d'avant" 0 "" sct_attendu 3 "SUITE SUR LA MACHINE : $sct_raison
verify-clean machine : -- -Dx=1 a b" "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 FAUX_MACHINE_CODE=3 -- verifier -- -Dx=1 "a b"
verifier "ca13_image absente, historique : avis puis factory/scripts/tests/run.sh sur la machine" 0 "" sct_attendu 0 "SUITE SUR LA MACHINE : $sct_raison
historique machine : " "$(sct_avis "$sct_raison")" docker FAUX_IMAGE=1 -- historique
verifier "ca13_image absente, historique : sans build ni run" 0 "" sct_appels "docker info|docker image inspect factory-suite:local|"
for sct_args in "" "autre" "construire x" "historique x" "verifier x" "verifier -x"; do
  verifier "ca13_usage « $sct_args » : code 64, aucun appel au moteur" 64 "" sct docker -- $sct_args
  verifier "ca13_usage « $sct_args » : aucun appel" 0 "" sct_appels ""
done
verifier "ca13_configuration invalide : code 64, ni moteur ni suite" 64 "" sct docker FACTORY_CONTAINER_SUITE_ENGINE=rkt -- verifier
verifier "ca13_configuration invalide : aucun appel" 0 "" sct_appels ""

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
