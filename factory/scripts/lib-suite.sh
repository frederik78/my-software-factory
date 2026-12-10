#!/usr/bin/env bash
# Bibliothèque de la suite complète (à sourcer, pas à lancer), partagée par lancer-suite.sh et suite-conteneur.sh : copie d'un commit et verrou d'une suite.

FORME_NOM='^factory-suite-[0-9a-f]{12}$' # dossiers temporaires et conteneurs de suite : ce que le nettoyage des orphelins reconnaît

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
