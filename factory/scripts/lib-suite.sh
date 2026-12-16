#!/usr/bin/env bash
# Bibliothèque de la suite complète (à sourcer, pas à lancer), partagée par lancer-suite.sh et suite-conteneur.sh : copie d'un commit et verrou d'une suite.

FORME_NOM='^factory-suite-[0-9a-f]{12}$' # dossiers temporaires et conteneurs de suite : ce que le nettoyage des orphelins reconnaît

# Protocole des créneaux (qui prend quoi, registre du conteneur). Une branche dont lib-suite.sh n'a pas cette ligne a des scripts qui l'ignorent : à changer avec lui.
SUITE_PROTOCOLE=1
# Créneaux au-delà du deuxième (PRD 041) : une branche sans cette ligne garde le protocole et les créneaux 1 et 2, mais ses scripts refusent les suivants.
SUITE_CRENEAUX_REGLABLES=1

# suite_commit_porte <dépôt> <commit> <variable> : le lib-suite.sh de ce commit donne-t-il à cette variable la même valeur qu'ici ?
suite_commit_porte() { [ "$(git -C "$1" show "$2:factory/scripts/lib-suite.sh" 2>/dev/null | grep -cx "$3=${!3}")" = 1 ]; }

# Registre d'un créneau (<créneau>.conteneur) : « <moteur> <nom du conteneur> <processus de suite-conteneur.sh> <échéance> », écrit avant « run » et retiré quand le moteur
# confirme que le conteneur n'existe plus. Tant que ce conteneur vit, le créneau reste pris, lanceur tué compris (D-168). Une donnée : liste blanche, jamais évaluée.
conteneur_analyser() { # conteneur_analyser <registre> : c_moteur c_nom c_pid c_fin ; code 1 s'il est absent ou illisible
  local LC_ALL=C ligne re='^(docker|podman) (factory-suite-[0-9a-f]{12}) ([1-9][0-9]{0,9}) ([0-9]{1,12})$'
  [ -f "$1" ] && [ ! -L "$1" ] && ligne="$(head -c 200 "$1" 2>/dev/null | tr -d '\000')" && [[ "$ligne" =~ $re ]] || return 1
  c_moteur="${BASH_REMATCH[1]}" c_nom="${BASH_REMATCH[2]}" c_pid="${BASH_REMATCH[3]}" c_fin="${BASH_REMATCH[4]}"
}

conteneur_present() { # après conteneur_analyser : 0 le conteneur existe, 1 il n'existe plus, 2 le moteur ne répond pas (appel borné)
  local liste
  liste="$(config_borner "$CONFIG_DELAI_MOTEUR" "$c_moteur" ps -a --filter "name=$c_nom" --format '{{.Names}}' 2>/dev/null)" || return 2
  case $'\n'"$liste"$'\n' in *$'\n'"$c_nom"$'\n'*) return 0 ;; esac
  return 1
}

# creneau_conteneur_vit <créneau> : le conteneur noté tient-il encore le créneau ? Oui tant que suite-conteneur.sh tourne ou que le moteur le montre. Moteur muet : oui
# jusqu'à l'échéance seulement. Échéance passée et conteneur montré : sa suppression est demandée ; s'il résiste à « rm -f » et reste montré, le créneau reste pris, sans
# limite (D-168 : jamais plus de conteneurs que de créneaux) : il faut alors supprimer le conteneur à la main.
creneau_conteneur_vit() {
  local maintenant etat
  conteneur_analyser "$1.conteneur" || return 1
  maintenant="$(date +%s)"
  [ "$maintenant" -ge "$c_fin" ] || ! verrou_vivant "$c_pid" || return 0
  conteneur_present; etat=$?
  [ "$etat" -ne 1 ] || return 1
  [ "$maintenant" -ge "$c_fin" ] || return 0
  [ "$etat" -eq 0 ] || return 1
  config_borner "$CONFIG_DELAI_MOTEUR" "$c_moteur" rm -f "$c_nom" >/dev/null 2>&1
  conteneur_present; [ $? -eq 0 ]
}

# suite_nom_nouveau : écrit « factory-suite- » suivi de 12 chiffres hexadécimaux aléatoires, sans autre source (ni dépôt, ni branche, ni environnement).
suite_nom_nouveau() {
  local LC_ALL=C hex forme='^[0-9a-f]{12}$'
  hex="$(od -An -N6 -tx1 /dev/urandom | tr -d ' \n')"
  [[ "$hex" =~ $forme ]] || return 1
  printf 'factory-suite-%s' "$hex"
}

# suite_dossier_temporaire : écrit le chemin absolu du dossier temporaire (un chemin relatif serait lu par le moteur comme un nom de volume) ; code 1 s'il est
# inutilisable ou contient « : », séparateur de l'option de montage.
suite_dossier_temporaire() {
  local base
  base="$(cd "${TMPDIR:-/tmp}" 2>/dev/null && pwd -P)" || return 1
  case "$base" in *:*) return 1 ;; esac
  printf '%s' "$base"
}

# suite_copier_commit <dépôt source> <destination> <commit> : dépôt neuf qui ne contient que ce commit, extrait, son historique et les étiquettes vX.Y.Z (avec leur
# historique). Git y est lancé sans configuration de la machine ni de l'utilisateur, sans gabarit (donc sans crochet) ; « fetch » par chemin ne crée ni remote ni
# référence, et FETCH_HEAD, qui nomme le dossier réel, est retiré.
suite_copier_commit() (
  LC_ALL=C
  umask 022
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ATTR_NOSYSTEM=1
  source_="$1" copie="$2"
  git -c init.defaultBranch=develop init -q --template= "$copie" || exit 1
  git -C "$copie" config core.logAllRefUpdates false || exit 1
  # Liste blanche stricte : seul un nom de la forme vX.Y.Z (chiffres) est demandé.
  refs="$(git -C "$source_" for-each-ref --format='%(refname)' refs/tags)" || exit 1
  versions=() forme='^refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$'
  while IFS= read -r ref; do [[ "$ref" =~ $forme ]] && versions+=("$ref:$ref"); done <<< "$refs"
  git -C "$copie" fetch -q --no-tags "$source_" HEAD ${versions[@]+"${versions[@]}"} || exit 1
  rm -f "$copie/.git/FETCH_HEAD"
  git -C "$copie" -c core.attributesFile=/dev/null checkout -q --detach "$3" || exit 1
)

# cible_valide <type> <cible> : liste blanche des suites, jamais évaluée.
cible_valide() {
  local re_issue='^[0-9]{3}-[0-9]{2}$' re_docs='^docs/[a-z0-9._-]+$'
  case "$1" in
    fin-issue|avant-fusion) [[ "$2" =~ $re_issue ]] ;;
    docs) [[ "$2" =~ $re_docs ]] && [ "${#2}" -le 100 ] && case "$2" in *..*) return 1 ;; esac ;;
    develop) [ "$2" = develop ] ;;
    *) return 1 ;;
  esac
}

neutraliser() { tr '\t\r\n' '   ' | tr -d '\000-\010\013\014\016-\037\177'; } # donnée recopiée : contrôles retirés, une seule ligne

# Un verrou (ou un créneau) est une donnée : une ligne « clé valeur » par champ, lue contre une liste blanche, jamais sourcée.
verrou_texte() { printf 'pid %s\ntype %s\ncible %s\nsha %s\ndate %s\njournal %s\n' "$1" "$2" "$3" "$4" "$5" "$6"; }
verrou_analyser() { # verrou_analyser <texte> : v_pid v_type v_cible v_sha v_date v_journal ; code 1 si une ligne manque ou sort de la liste blanche
  local cle valeur re_pid='^[1-9][0-9]{0,9}$' re_sha='^[0-9a-f]{4,40}$' re_date='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$'
  v_pid=""; v_type=""; v_cible=""; v_sha=""; v_date=""; v_journal=""
  while IFS=' ' read -r cle valeur; do
    case "$cle" in pid) v_pid="$valeur" ;; type) v_type="$valeur" ;; cible) v_cible="$valeur" ;; sha) v_sha="$valeur" ;; date) v_date="$valeur" ;; journal) v_journal="$valeur" ;; esac
  done <<< "$1"
  [[ "$v_pid" =~ $re_pid ]] && cible_valide "$v_type" "$v_cible" && [[ "$v_sha" =~ $re_sha ]] && [[ "$v_date" =~ $re_date ]] || return 1
  case "$v_journal" in /*.log) [ "$v_journal" = "$(printf '%s' "$v_journal" | neutraliser)" ] ;; *) return 1 ;; esac
}

verrou_vivant() { kill -0 "$1" 2>/dev/null; } # le processus existe-t-il ?
verrou_en_cours() { printf 'une suite tourne déjà (%s %s sur %s, lancée le %s)' "$v_type" "$v_cible" "$v_sha" "$v_date"; } # après verrou_analyser

# Prise atomique d'un verrou (lien matériel d'un fichier déjà complet : jamais de verrou vide ou partiel) ; un verrou dont le processus n'existe plus ou illisible
# est repris (ligne « Verrou périmé repris : … » sur la sortie standard). Le verrou périmé est écarté par un déplacement dont le contenu est recontrôlé : si un autre
# lanceur l'a déjà remplacé par un verrou vivant, celui-ci est remis en place.
verrou_prendre() { # verrou_prendre <fichier> <texte> : 0 pris ; 1 refus, dont la raison est dans $verrou_refus
  local verrou="$1" texte="$2" essai avant perime
  verrou_refus="le verrou n'a pas pu être pris"
  printf '%s\n' "$texte" > "$verrou.$$" || return 1
  for essai in 1 2 3; do
    if ln "$verrou.$$" "$verrou" 2>/dev/null; then rm -f "$verrou.$$"; return 0; fi
    avant="$(cat "$verrou" 2>/dev/null)" || continue
    if verrou_analyser "$avant"; then
      if verrou_vivant "$v_pid"; then verrou_refus="$(verrou_en_cours)"; break; fi
      perime="Verrou périmé repris : $v_type $v_cible sur $v_sha (processus terminé)"
    else
      perime="Verrou périmé repris : verrou illisible"
    fi
    mv "$verrou" "$verrou.perime.$$" 2>/dev/null || continue
    if [ "$(cat "$verrou.perime.$$")" = "$avant" ]; then
      rm -f "$verrou.perime.$$"; echo "$perime"
    else
      ln "$verrou.perime.$$" "$verrou" 2>/dev/null; rm -f "$verrou.perime.$$" # un verrou vivant a été écarté par erreur : remis en place
    fi
  done
  rm -f "$verrou.$$"
  return 1
}
