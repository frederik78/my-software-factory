#!/usr/bin/env bash
# Suite de la factory dans un conteneur jetable (PRD 035, issues 035-04 et 035-05), lancée depuis le dossier du commit à tester.
#
# Usage : scripts/suite-conteneur.sh construire   fabrique l'image locale « factory-suite:local » à partir de factory/docker/Dockerfile (réseau nécessaire, une fois)
#         scripts/suite-conteneur.sh verifier [-- <arguments de build>]   le contenu de scripts/verify-clean.sh, dans le conteneur
#         scripts/suite-conteneur.sh historique   la suite avec l'historique (factory/scripts/tests/run.sh), dans le conteneur
# Repli (RG-14, RG-15) : projet autre que la factory, aucun moteur, démon arrêté, image absente, « run » refusé avant le début de la suite : « AVIS CONTAINER_SUITE : … »,
#   « SUITE SUR LA MACHINE : … », puis la même suite sur la machine (hors de la factory, « historique » est sa commande de suite complète) ; jamais de construction implicite.
#   Suite lancée par lancer-suite.sh dans un créneau : le repli prend d'abord le verrou des suites sur la machine, sinon « SUITE REFUSÉE » (code 1).
#   Dans un créneau, le conteneur est noté avant « run » (D-168) ; lanceur disparu : « SUITE REFUSÉE : le créneau n'est plus tenu par cette suite », rien démarré.
# Dans le conteneur (FACTORY_EN_CONTENEUR=1) : « verifier » et « historique » lancent la suite directement, sans avis ni appel au moteur.
# Conteneur démarré (son programme a écrit le repère de démarrage) : jamais de repli. « SUITE ECHEC : conteneur arrêté (code <n>) » (tué : 128 et plus, ou erreur du moteur : 125),
#   « SUITE ECHEC : durée maximale dépassée », « SUITE ECHEC : code 0 sans ligne de succès » (« VERIFY OK » ou « TESTS OK : » en dernière ligne) ; code 1.
# Dossier courant propre exigé (fichiers non suivis non ignorés compris), sinon refus : rien lancé.
# Copie (RG-11) : un dépôt neuf dans un dossier temporaire « factory-suite-<12 hex> » (droits 700) : le commit HEAD, extrait, et son historique ; ni fichier ignoré ou non suivi,
#   les étiquettes de version vX.Y.Z (la suite contrôle les versions publiées) ; ni crochet, ni remote, ni branche, ni autre étiquette, ni configuration Git de la machine. Le sous-dossier « depot » est seul monté, en lecture seule ; il reste lisible par
#   l'utilisateur 1000 du conteneur (le dossier 700 qui le contient le cache aux autres utilisateurs de la machine). Le conteneur en fait sa copie de travail, jetable.
# Conteneur (RG-12) : nom « factory-suite-<12 hex> » aléatoire, supprimé à sa fin, utilisateur 1000, sans réseau, sans capacité Linux, no-new-privileges, processus,
#   processeurs et mémoire bornés (CONTAINER_SUITE_CPUS, CONTAINER_SUITE_MEMORY), image jamais tirée d'un registre. Aucune valeur de la machine n'est transmise :
#   seule FACTORY_EN_CONTENEUR=1 a une valeur. Les variables de proxy sont données vides (sinon docker ajoute les « proxies » de ~/.docker/config.json) et retirées de
#   l'environnement du moteur (podman transmet les siennes de lui-même). Limite : « construire » ne les neutralise pas, la construction a besoin du réseau ; docker et
#   podman peuvent y employer les proxys de la machine. Sortie : « SUITE EN CONTENEUR : <nom> », puis celle du conteneur.
# Fin (RG-13) : à la fin de la suite, au terme de CONTAINER_SUITE_TIMEOUT et sur HUP, INT ou TERM (code 129, 130, 143), conteneur supprimé par son nom, copie supprimée.
#   Au démarrage, copies orphelines (toujours) et conteneurs orphelins (si le moteur répond, image présente ou non), échéance passée, supprimés avec un avis. Lanceur tué par KILL : le minuteur lui survit et supprime le conteneur à la durée maximale.
# Moteur : docker ou podman (CONTAINER_SUITE_ENGINE, voir config_moteur_conteneur) ; les deux reçoivent les mêmes sous-commandes et les mêmes arguments.
#   « info », « image inspect », « ps » et « rm » sont bornés dans le temps (config_borner). Podman n'est pas vérifié sous un vrai moteur.
# Code de sortie : celui de la suite ; 1 (échec, refus) ; 64 (usage, configuration invalide, aucune commande de suite complète) ; 129, 130, 143 (signal).
set -uo pipefail # LC_ALL n'est pas exporté : la suite en repli garde l'environnement de l'appelant

dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh"
# shellcheck source=lib-suite.sh
. "$dossier_scripts/lib-suite.sh"

PROCESSUS_MAX=4096 # processus et fils d'exécution simultanés dans le conteneur
SUITE_HISTORIQUE=factory/scripts/tests/run.sh

usage() { echo "Usage : scripts/suite-conteneur.sh construire | verifier [-- <arguments de build>] | historique" >&2; exit 64; }
refus() { printf 'SUITE REFUSÉE : %s\n' "$1" >&2; exit 1; }

# choisir_moteur : met dans $moteur « docker », « podman » ou « aucun » (valeur de la liste blanche de config_moteur_conteneur, jamais une valeur lue ailleurs).
choisir_moteur() {
  config_conteneur_lire || exit 64
  moteur="$(config_moteur_conteneur "$CONFIG_MOTEUR")"
}

commande_construire() {
  [ ! -L factory ] && [ ! -L factory/docker ] && [ ! -L factory/docker/Dockerfile ] && [ -f factory/docker/Dockerfile ] || refus "factory/docker/Dockerfile absent ou non sûr"
  choisir_moteur
  [ "$moteur" != aucun ] || refus "aucun moteur utilisable (docker ou podman)"
  # Le contexte est le seul factory/docker/ : aucun autre fichier du projet n'est envoyé au moteur, et aucun chemin de la machine n'est dans les arguments.
  cd factory/docker || exit 1
  command "$moteur" build -t "$CONFIG_IMAGE" -f Dockerfile . || exit 1
}

# repli <raison> : la suite tourne sur la machine, comme avec CONTAINER_SUITE=no (RG-14).
repli() {
  printf 'AVIS CONTAINER_SUITE : %s ; la suite tourne sur la machine (une seule suite à la fois).\n' "$1" >&2
  printf 'SUITE SUR LA MACHINE : %s\n' "$1"
  prendre_verrou_machine
  executer_sur_machine
}

# Suite lancée par lancer-suite.sh dans un créneau de conteneur (LANCER_SUITE_CRENEAU : son fichier) puis repliée sur la machine : elle doit tenir le verrou unique des
# suites sur la machine (RG-18, D-125), au nom du processus qui tient le créneau et le rendra. Verrou tenu par une autre suite : refus, rien lancé.
prendre_verrou_machine() {
  local creneau="${LANCER_SUITE_CRENEAU:-}" texte pid verrou
  unset LANCER_SUITE_CRENEAU LANCER_SUITE_PID # ni la suite ni ses fils ne les reçoivent
  [ -n "$creneau" ] || return 0
  case "$creneau" in /*/factory-suite.creneaux/[1-$CONTAINER_SUITE_MAX_LIMITE]) ;; *) refus "emplacement du créneau non sûr" ;; esac
  [ ! -L "$creneau" ] && [ -f "$creneau" ] && texte="$(head -c 4096 "$creneau")" && verrou_analyser "$texte" || refus "emplacement du créneau non sûr"
  pid="$v_pid" verrou="${creneau%/factory-suite.creneaux/*}/factory-suite.lock"
  ! { verrou_analyser "$(head -c 4096 "$verrou" 2>/dev/null)" && [ "$v_pid" = "$pid" ]; } || return 0 # déjà pris par une étape précédente de la même suite
  verrou_prendre "$verrou" "$texte" >&2 || refus "$verrou_refus"
}

# executer_sur_machine : la commande de la suite, à la place de ce processus. Hors de la factory, « historique » est la commande de suite complète du projet.
executer_sur_machine() {
  if [ "${suite_machine[0]}" = "$SUITE_HISTORIQUE" ]; then
    if config_depot_factory; then
      # Un lien à la place de la suite de la factory n'est pas exécuté (scripts/verify-clean.sh est un lien par convention).
      [ -f "$SUITE_HISTORIQUE" ] && [ ! -L "$SUITE_HISTORIQUE" ] || refus "$SUITE_HISTORIQUE absent ou non sûr"
    else
      local commande
      commande="$(config_commande_historique)" && [ -n "$commande" ] || { echo "Aucune commande de suite complète : créez .factory-verify (une ligne) ou définissez COMMANDE_VERIFY." >&2; exit 64; }
      exec bash -c "$commande"
    fi
  fi
  exec "${suite_machine[@]}"
}

supprimer_conteneur() { config_borner "$CONFIG_DELAI_MOTEUR" "$moteur" rm -f "$1" >/dev/null 2>&1; } # supprimer_conteneur <nom>

temporaire="" lance="" client="" filtre="" minuteur="" registre=""

# creneau_inscrire : suite lancée dans un créneau (LANCER_SUITE_CRENEAU, LANCER_SUITE_PID). Avant « run », le conteneur à venir est noté à côté du créneau, qui doit
# être encore tenu par son lanceur (D-168) : une suite dont le lanceur a disparu ne démarre rien. « prise » exclut un lancer qui examine les créneaux au même moment.
creneau_inscrire() {
  local creneau="${LANCER_SUITE_CRENEAU:-}" texte prise essai=0 raison=""
  [ -n "$creneau" ] || return 0
  case "$creneau" in /*/factory-suite.creneaux/[1-$CONTAINER_SUITE_MAX_LIMITE]) ;; *) refus "emplacement du créneau non sûr" ;; esac
  [ ! -L "$creneau" ] && [ -f "$creneau" ] && texte="$(head -c 4096 "$creneau")" && verrou_analyser "$texte" || refus "emplacement du créneau non sûr"
  prise="${creneau%/*}/prise"
  [ ! -L "$prise" ] && [ ! -L "$creneau.conteneur" ] || refus "emplacement du créneau non sûr"
  texte="$(verrou_texte "$$" "$v_type" "$v_cible" "$v_sha" "$v_date" "$v_journal")"
  until (umask 077; verrou_prendre "$prise" "$texte" >/dev/null); do
    essai=$((essai + 1)); [ "$essai" -lt 1200 ] || refus "le créneau n'a pas pu être pris"
    sleep 0.05
  done
  if verrou_analyser "$(head -c 4096 "$creneau" 2>/dev/null)" && [ "$v_pid" = "${LANCER_SUITE_PID:-}" ] && verrou_vivant "$v_pid"; then
    (umask 077; printf '%s %s %s %s\n' "$moteur" "$nom" "$$" "$echeance" > "$creneau.conteneur") && registre="$creneau.conteneur" || raison="emplacement du créneau non sûr"
  else
    raison="le créneau n'est plus tenu par cette suite"
  fi
  rm -f "$prise"
  [ -z "$raison" ] || refus "$raison"
}

# creneau_desinscrire : le registre n'est retiré que si le moteur confirme que le conteneur n'existe plus.
creneau_desinscrire() {
  [ -n "$registre" ] || return 0
  if conteneur_analyser "$registre" && [ "$c_nom" = "$nom" ]; then
    conteneur_present
    [ $? -ne 1 ] || rm -f "$registre"
  fi
  registre=""
}
# Terme atteint : le minuteur finit sa suppression, il est attendu (appel borné) ; sinon il est arrêté avec son attente.
arreter_minuteur() {
  [ -n "$minuteur" ] || return 0
  if [ -e "$temporaire/depasse" ]; then wait "$minuteur" 2>/dev/null; else config_arreter_groupe "$minuteur"; fi
  minuteur=""
}
nettoyer() {
  # Seul le processus principal nettoie : sous bash 5, un fils tué dès sa création (minuteur, garde de config_borner) peut exécuter ce piège avant de l'avoir oublié, et
  # effacerait la copie et le verdict d'une suite en cours (mesuré : 3 fois sur 3000). bash 3.2, sans BASHPID, ne le fait pas.
  [ "${BASHPID:-$$}" = "$$" ] || return 0
  arreter_minuteur
  [ -z "$lance" ] || { supprimer_conteneur "$nom"; creneau_desinscrire; }
  [ -z "$temporaire" ] || rm -rf "$temporaire"
  lance="" temporaire="" minuteur=""
}

# interrompre <code> : sur signal, le client du moteur est arrêté puis le nettoyage de fin (conteneur, copie) a lieu. Un second signal ne l'interrompt pas
# (« : » et non « '' » : un signal ignoré le resterait dans les processus lancés ensuite). Un fils qui exécute le piège hérité (voir nettoyer) finit sans rien tuer.
interrompre() {
  [ "${BASHPID:-$$}" = "$$" ] || exit "$1"
  trap : HUP INT TERM
  # Le minuteur d'abord : un signal à tout le groupe tue le client en même temps, et le « wait » ci-dessous attendrait alors le seul fils restant, jusqu'à la durée maximale.
  arreter_minuteur
  [ -z "$client$filtre" ] || { kill -KILL $client $filtre 2>/dev/null; wait $client $filtre 2>/dev/null; }
  exit "$1"
}

# minuter <secondes> : durée maximale de la suite. Processus à part, qui survit à un lanceur tué par KILL : au terme, il le note, supprime le conteneur et arrête le client.
# Le client n'est tué que si le lanceur vit encore : sinon il a pu finir depuis longtemps et son numéro être celui d'un programme étranger.
minuter() {
  set +m # son attente reste dans son groupe
  trap - EXIT HUP INT TERM
  sleep "$1" || exit 0
  : > "$temporaire/depasse"
  supprimer_conteneur "$nom"
  ! kill -0 "$$" 2>/dev/null || kill -KILL "$client" 2>/dev/null
}

# Orphelins laissés par un lancement tué : supprimés au démarrage suivant. L'échéance notée par chaque lancement protège une suite en cours dont la durée est plus longue.
# Noms et échéances lus sont des données : comparés à leur forme exacte avant tout usage.
FORME_ECHEANCE='^[0-9]{1,12}$' # FORME_NOM : lib-suite.sh

nettoyer_copies_orphelines() { # nettoyer_copies_orphelines <dossier temporaire> : les copies à soi, plus vieilles que la durée maximale, sans échéance à venir
  local LC_ALL=C dossier echeance maintenant
  maintenant="$(date +%s)"
  for dossier in "$1"/factory-suite-*; do
    [[ "${dossier##*/}" =~ $FORME_NOM ]] && [ -d "$dossier" ] && [ ! -L "$dossier" ] && [ -O "$dossier" ] || continue
    [ -n "$(find "$dossier" -prune -mmin "+$CONFIG_DUREE" 2>/dev/null)" ] || continue
    echeance=""
    if [ -f "$dossier/fin" ] && [ ! -L "$dossier/fin" ]; then IFS= read -r echeance < "$dossier/fin"; fi
    [[ "$echeance" =~ $FORME_ECHEANCE ]] && [ "$echeance" -gt "$maintenant" ] && continue
    rm -rf "$dossier" && printf 'AVIS CONTAINER_SUITE : copie orpheline supprimée : %s\n' "${dossier##*/}" >&2
  done
}

nettoyer_conteneurs_orphelins() { # les conteneurs factory-suite-… dont l'échéance (étiquette) est passée
  local LC_ALL=C liste autre echeance reste maintenant
  liste="$(config_borner "$CONFIG_DELAI_MOTEUR" "$moteur" ps -a --filter name=factory-suite- --format '{{.Names}} {{.Label "factory-suite.fin"}}' 2>/dev/null)" || return 0
  maintenant="$(date +%s)"
  while read -r autre echeance reste; do
    [[ "$autre" =~ $FORME_NOM ]] && [[ "$echeance" =~ $FORME_ECHEANCE ]] && [ -z "$reste" ] && [ "$echeance" -lt "$maintenant" ] || continue
    supprimer_conteneur "$autre" && printf 'AVIS CONTAINER_SUITE : conteneur orphelin supprimé : %s\n' "$autre" >&2
  done <<< "$liste"
}

# filtrer_sortie : recopie la sortie du conteneur. Son premier mot est le repère de démarrage : il est remplacé par « SUITE EN CONTENEUR : <nom> », noté dans $temporaire,
# et la suite est recopiée octet pour octet (aussi dans $temporaire/sortie, pour le verdict). Sans repère, la sortie du moteur est recopiée telle quelle.
filtrer_sortie() {
  local LC_ALL=C ligne=""
  if IFS= read -r ligne; then
    if [ "$ligne" = "$REPERE" ]; then
      : > "$temporaire/demarre"
      printf 'SUITE EN CONTENEUR : %s\n' "$nom"
      tee "$temporaire/sortie"
      return
    fi
    printf '%s\n' "$ligne"
  else
    printf '%s' "$ligne"
  fi
  cat
}

echec_suite() { # echec_suite <raison> : verdict d'échec, sur une ligne à lui (la sortie du conteneur a pu être coupée), code 1
  [ ! -s "$temporaire/sortie" ] || [ -z "$(tail -c 1 "$temporaire/sortie")" ] || echo
  printf 'SUITE ECHEC : %s\n' "$1"
  exit 1
}

succes_annonce() { # la dernière ligne non vide de la sortie du conteneur est-elle la ligne de succès attendue ($ligne_succes) ?
  case "$(LC_ALL=C awk 'NF { l = $0 } END { print l }' "$temporaire/sortie")" in "$ligne_succes"*) return 0 ;; esac
  return 1
}

preparer_copie() { # preparer_copie <commit>
  local base
  base="$(suite_dossier_temporaire)" || refus "copie temporaire impossible"
  mkdir -m 700 "$base/$nom" 2>/dev/null || refus "copie temporaire impossible" # échoue si le nom existe, lien compris
  temporaire="$base/$nom"
  echo "$echeance" > "$temporaire/fin" || refus "copie temporaire impossible"
  suite_copier_commit "$racine" "$temporaire/depot" "$1" 2>/dev/null || refus "copie temporaire impossible"
  # Propriétés du système de fichiers de la machine, notées par « init » : sans objet dans le conteneur.
  local cle
  for cle in core.ignorecase core.precomposeunicode; do git -C "$temporaire/depot" config --unset "$cle" || true; done
}

# Programme du conteneur : texte fixe ; la commande et ses arguments arrivent en paramètres positionnels, jamais dans le texte. Sa première ligne écrite est le repère de démarrage.
REPERE=FACTORY-SUITE-DEMARREE
PROGRAMME="echo $REPERE && "'cp -R /source /travail/depot && cd /travail/depot && git config core.fileMode true && exec "$@"'

VARIABLES_PROXY="http_proxy https_proxy ftp_proxy no_proxy all_proxy HTTP_PROXY HTTPS_PROXY FTP_PROXY NO_PROXY ALL_PROXY"

commande_suite() { # commande_suite : la suite, avec ses arguments, est dans $suite_machine (la même commande dans le conteneur et, en repli, sur la machine)
  local commit base code echeance utilisable
  ! config_en_conteneur || executer_sur_machine # déjà dans le conteneur (RG-20) : la suite seule, sans avis ni appel au moteur
  commit="$(git rev-parse --verify -q 'HEAD^{commit}')" || refus "aucun commit à tester"
  [ -z "$(git status --porcelain --untracked-files=normal || echo illisible)" ] || refus "arbre Git non propre : commitez ou ignorez ces fichiers"
  config_conteneur_lire || exit 64
  ! base="$(suite_dossier_temporaire)" || nettoyer_copies_orphelines "$base"
  config_conteneur_utilisable; utilisable=$?
  moteur="$CONFIG_MOTEUR_CHOISI"
  [ -z "$moteur" ] || nettoyer_conteneurs_orphelins # dès que le moteur répond, image présente ou non
  [ "$utilisable" -eq 0 ] || repli "$CONFIG_REPLI"
  nom="$(suite_nom_nouveau)" || refus "nom aléatoire impossible"
  # Au-delà de son échéance (durée maximale et une minute), ce lancement est orphelin.
  echeance=$(($(date +%s) + CONFIG_DUREE * 60 + 60))
  trap nettoyer EXIT
  trap 'interrompre 129' HUP
  trap 'interrompre 130' INT
  trap 'interrompre 143' TERM
  preparer_copie "$commit"
  mkfifo "$temporaire/flux" 2>/dev/null || refus "copie temporaire impossible"
  creneau_inscrire
  lance=1
  local variable vides=()
  for variable in $VARIABLES_PROXY; do vides+=(--env "$variable="); done
  filtrer_sortie < "$temporaire/flux" &
  filtre=$!
  (
    unset $VARIABLES_PROXY
    exec "$moteur" run --rm --name "$nom" --label "factory-suite.fin=$echeance" --pull=never --user 1000:1000 --network none \
      --cap-drop ALL --security-opt no-new-privileges --pids-limit "$PROCESSUS_MAX" --cpus "$CONFIG_CPUS" --memory "$CONFIG_MEMOIRE" \
      --env FACTORY_EN_CONTENEUR=1 "${vides[@]}" \
      -v "$temporaire/depot:/source:ro" "$CONFIG_IMAGE" bash -c "$PROGRAMME" suite-conteneur "${suite_machine[@]}"
  ) </dev/null > "$temporaire/flux" &
  client=$!
  set -m # le minuteur a son propre groupe de processus (config_arreter_groupe)
  minuter $((CONFIG_DUREE * 60)) </dev/null >/dev/null 2>&1 &
  minuteur=$!
  set +m
  wait "$client" 2>/dev/null; code=$?
  arreter_minuteur
  wait "$filtre"
  conclure "$code"
}

# conclure <code du moteur> : verdict de la suite (RG-14). Repli seulement si le conteneur n'a pas démarré : pas de repère, et un code de refus (1 à 127).
conclure() {
  local code="$1"
  [ ! -e "$temporaire/depasse" ] || echec_suite "durée maximale dépassée"
  if [ ! -e "$temporaire/demarre" ]; then
    if [ "$code" -ge 1 ] && [ "$code" -le 127 ]; then
      nettoyer
      repli "démarrage du conteneur refusé"
    fi
    echec_suite "conteneur arrêté (code $code)"
  fi
  # 125 : erreur du moteur lui-même ; 128 et plus : tué (mémoire, suppression extérieure).
  [ "$code" -ne 125 ] && [ "$code" -lt 128 ] || echec_suite "conteneur arrêté (code $code)"
  [ "$code" -ne 0 ] || succes_annonce || echec_suite "code 0 sans ligne de succès"
  exit "$code"
}

# Des variables Git héritées (crochet : GIT_DIR, GIT_WORK_TREE…) désigneraient un autre dépôt que le dossier courant.
unset $(git rev-parse --local-env-vars)
racine="$(git rev-parse --show-toplevel 2>/dev/null)" || refus "le dossier courant n'est pas dans un dépôt Git"
cd "$racine" || exit 1
case "${1:-}" in
  construire) [ $# -eq 1 ] || usage; commande_construire ;;
  verifier)
    shift
    suite_machine=(scripts/verify-clean.sh) ligne_succes="VERIFY OK"
    if [ $# -gt 0 ]; then [ "$1" = -- ] || usage; suite_machine+=("$@"); fi
    commande_suite ;;
  historique)
    [ $# -eq 1 ] || usage
    suite_machine=("$SUITE_HISTORIQUE") ligne_succes="TESTS OK : "
    commande_suite ;;
  *) usage ;;
esac
