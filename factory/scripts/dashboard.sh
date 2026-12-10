#!/usr/bin/env bash
# Dashboard : page HTML statique en Kanban : besoins du backlog.md et issues de docs/issues/, une colonne par statut, une carte par élément.
# Aucun appel à un modèle, aucune dépendance (bash, awk, sed) ; pas de JavaScript. Style : Pico CSS classless embarqué (factory/assets/pico.classless.min.css, sans url()) puis style kanban néon (PRD 017, maquette docs/maquettes/f36-kanban-neon.html) ; une seule ressource externe, facultative : la feuille de police Google Fonts (fonts.googleapis.com, fonts.gstatic.com) ; sans réseau, police locale. La page se rafraîchit seule (balise meta).
# Tout texte lu dans les fichiers est échappé HTML avant d'être écrit (&, <, >, ", ').
# Rattachement d'une issue à sa branche : le champ « branche » de l'en-tête, s'il est rempli, est prioritaire (même s'il nomme une branche absente : statut du dossier courant, sans déduction).
# Champ vide : rattachement par convention de nommage à la branche LOCALE `<type>/<id>-<suffixe>` : type quelconque (un seul segment : feat, fix, docs, refactor…), identifiant de l'issue (champ « id »)
# suivi d'un tiret, suffixe non vide. La carte indique « branche : <nom> (déduite) ». Plusieurs branches conviennent : aucune n'est retenue, la carte porte « branche ambiguë : <liste> »
# (l'identifiant le plus long l'emporte ; pas de déduction si l'identifiant est absent, invalide ou partagé). Les noms de branche sont des données non fiables : échappés, jamais exécutés.
# Le statut d'une issue est le plus avancé de celui du dossier courant et de celui du même fichier sur sa branche retenue, avec le dernier commit de la branche sur la carte.
# Le fichier lu sur la branche est borné en taille, jamais un lien symbolique suivi. Les signaux Git des worktrees suivent la même branche retenue.
# Une dépendance est levée dès que son statut effectif est `Fait`, même sur une branche non fusionnée : l'issue suivante porte alors « empilée sur <branche> » (et non « bloquée »).
# La prochaine issue prête suit la même règle que etat-issues.sh --prochaine, calculée sans relancer ce script (les branches locales sont lues une seule fois par génération). À la limite de travail en cours des issues (WIP_LIMIT_ISSUES_IN_PROGRESS), aucune n’est prête : « aucune : limite de travail en cours atteinte (<compte>/<limite>) » (PRD 016, RG-13).
# Avancement des besoins : la carte d'un besoin affiche le compte de ses issues par statut effectif (« 5/6 Fait · 1 En cours ») et « à vérifier : <motif> » si le statut du backlog diverge ;
# backlog.md et les fichiers d'issue ne sont jamais modifiés, la seule écriture est le fichier de sortie.
# Sans --boucle <secondes>, une seule génération ; avec, la boucle recharge le code à chaque tour, sauf ses propres options (`--sortie`, `--attente`, `--boucle`, `--theme`, à relancer pour les changer).
# Chaque Kanban défile dans un viewport (70vh, en-têtes fixes) ; la colonne « Fait » va de la plus récente à la moins récente (date du dernier commit du fichier de l'issue).
# Descriptif des cartes : premier paragraphe de « ## Objectif » (issue), colonne « Décisions » du backlog (besoin) ; rien si vide.
# Colonnes du tableau des besoins lues par leur nom d'en-tête (ID, Besoin, Priorité, Statut, PRD, Décisions, Dépend de), quelle que soit leur position ; l'en-tête est
# la première ligne d'un tableau, lue une seule fois, si elle a une cellule « ID » et qu'une ligne de séparation (|--|) la suit (Markdown) ; sinon le tableau est lu aux
# positions historiques et cette ligne est une donnée (une cellule de données qui vaut « ID » ailleurs qu'en première ligne ne change ni les cartes ni les colonnes) ; la description
# n'est jamais la colonne « Dépend de ». Dépendances entre besoins : la carte d'un besoin porte une ligne « dépend de <id> (<statut>) » par identifiant de sa cellule
# « Dépend de » (64 au plus, ordre de la cellule) ; le statut est celui de la ligne du backlog de la dépendance s'il est dans la table, sinon « inconnu ». Rien sans
# dépendance (cellule vide ou « - ») ni sans colonne. Les erreurs E15 et avis A18 du contrôle s'affichent dans la section « Contrôle des statuts ».
# Bandeau « Agents actifs » : lu dans <git-common-dir>/factory-agents.log, écrit par les hooks de l'outil d'agents (pour Claude Code :
# factory/hook-agents-claude.sh, installé par factory/sync-claude.sh). Format, seul contrat, une ligne par événement, champs séparés par une tabulation :
#   debut<TAB>epoch<TAB>agent_id<TAB>rôle<TAB>chemin du journal de l'agent | description<TAB>epoch<TAB>agent_id<TAB>texte | fin<TAB>epoch<TAB>agent_id
# Un agent avec debut sans fin est affiché ; dernière preuve = le plus récent du début et de la date de modification de son journal.
# Au-delà de AGENTS_SILENCE_MINUTES sans preuve : « sans nouvelles » ; au-delà de AGENTS_REMOVAL_MINUTES : retiré (configuration, voir lib-config.sh).
# Signaux Git de chaque worktree, sur l'issue dont la branche retenue (déclarée ou déduite) est la sienne : fichiers non commités et dernière activité (commit ou fichier modifié).
# Encart « Autres travaux » (après les issues) : une ligne par worktree dont la branche n'est la branche retenue d'aucune issue (une branche ambiguë y reste), hors develop, main et HEAD détaché,
# dans l'ordre de git worktree list : branche, puis le même signal (mêmes appels git, aucun de plus) ; « Aucun autre travail. » sinon.
# Carte « Release en attente » (PRD 019) : juste après la ligne « Généré le », le rappel de scripts/release-en-attente.sh (seul lecteur de la version et des tags), échappé, tant que la version de develop n'a pas de tag local ;
# aucune section si la version est taguée, le calcul impossible ou la clé VERSION_FILE vide. Au plus 4 appels Git ajoutés, aucun réseau, aucune écriture.
# Limites : une preuve d'activité, pas un état ; un agent arrêté sans hook de fin reste affiché « sans nouvelles » jusqu'au retrait.
# L'âge d'activité d'un worktree ne voit pas la modification d'un fichier existant dans un dossier entièrement non suivi : git status ne le
# montre que comme « dir/ » (-uall le détaillerait, au prix d'un parcours complet). Git en échec ou sans date de commit : « état Git illisible ».
# Colonnes limitées (PRD 016, RG-09 à RG-11) : issues En cours, issues En revue, besoins En cours ; clés WIP_LIMIT_… lues par limites_lire (lib-config.sh) au début de chaque génération, y compris
# en --boucle (une génération par tour) : une valeur refusée = code 64, ligne de RG-02 sur la sortie d'erreur, aucune page écrite (la page précédente reste). Le titre d'une colonne de limite non nulle
# affiche « compte/limite » ; à la limite, le texte « limite atteinte » ; au-delà, le texte « limite dépassée » et la classe limite-depassee (couleur de signal des palettes). Un dépassement reste un signal.
# Âge des cartes (PRD 016, RG-16 à RG-20, RG-26, RG-27) : chaque carte affiche depuis combien de jours elle est dans sa colonne (« âge : <n> j », « âge : < 1 j », « âge inconnu »), d'après le dernier commit,
# hors fusion, qui a changé son statut (champ « statut » de l'issue, cellule « Statut » du besoin) ; un statut modifié sans commit donne « âge : < 1 j (statut non commité) ». Une carte d'une colonne à seuil
# (issues En cours MAX_AGE_ISSUES_IN_PROGRESS, issues En revue MAX_AGE_ISSUES_IN_REVIEW, besoins Spécifié MAX_AGE_NEEDS_SPECIFIED ; 0 = sans seuil) dont l'âge dépasse strictement le seuil porte « trop vieille (seuil <s> j) ».
# Un seul appel à Git par génération (historique_lire, lib-besoins.sh) lit l'historique borné : HISTORY_DAYS jours (90) et HISTORY_COMMITS commits (1000) au plus, sur HEAD et les branches retenues, pour backlog.md et
# docs/issues/ seuls ; ni pilote de diff ni textconv exécuté. Au-delà de la borne, ou sans changement lu : « âge inconnu », jamais signalé. Les cinq clés sont validées au démarrage (code 64, comme les limites).
# Section « Pilotage » (PRD 016, RG-21 à RG-24 ; juste avant « Contrôle des statuts », toujours présente) : temps de cycle et débit des issues terminées sur les 28 derniers jours (4 semaines de 7 jours, la plus
# ancienne d'abord), lus dans l'historique ci-dessus (aucun appel à Git de plus) : « Temps de cycle (4 semaines) : moyen <x> j, médian <y> j, sur <n> issue(s) » (ou « aucune issue terminée ») et « Débit (issues passées
# à Fait par semaine, la plus ancienne d'abord) : <S1> · <S2> · <S3> · <S4> (total <t>) ». Une issue compte si son statut effectif est le dernier du cycle et si son plus ancien passage à ce statut, toutes références lues
# confondues, tombe dans la période ; une seule fois par identifiant, jamais Abandonnée. Temps de cycle : du plus ancien passage à En cours à ce passage (sans passage lu, ou durée négative : débit seulement) ; moyenne
# et médiane au dixième de jour le plus proche (demi arrondi vers le haut). Limites : un HISTORY_DAYS de moins de 28 jours tronque les mesures ; les dates de commit sont celles que leur auteur a déclarées.
# Lecture seule de bout en bout (RG-25) : la page est la seule écriture. Une génération sur 300 issues, 200 besoins et 5 000 commits : voir le cas cs04 (durée et surcoût mesurés).
#
# Thème (clé DASHBOARD_THEME, option --theme) : light (défaut), dark ou auto (suit prefers-color-scheme du navigateur). Style kanban néon, deux palettes de variables CSS (clair, sombre, 23 variables chacune, valeurs du PRD 017) ;
# Pico suit data-theme (« dark » ou « light » ; absent en auto, où Pico lit prefers-color-scheme). L'impression reste claire dans tous les thèmes, sans ombre. La seule requête externe est celle du navigateur vers Google Fonts (@import en tête de la feuille propre, display=swap) : le script n'en fait aucune.
#
# Usage : scripts/dashboard.sh [--sortie <fichier>] [--attente <secondes>] [--boucle <secondes>] [--theme light|dark|auto]
#   --sortie   fichier généré (défaut : dashboard.html à la racine du projet)
#   --attente  délai de rafraîchissement automatique de la page (défaut : 30)
#   --boucle   régénère le fichier toutes les <secondes> jusqu'à Ctrl-C (sinon une seule génération)
#   --theme    light, dark ou auto (défaut : DASHBOARD_THEME de la configuration, sinon light) ; anciennes valeurs clair et sombre : encore lues, avec un avertissement (lib-config.sh, PRD 020)
# Code de sortie : 0 ; 64 si les arguments, le thème ou une clé de limite, de seuil d'âge ou de borne de l'historique sont invalides ou si le dossier de --sortie n'existe pas (il n'est pas créé) ;
# 1 si une bibliothèque (lib-*.sh) est absente ou illisible, ou si la page ne peut pas être écrite (aucune page n'est alors écrite).
# Avec --boucle : 64 au démarrage, puis 130, 143 ou 129 sur INT, TERM ou HUP ; une génération en erreur n'arrête jamais la boucle.
set -uo pipefail

racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier_scripts="$(cd "$(dirname "$0")" && pwd)"
usage() { echo "Usage : $0 [--sortie <fichier>] [--attente <secondes>] [--boucle <secondes>] [--theme light|dark|auto]" >&2; exit 64; }

sortie="dashboard.html"; attente=30; boucle=""; theme=""
nombre() { case "$1" in ''|*[!0-9]*) return 1 ;; esac; [ "$1" -ge 1 ]; }
while [ $# -gt 0 ]; do
  case "$1" in
    --sortie) [ $# -ge 2 ] || usage; sortie="$2"; shift ;;
    --attente) [ $# -ge 2 ] && nombre "$2" || usage; attente="$2"; shift ;;
    --boucle) [ $# -ge 2 ] && nombre "$2" || usage; boucle="$2"; shift ;;
    --theme) [ $# -ge 2 ] || usage; theme="$2"; shift ;;
    *) usage ;;
  esac
  shift
done
case "$sortie" in /*) ;; *) sortie="$PWD/$sortie" ;; esac
if [ ! -d "$(dirname "$sortie")" ]; then
  echo "Erreur : le dossier de sortie « $(dirname "$sortie") » n'existe pas." >&2; exit 64
fi

cd "$racine" || exit 1
# Bibliothèque absente ou illisible (par exemple pendant une mise à jour) : échec (code 1), jamais une page générée sans ses fonctions.
# shellcheck source=lib-issues.sh
. "$dossier_scripts/lib-issues.sh" || exit 1
# shellcheck source=lib-config.sh
. "$dossier_scripts/lib-config.sh" || exit 1
# shellcheck source=lib-constats.sh
. "$dossier_scripts/lib-constats.sh" || exit 1 # constat_neutraliser : valeurs des lignes « dépend de » (PRD 011, RG-15)
# shellcheck source=lib-besoins.sh
. "$dossier_scripts/lib-besoins.sh" || exit 1 # BESOINS_AWK_DEPENDANCES : lecture de la cellule « Dépend de », partagée avec statuts.sh
minutes() { # minutes <clé> <défaut> : valeur de la clé, entier entre 1 et 999999 (borne : pas de dépassement en arithmétique), sinon code 64
  local v; v="$(config_valeur "$1" "$2")"
  case "$v" in ''|0*|*[!0-9]*|???????*) echo "$1 invalide : entier entre 1 et 999999 attendu (voir .factory.conf, .factory.local.conf, FACTORY_$1)." >&2; exit 64 ;; esac
  printf '%s' "$v"
}
silence_minutes="$(minutes AGENTS_SILENCE_MINUTES "$AGENTS_SILENCE_MINUTES_DEFAUT")" || exit 64
retrait_minutes="$(minutes AGENTS_REMOVAL_MINUTES "$AGENTS_REMOVAL_MINUTES_DEFAUT")" || exit 64
limites_lire # limites de travail en cours (lib-config.sh) : une clé refusée arrête le script (code 64, aucune page écrite), à chaque génération comme au démarrage de --boucle
ages_lire # seuils d'âge et bornes de l'historique (lib-config.sh, PRD 016, RG-01) : même règle de refus, avant tout appel à Git
# Lu sans perdre un saut de ligne final (config_valeur_exacte) : « dark » suivi d'un saut de ligne reste invalide. Option vide = non fournie.
if [ -z "$theme" ]; then config_valeur_exacte DASHBOARD_THEME "$DASHBOARD_THEME_DEFAUT" || exit 64; theme="$CONFIG_VALEUR"; fi
config_fixe_traduire DASHBOARD_THEME "$theme" || { echo "DASHBOARD_THEME invalide : light, dark ou auto attendu (voir .factory.conf, .factory.local.conf, FACTORY_DASHBOARD_THEME, --theme)." >&2; exit 64; }
theme="$CONFIG_FIXE"
case "$theme" in
  light) html_theme=' data-theme="light"'; color_scheme="light" ;;
  dark) html_theme=' data-theme="dark"'; color_scheme="dark" ;;
  auto) html_theme=""; color_scheme="light dark" ;;
esac
# Dossier git commun (absolu) : journal des agents et liste des worktrees ; vide hors dépôt git.
git_commun="$(git rev-parse --git-common-dir 2>/dev/null)" && git_commun="$(cd "$git_commun" 2>/dev/null && pwd)" || git_commun=""

# Statuts du cycle, dans l'ordre des colonnes : statuts_besoins, statuts_issues et statuts_classes_besoins (classe CSS, liste fermée, jamais le texte brut)
# viennent de la table unique (factory/scripts/statuts.table) chargée par lib-issues.sh ; les statuts hors cycle vont dans « (autre) ».
table_exiger
# Rang du champ « statut » dans les lignes produites par besoins_backlog et issues_dossier.
RANG_STATUT_BESOIN=4; RANG_STATUT_ISSUE=3
sep=$'\037' # séparateur de champs non blanc : les champs vides ne sont pas fusionnés par read

echappe() { # echappe <texte> : échappement HTML
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g' -e "s/'/\&#39;/g"
}
classe() { # classe <statut> : nom de classe CSS (cycle des besoins, puis des issues), « inconnu » hors cycle
  local i
  for i in "${!statuts_besoins[@]}"; do [ "${statuts_besoins[$i]}" = "$1" ] && { echo "${statuts_classes_besoins[$i]:-inconnu}"; return; }; done
  for i in "${!statuts_issues[@]}"; do [ "${statuts_issues[$i]}" = "$1" ] && { echo "${statuts_classes_issues[$i]:-inconnu}"; return; }; done
  echo inconnu
}
parmi() { # parmi <valeur> <liste...> : vrai si la valeur figure dans la liste
  local v="$1" x; shift
  for x in "$@"; do [ "$x" = "$v" ] && return 0; done
  return 1
}

besoins_backlog() { # lignes « id SEP besoin SEP priorité SEP statut SEP prd SEP décisions SEP dépendances » du tableau « Besoins fonctionnels »
  # Colonnes repérées par leur nom d'en-tête (ID, Besoin, Priorité, Statut, PRD, Décisions, Dépend de), quelle que soit leur position (PRD 011, RG-16) ; l'en-tête
  # est la première ligne d'un tableau (lignes « | » consécutives de la section), lue une seule fois, si elle a une cellule « ID » et qu'une ligne de séparation la suit ;
  # sinon, le tableau est lu aux positions historiques et cette ligne est une donnée. Contrairement à besoins_lire (lib-besoins.sh), Statut et PRD ne sont pas exigés : un nom absent garde sa
  # position historique (ID, Besoin, Priorité, Statut, PRD : 1re à 5e colonne ; PRD 011, RG-16 bis). La description est la colonne « Décisions » ; à défaut, la dernière, sauf si c'est
  # « Dépend de » (jamais une description, quelle que soit la colonne de ce nom). Un nom repris se lit dans sa dernière colonne, sauf « Dépend de » (la première), comme besoins_lire.
  # Dépendances (RG-15) : les identifiants de la cellule « Dépend de », lus par la fonction partagée
  # avec statuts.sh (BESOINS_AWK_DEPENDANCES, 64 au plus), chacun suivi du statut au backlog de la première ligne de cet identifiant (vide s'il n'en a pas), tous séparés
  # par DEP_SEP. Les caractères 0x1E et 0x1F (séparateurs de ce flux) d'une cellule sont remplacés par U+FFFD.
  [ -f backlog.md ] || return 0
  LC_ALL=C awk -v FS='|' -v OFS="$sep" "$BESOINS_AWK_DEPENDANCES"'
    # colonne(nom, défaut, première) : la dernière colonne de ce nom (la première si « première »), comme besoins_lire (lib-besoins.sh) ; défaut si le nom est absent
    function colonne(nom, defaut, premiere,   k, r) { r = defaut; for (k = 2; k <= NF; k++) if ($k == nom) { r = k; if (premiere) break }; return r }
    function normaliser(   i) {  # cellules de la ligne courante : séparateurs du flux neutralisés, « \| » littéral, espaces de bord retirés
      gsub(/[\036\037]/, "\357\277\275")
      gsub(/\\\|/, "\001")  # « \| » est un « | » littéral dans la cellule, pas un séparateur
      sub(/[[:space:]]+$/, ""); sub(/\|$/, "")  # « | » final facultatif (et fin de ligne \r) : aucune cellule fantôme
      for (i = 2; i <= NF; i++) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $i); gsub(/\001/, "|", $i) }
    }
    function positions_historiques() { cid = 2; clib = 3; cpri = 4; cst = 5; cprd = 6; cdec = 0; cdep = 0; split("", coldep) }
    function besoin() {  # la ligne courante (normalisée) est une ligne de données
      if ($cid ~ /^[-: ]+$/ || $cid == "" || $clib == "") return
      n++; id[n] = $cid; lib[n] = $clib; pri[n] = $cpri; st[n] = $cst; prd[n] = $cprd
      dec[n] = (cdec ? $cdec : ((NF in coldep) ? "" : $NF)); dep[n] = (cdep ? $cdep : "")
      if (!($cid in statut)) statut[$cid] = $cst
    }
    function vider() {  # première ligne en attente, sans ligne de séparation après elle : une donnée, lue aux positions historiques
      if (attente == "") return
      $0 = attente; attente = ""; normaliser(); positions_historiques(); besoin()
    }
    /^## / { section_besoins = ($0 ~ /^## Besoins fonctionnels/); vider(); actif = section_besoins; tableau = 0; next }
    !/^\|/ { vider(); tableau = 0; next }  # toute autre ligne termine le tableau en cours
    actif {
      if (attente != "") {  # deuxième ligne du tableau : la première est son en-tête si celle-ci est une ligne de séparation
        courant = $0; separation = (courant ~ /^\|[[:space:]]*:?-+:?[[:space:]]*(\|[[:space:]]*:?-+:?[[:space:]]*)*\|?[[:space:]]*$/)
        if (separation) {
          $0 = attente; attente = ""; normaliser()
          cid = colonne("ID", 2); clib = colonne("Besoin", 3); cpri = colonne("Priorité", 4); cst = colonne("Statut", 5); cprd = colonne("PRD", 6)
          cdec = colonne("Décisions", 0); cdep = colonne("Dépend de", 0, 1)
          split("", coldep); for (k = 2; k <= NF; k++) if ($k == "Dépend de") coldep[k] = 1  # toutes les colonnes « Dépend de » : jamais une description
          next
        }
        vider(); $0 = courant
      }
      if (!tableau) {  # première ligne du tableau : en-tête possible si elle a une cellule « ID » (décidé à la ligne suivante) ; sinon positions historiques
        tableau = 1; positions_historiques(); brut = $0; normaliser()
        if (colonne("ID", 0)) { attente = brut; next }
        besoin(); next
      }
      normaliser(); besoin()
    }
    END {
      vider()
      for (r = 1; r <= n; r++) {
        dependances(dep[r]); liste = ""
        if (ndep) { m = split(dliste, ids, "\036"); for (k = 1; k <= m; k++) liste = liste (k > 1 ? "\036" : "") ids[k] "\036" statut[ids[k]] }
        print id[r], lib[r], pri[r], st[r], prd[r], dec[r], liste
      }
    }
  ' backlog.md
}

issue_objectif() { # issue_objectif <fichier> : premier paragraphe de la section « ## Objectif », sur une ligne ; vide si absent
  awk '
    NR == 1 && $0 == "---" { entete = 1; next }
    entete { if ($0 == "---") entete = 0; next }
    /^## / { if (actif) exit; actif = ($0 ~ /^## Objectif[[:space:]]*$/); next }
    actif { if ($0 ~ /^[[:space:]]*$/) { if (texte != "") exit; next } gsub(/^[[:space:]]+|[[:space:]]+$/, ""); texte = (texte == "" ? $0 : texte " " $0) }
    END { print texte }
  ' "$1"
}
issue_date() { # issue_date <fichier> : date (epoch) du dernier commit du fichier, à défaut de sa modification ; 0 si inconnue
  local d
  d="$(git log -1 --format=%ct -- "$1" 2>/dev/null)"
  case "$d" in ''|*[!0-9]*) d="$(mtime "$1")" ;; esac
  case "$d" in ''|*[!0-9]*) d=0 ;; esac
  printf '%s' "$d"
}
besoins_dates() { # besoins_dates <lignes de besoins_backlog> <lignes de issues_dossier> : ajoute à chaque besoin la date de sa dernière issue (0 sans issue)
  local ligne id d m idi besoin
  while IFS= read -r ligne; do
    [ -n "$ligne" ] || continue
    id="${ligne%%"$sep"*}"; d=0
    while IFS="$sep" read -r idi _ _ _ besoin _ _ _ _ m _; do
      [ "$besoin" = "$id" ] && [ "${m:-0}" -gt "$d" ] && d="$m"
    done <<< "$2"
    printf '%s%s%s\n' "$ligne" "$sep" "$d"
  done <<< "$1"
}
mention_rattachement() { # mention_rattachement <fichier> : « branche : <nom> (déduite) » ou « branche ambiguë : <liste> » ; vide pour une branche déclarée ou aucune
  local b
  b="$(issue_branche_deduite "$1")"
  if [ -n "$b" ]; then printf 'branche : %s (déduite)' "$b"; return; fi
  b="$(issue_branches_ambigues "$1")"
  [ -z "$b" ] || printf 'branche ambiguë : %s' "$b"
}
issues_dossier() { # lignes « id SEP titre SEP statut effectif SEP dépendances SEP besoin (F-xx) SEP dernier commit de la branche SEP statut local SEP branche déclarée (réservée : plus lue, rangs stables, nettoyage F-09) SEP objectif SEP date (epoch) SEP mention de rattachement SEP branche retenue », dans l'ordre des fichiers
  local f deps ref
  while IFS= read -r f; do
    ref="$(issue_ref_branche "$f")" # une fois par issue : statut effectif, dernier commit et branche retenue en dépendent
    deps="$(issue_liste "$f" depend_de | paste -sd, - | sed 's/,/, /g')"
    printf '%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s\n' "$(issue_champ "$f" id)" "$sep" "$(issue_champ "$f" titre)" "$sep" "$(issue_statut_effectif "$f" "$ref")" "$sep" "$deps" "$sep" "$(issue_champ "$f" besoin)" "$sep" "$(issue_dernier_commit "$f" "$ref")" "$sep" "$(issue_champ "$f" statut)" "$sep" "$(issue_champ "$f" branche)" "$sep" "$(issue_objectif "$f")" "$sep" "$(issue_date "$f")" "$sep" "$(mention_rattachement "$f")" "$sep" "${ref#refs/heads/}"
  done < <(issue_fichiers)
}

# Besoin de chaque issue, rempli par generer (même rang que ids_issues et statuts_effectifs) ; le besoin d'une issue est comparé en texte littéral (RG-16).
besoins_issues=()
# avancement_besoin <id du besoin> : écrit « <f>/<n> Fait · <k> <statut>… » (RG-16) puis, sur la ligne suivante, le motif de divergence (RG-17) si le statut du backlog
# <statut du backlog> diverge ; rien pour un besoin sans issue. Les statuts hors cycle sont comptés comme « non Fait » (Q-13). Le dashboard n'écrit jamais dans backlog.md (RG-18).
avancement_besoin() { # avancement_besoin <id du besoin> <statut du backlog>
  local i=0 n=0 fait=0 afaire=0 demarrees=0 s k ligne="" motif="" vus=() comptes=()
  while [ "$i" -lt "${#ids_issues[@]}" ]; do
    if [ "${besoins_issues[$i]}" = "$1" ]; then
      s="${statuts_effectifs[$i]}"; n=$((n + 1))
      k=0; while [ "$k" -lt "${#vus[@]}" ] && [ "${vus[$k]}" != "$s" ]; do k=$((k + 1)); done
      if [ "$k" -eq "${#vus[@]}" ]; then vus+=("$s"); comptes+=(1); else comptes[$k]=$((comptes[k] + 1)); fi
    fi
    i=$((i + 1))
  done
  [ "$n" -gt 0 ] || return 0
  k=0
  while [ "$k" -lt "${#vus[@]}" ]; do # démarrées : du rang de « En cours » à « Fait » (l'ordre vient de la table)
    case "${vus[$k]}" in Fait) fait=${comptes[$k]} ;; "À faire") afaire=${comptes[$k]} ;; esac
    ! statut_depuis issue "${vus[$k]}" "En cours" || demarrees=$((demarrees + ${comptes[$k]}))
    k=$((k + 1))
  done
  ligne="$fait/$n Fait"
  for s in "${statuts_issues[@]}"; do # les statuts du cycle, dans l'ordre de la table, hors « Fait » déjà écrit
    [ "$s" != "Fait" ] || continue
    k=0; while [ "$k" -lt "${#vus[@]}" ]; do [ "${vus[$k]}" != "$s" ] || ligne="$ligne · ${comptes[$k]} $s"; k=$((k + 1)); done
  done
  k=0 # puis les statuts hors du cycle des issues, dans l'ordre où ils apparaissent
  while [ "$k" -lt "${#vus[@]}" ]; do statut_rang issue "${vus[$k]}" || ligne="$ligne · ${comptes[$k]} ${vus[$k]}"; k=$((k + 1)); done
  if statut_avant_travail besoin "$2"; then
    [ "$demarrees" -eq 0 ] || motif="des issues sont déjà démarrées"
  else
    case "$2" in
      "En cours")
        if [ "$fait" -eq "$n" ]; then motif="toutes les issues sont Fait"
        elif [ "$afaire" -eq "$n" ]; then motif="aucune issue démarrée"; fi ;;
      "En revue") [ "$afaire" -ne "$n" ] || motif="aucune issue démarrée" ;;
      "Fait") if [ "$fait" -lt "$n" ]; then if [ $((n - fait)) -eq 1 ]; then motif="1 issue non Fait"; else motif="$((n - fait)) issues non Fait"; fi; fi ;;
    esac
  fi
  printf '%s\n%s\n' "$ligne" "$motif"
}

# liens_dependances <dépendances de besoins_backlog> : une ligne de détail « dépend de <id> (<statut>) » par dépendance, dans l'ordre de la cellule (PRD 011, RG-15) ;
# le statut est celui de la ligne du backlog de la dépendance s'il est dans la table des besoins (cycle ou hors cycle), sinon « inconnu » (identifiant absent, statut
# hors table). Valeurs neutralisées (constat_neutraliser : contrôles retirés, 120 caractères au plus) puis échappées en HTML.
liens_dependances() {
  local reste="$1" dep statut
  while [ -n "$reste" ]; do
    dep="${reste%%"$DEP_SEP"*}"; reste="${reste#*"$DEP_SEP"}"
    statut="${reste%%"$DEP_SEP"*}"; case "$reste" in *"$DEP_SEP"*) reste="${reste#*"$DEP_SEP"}" ;; *) reste="" ;; esac
    table_statut_connu besoin "$statut" || statut=inconnu
    constat_neutraliser "$dep"
    printf '<span class="detail">dépend de %s (%s)</span>' "$(echappe "$neutre")" "$(echappe "$statut")"
  done
}
# age_carte <issue|besoin> <identifiant> <statut de la carte> : « âge » de la carte, lu dans l'historique de generer (RG-17), et, au-delà du seuil de sa colonne, « trop vieille (seuil <s> j) » (RG-19).
# Âge = maintenant moins la date du plus récent changement de statut ; statut courant différent de celui que pose ce changement : « statut non commité » ; aucun changement lu : « âge inconnu »,
# jamais signalé. Date dans le futur : « < 1 j » (« &lt; » dans la page). Le seuil et l'âge sont des entiers validés (ages_lire, historique_lire) : rien de lu n'entre dans la page, la classe est fixe.
age_carte() {
  local entite="$1" cle texte secondes vieille=""
  case "$entite" in issue) cle=i ;; *) cle=b ;; esac
  if ! historique_chercher "$cle" "$2"; then texte="âge inconnu"
  elif [ "$h_valeur" != "$3" ]; then texte="âge : &lt; 1 j (statut non commité)"
  else
    secondes=$((maintenant - h_dernier)) # négatif (date de commit dans le futur) : « < 1 j » et jamais trop vieille
    if [ "$secondes" -lt 86400 ]; then texte="âge : &lt; 1 j"; else texte="âge : $((secondes / 86400)) j"; fi
    ! colonne_seuil "$entite" "$3" || [ "$seuil" -eq 0 ] || [ "$secondes" -le $((seuil * 86400)) ] || vieille=1
  fi
  printf '<span class="detail age">%s</span>' "$texte"
  [ -z "$vieille" ] || printf '<span class="marqueur marqueur-vieille">trop vieille (seuil %s j)</span>' "$seuil"
}
carte_besoin() { # carte_besoin <ligne de besoins_backlog>
  local id libelle priorite statut prd decisions dependances avancement motif
  IFS="$sep" read -r id libelle priorite statut prd decisions dependances _ <<< "$1"
  { IFS= read -r avancement; IFS= read -r motif; } < <(avancement_besoin "$id" "$statut")
  printf '<div class="carte"><strong>%s</strong> <span class="titre">%s</span>' "$(echappe "$id")" "$(echappe "$libelle")"
  age_carte besoin "$id" "$statut"
  [ -z "$priorite" ] || printf '<span class="detail">%s</span>' "$(echappe "$priorite")"
  [ -z "$avancement" ] || printf '<span class="detail">%s</span>' "$(echappe "$avancement")"
  [ -z "$motif" ] || printf '<span class="detail">à vérifier : %s</span>' "$(echappe "$motif")"
  [ -z "$prd" ] || printf '<span class="detail">PRD : %s</span>' "$(echappe "$prd")"
  liens_dependances "$dependances"
  [ -z "$decisions" ] || printf '<span class="detail desc">%s</span>' "$(echappe "$decisions")"
  printf '</div>\n'
}

# Contexte des cartes d'issues, rempli par generer : issue prête (prochaine_issue) et, par identifiant, statut effectif, statut local et branche retenue.
prochaine=""; ids_issues=(); statuts_effectifs=(); statuts_lus=(); branches_retenues=()
rang_issue() { # rang_issue <id> : rang de l'issue dans les tableaux ci-dessus ; code 1 si elle n'existe pas
  local i=0
  while [ "$i" -lt "${#ids_issues[@]}" ]; do
    [ "${ids_issues[$i]}" = "$1" ] && { printf '%s' "$i"; return 0; }
    i=$((i + 1))
  done
  return 1
}
# etat_dependances <statut effectif> <dépendances « a, b »> : écrit « bloquee » ou « empilee <branches, séparées par « , »> » ou rien.
# Une issue À faire est bloquée dès qu'une dépendance n'est pas levée (statut effectif autre que Fait, ou identifiant inexistant) ; sinon, une dépendance Fait
# seulement sur sa branche (statut local différent de Fait) la rend « empilée sur » cette branche (noms sans doublon, ordre des dépendances).
etat_dependances() {
  local dep r empilee=""
  [ "$1" = "À faire" ] || return 0
  while IFS= read -r dep; do
    [ -n "$dep" ] || continue
    r="$(rang_issue "$dep")" || { echo bloquee; return 0; }
    [ "${statuts_effectifs[$r]}" = "Fait" ] || { echo bloquee; return 0; }
    if [ "${statuts_lus[$r]}" != "Fait" ] && [ -n "${branches_retenues[$r]}" ]; then
      case ", $empilee, " in *", ${branches_retenues[$r]}, "*) ;; *) empilee="${empilee:+$empilee, }${branches_retenues[$r]}" ;; esac
    fi
  done < <(printf '%s\n' "$2" | tr ',' '\n' | sed 's/^ *//; s/ *$//')
  [ -z "$empilee" ] || echo "empilee $empilee"
}
# prochaine_issue <lignes de issues_dossier> : identifiant de la première issue (ordre des fichiers) dont le statut effectif est « À faire » et dont aucune dépendance n'est bloquante (RG-14).
# Même règle que etat-issues.sh --prochaine (CA-14 les compare), calculée ici sur les statuts déjà lus : lancer ce script relirait les branches locales (RG-21 : une seule lecture par génération).
# Règle dupliquée dans etat-issues.sh (--prochaine) : modifier les deux ensemble ; gardes : ca14, ca12 (limite atteinte : prochaine_limitee).
prochaine_issue() {
  local id statut deps
  while IFS="$sep" read -r id _ statut deps _; do
    [ "$statut" = "À faire" ] || continue
    [ "$(etat_dependances "$statut" "$deps")" = bloquee ] || { printf '%s' "$id"; return; }
  done <<< "$1"
}
# prochaine_limitee : si la limite des issues En cours n'est pas 0 et que leur nombre (statut effectif, celui des cartes de la colonne) l'atteint, aucune issue n'est prête :
# vide $prochaine et met dans $prochaine_limite la mention « aucune : limite de travail en cours atteinte (<compte>/<limite>) » (RG-13, même règle que etat-issues.sh --prochaine, RG-12).
prochaine_limitee() {
  local compte=0 s
  [ "$limite_issues_en_cours" -gt 0 ] || return 0
  for s in ${statuts_effectifs[@]+"${statuts_effectifs[@]}"}; do [ "$s" != "En cours" ] || compte=$((compte + 1)); done
  [ "$compte" -ge "$limite_issues_en_cours" ] || return 0
  prochaine=""; prochaine_limite="aucune : limite de travail en cours atteinte ($compte/$limite_issues_en_cours)"
}
carte_issue() { # carte_issue <ligne de issues_dossier>
  local id titre statut deps besoin commit objectif mention retenue signal dependances marques="" etats=""
  IFS="$sep" read -r id titre statut deps besoin commit _ _ objectif _ mention retenue <<< "$1"
  if [ -n "$prochaine" ] && [ "$id" = "$prochaine" ]; then
    etats=" prochaine"; marques='<span class="marqueur marqueur-prochaine">prochaine</span>'
  fi
  dependances="$(etat_dependances "$statut" "$deps")"
  case "$dependances" in
    bloquee) etats="$etats bloquee"; marques="$marques"'<span class="marqueur marqueur-bloquee">bloquée</span>' ;;
    empilee*) marques="$marques<span class=\"marqueur marqueur-empilee\">empilée sur $(echappe "${dependances#empilee }")</span>" ;;
  esac
  printf '<div class="carte%s"><strong>%s</strong> <span class="titre">%s</span>%s' "$etats" "$(echappe "$id")" "$(echappe "$titre")" "$marques"
  age_carte issue "$id" "$statut"
  [ -z "$objectif" ] || printf '<span class="detail desc">%s</span>' "$(echappe "$objectif")"
  [ -z "$besoin" ] || printf '<span class="detail">%s</span>' "$(echappe "$besoin")"
  [ -z "$deps" ] || printf '<span class="detail">dépend de : %s</span>' "$(echappe "$deps")"
  [ -z "$mention" ] || printf '<span class="detail">%s</span>' "$(echappe "$mention")"
  [ -z "$commit" ] || printf '<span class="detail">dernier commit : %s</span>' "$(echappe "$commit")"
  signal="$(signal_branche "$retenue")"
  [ -z "$signal" ] || printf '<span class="detail signal">%s</span>' "$signal"
  printf '</div>\n'
}

duree() { # duree <secondes> : « moins d'1 min », « 12 min » ou « 2 h 05 » (négatif = 0 : horloge en avance)
  local s="$1"; [ "$s" -ge 0 ] || s=0
  if [ "$s" -lt 60 ]; then printf "moins d'1 min"
  elif [ "$s" -lt 3600 ]; then printf '%d min' $((s / 60))
  else printf '%d h %02d' $((s / 3600)) $((s % 3600 / 60)); fi
}
mtime() { # mtime <fichier> : date de modification (epoch), GNU puis BSD ; rien si absent
  stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null
}

# Signaux Git, calculés une fois par génération (signaux_worktrees) puis cherchés par branche ; tableaux indexés (bash 3.2, pas d'associatif).
wt_branches=(); wt_signaux=()
signaux_worktrees() { # signaux_worktrees <maintenant> : pour chaque worktree accessible sur une branche, « n fichiers non commités · activité il y a … »
  local ligne dossier="" branche="" entree n chemins activite c m rc
  wt_branches=(); wt_signaux=()
  [ -n "$git_commun" ] || return 0
  while IFS= read -r ligne; do
    case "$ligne" in
      "worktree "*) dossier="${ligne#worktree }"; branche="" ;;
      "branch refs/heads/"*) branche="${ligne#branch refs/heads/}" ;;
      "")
        if [ -n "$branche" ] && [ -d "$dossier" ]; then
          # --no-optional-locks : jamais de réécriture de l'index, donc jamais l'index.lock d'un agent au travail. Aucun contenu lu.
          # Le code de sortie de git suit la liste (entrée « rc:<code> », jamais confondue avec un chemin : ceux-ci commencent par « XY »).
          n=0; chemins=(); rc=1
          while IFS= read -r -d '' entree; do
            case "$entree" in "rc:"*) rc="${entree#rc:}"; continue ;; esac
            n=$((n + 1))
            [ "${#chemins[@]}" -ge 200 ] || chemins+=("${entree:3}")
            case "$entree" in R*|C*) IFS= read -r -d '' _ ;; esac # renommage ou copie : le chemin d'origine suit dans une entrée de plus
          done < <(git --no-optional-locks -C "$dossier" status --porcelain -z 2>/dev/null; printf 'rc:%d\0' "$?")
          activite="$(git --no-optional-locks -C "$dossier" log -1 --format=%ct 2>/dev/null)" || activite=0
          case "$activite" in ''|*[!0-9]*) activite=0 ;; esac
          if [ "$rc" != 0 ] || [ "$activite" -eq 0 ]; then # git en échec ou activité inconnue : ne rien affirmer, ni compte ni durée
            wt_branches+=("$branche"); wt_signaux+=("état Git illisible")
            dossier=""; branche=""; continue
          fi
          if [ "${#chemins[@]}" -gt 0 ]; then # au plus 200 fichiers, en un seul appel de stat (GNU puis BSD)
            for m in $(cd "$dossier" && { stat -c %Y -- "${chemins[@]}" 2>/dev/null || stat -f %m -- "${chemins[@]}" 2>/dev/null; }); do
              case "$m" in ''|*[!0-9]*) continue ;; esac
              [ "$m" -le "$activite" ] || activite="$m"
            done
          fi
          case "$n" in 0) c="aucun fichier non commité" ;; 1) c="1 fichier non commité" ;; *) c="$n fichiers non commités" ;; esac
          wt_branches+=("$branche"); wt_signaux+=("$c · activité il y a $(duree $(( $1 - activite )))")
        fi
        dossier=""; branche="" ;;
    esac
  done < <(git --no-optional-locks worktree list --porcelain 2>/dev/null; echo)
}
signal_branche() { # signal_branche <branche> : signal du worktree de cette branche, vide sans worktree
  local i=0
  [ -n "$1" ] || return 0
  while [ "$i" -lt "${#wt_branches[@]}" ]; do
    [ "${wt_branches[$i]}" = "$1" ] && { printf '%s' "${wt_signaux[$i]}"; return; }
    i=$((i + 1))
  done
}

agents_actifs() { # agents_actifs <maintenant> : section du bandeau, lue dans le journal des hooks
  local journal="$git_commun/factory-agents.log" id debut role chemin desc preuve m age n=0
  printf '<section id="agents-actifs">\n<h2>Agents actifs</h2>\n'
  if [ -z "$git_commun" ] || [ ! -f "$journal" ]; then
    printf '<p>Aucun agent signalé (journal absent : hooks non installés, ou aucun sous-agent lancé depuis l'"'"'installation ; voir factory/sync-claude.sh).</p>\n</section>\n'; return
  fi
  # Une passe : candidats = debut sans fin ultérieure, dans l'ordre des débuts, avec leur dernière description. Ligne malformée ignorée.
  while IFS="$sep" read -r id debut role chemin desc; do
    [ -n "$id" ] || continue
    preuve="$debut"
    if [ -n "$chemin" ] && [ -e "$chemin" ]; then m="$(mtime "$chemin")"; [ -n "$m" ] && [ "$m" -gt "$preuve" ] && preuve="$m"; fi
    age=$(( $1 - preuve )); [ "$age" -ge 0 ] || age=0
    [ "$age" -lt $((retrait_minutes * 60)) ] || continue
    [ "$n" -gt 0 ] || printf '<ul>\n'
    n=$((n + 1))
    if [ "$age" -lt $((silence_minutes * 60)) ]; then
      printf '<li class="agent-actif"><strong>%s</strong> %sdepuis %s</li>\n' "$(echappe "$role")" "${desc:+$(echappe "$desc") }" "$(duree $(( $1 - debut )))"
    else
      printf '<li class="agent-sans-nouvelles"><strong>%s</strong> %ssans nouvelles depuis %s</li>\n' "$(echappe "$role")" "${desc:+$(echappe "$desc") }" "$(duree "$age")"
    fi
  done < <(awk -F'\t' -v OFS="$sep" '
    $3 !~ /^[A-Za-z0-9_-]+$/ || $2 !~ /^[0-9]+$/ || length($2) > 12 { next }
    $1 == "debut" && NF == 5 { if (!($3 in rang)) { rang[$3] = ++n; ids[n] = $3 } debut[$3] = $2; role[$3] = $4; chemin[$3] = $5; fini[$3] = 0; next }
    $1 == "description" && NF == 4 { desc[$3] = $4; next }
    $1 == "fin" && NF == 3 { fini[$3] = 1; next }
    END { for (i = 1; i <= n; i++) { id = ids[i]; if (!fini[id]) print id, debut[id], role[id], chemin[id], desc[id] } }
  ' "$journal")
  if [ "$n" -gt 0 ]; then printf '</ul>\n'; else printf '<p>Aucun agent signalé.</p>\n'; fi
  printf '</section>\n'
}

dans_colonne() { # dans_colonne <statut lu> <colonne> <statuts du cycle...> : la colonne « (autre) » reçoit les statuts hors du cycle
  local statut="$1" colonne="$2"; shift 2
  if [ "$colonne" = "(autre)" ]; then ! parmi "$statut" "$@"; else [ "$statut" = "$colonne" ]; fi
}
titre_colonne() { # titre_colonne <issue|besoin> <statut> <compte> : le titre de la colonne ; une colonne limitée (limite non nulle) affiche « compte/limite » (PRD 016, RG-09)
  local entite="$1" statut="$2" compte="$3" limite classes
  if ! colonne_limite "$entite" "$statut" || [ "$limite" -eq 0 ]; then # sans limite : le titre d'avant ce besoin
    printf '<h3 class="statut-%s">%s (%s)</h3>\n' "$(classe "$statut")" "$(echappe "$statut")" "$compte"; return
  fi
  classes="statut-$(classe "$statut")"
  if [ "$compte" -gt "$limite" ]; then
    printf '<h3 class="%s limite-depassee">%s (%s/%s) <span class="limite">limite dépassée</span></h3>\n' "$classes" "$(echappe "$statut")" "$compte" "$limite"
  elif [ "$compte" -eq "$limite" ]; then
    printf '<h3 class="%s">%s (%s/%s) <span class="limite">limite atteinte</span></h3>\n' "$classes" "$(echappe "$statut")" "$compte" "$limite"
  else
    printf '<h3 class="%s">%s (%s/%s)</h3>\n' "$classes" "$(echappe "$statut")" "$compte" "$limite"
  fi
}
kanban() { # kanban <issue|besoin> <lignes> <rang du statut> <rang de la date> <fonction de carte> <statuts du cycle...> : une colonne par statut, plus « (autre) » si besoin
  local entite="$1" lignes="$2" rang="$3" rang_date="$4" carte="$5"; shift 5
  local ligne s i n d rang_trie autre=0; local -a ordre=()
  local -a liste=() statuts_liste=() colonnes=("$@")
  while IFS= read -r ligne; do
    [ -n "$ligne" ] || continue
    s="$(printf '%s' "$ligne" | cut -d "$sep" -f "$rang")"
    liste+=("$ligne"); statuts_liste+=("$s")
    parmi "$s" "$@" || autre=1
  done <<< "$lignes"
  [ "$autre" -eq 0 ] || colonnes+=("(autre)")
  printf '<div class="kanban">\n'
  for s in "${colonnes[@]}"; do
    n=0; i=0
    while [ "$i" -lt "${#liste[@]}" ]; do dans_colonne "${statuts_liste[$i]}" "$s" "$@" && n=$((n + 1)); i=$((i + 1)); done
    printf '<div class="colonne">\n%s\n' "$(titre_colonne "$entite" "$s" "$n")"
    i=0; ordre=()
    while [ "$i" -lt "${#liste[@]}" ]; do dans_colonne "${statuts_liste[$i]}" "$s" "$@" && ordre+=("$i"); i=$((i + 1)); done
    if [ "$s" = "Fait" ] && [ "${#ordre[@]}" -gt 1 ]; then # la plus récente d'abord ; à date égale, l'ordre d'origine
      rang_trie="$(for i in "${ordre[@]}"; do d="$(printf '%s' "${liste[$i]}" | cut -d "$sep" -f "$rang_date")"; printf '%s %s\n' "${d:-0}" "$i"; done | sort -s -k1,1nr | cut -d' ' -f2)"
      ordre=(); while IFS= read -r i; do ordre+=("$i"); done <<< "$rang_trie" # bash 3.2 (macOS) n'a pas mapfile
    fi
    for i in ${ordre[@]+"${ordre[@]}"}; do "$carte" "${liste[$i]}"; done
    [ "$n" -gt 0 ] || printf '<p class="vide">—</p>\n'
    printf '</div>\n'
  done
  printf '</div>\n'
}

encart_en_cours() { # encart_en_cours <lignes de issues_dossier> : issues En cours et En revue, ou « Aucune issue en cours. »
  local id titre statut retenue signal n=0
  printf '<section id="en-cours">\n<h2>En cours</h2>\n'
  while IFS="$sep" read -r id titre statut _ _ _ _ _ _ _ _ retenue; do
    statut_en_travail issue "$statut" || continue
    [ "$n" -gt 0 ] || printf '<ul>\n'
    n=$((n + 1))
    signal="$(signal_branche "$retenue")"
    printf '<li><strong>%s</strong> %s <span class="etiquette statut-%s">%s</span>%s</li>\n' "$(echappe "$id")" "$(echappe "$titre")" "$(classe "$statut")" "$(echappe "$statut")" "${signal:+ <span class=\"signal\">$signal</span>}"
  done <<< "$1"
  if [ "$n" -gt 0 ]; then printf '</ul>\n'; else printf '<p>Aucune issue en cours.</p>\n'; fi
  printf '</section>\n'
}

encart_autres_travaux() { # encart_autres_travaux <lignes de issues_dossier> : worktrees dont la branche n'est celle d'aucune issue (ni develop ni main), ou « Aucun autre travail. »
  local ligne retenue i=0 n=0 b
  local -a branches_issues=()
  while IFS= read -r ligne; do
    [ -n "$ligne" ] || continue
    IFS="$sep" read -r _ _ _ _ _ _ _ _ _ _ _ retenue <<< "$ligne"
    [ -z "$retenue" ] || branches_issues+=("$retenue")
  done <<< "$1"
  printf '<section id="autres-travaux">\n<h2>Autres travaux</h2>\n'
  while [ "$i" -lt "${#wt_branches[@]}" ]; do # ordre de git worktree list, signaux déjà calculés par signaux_worktrees
    b="${wt_branches[$i]}"
    if [ "$b" != develop ] && [ "$b" != main ] && ! parmi "$b" ${branches_issues[@]+"${branches_issues[@]}"}; then
      [ "$n" -gt 0 ] || printf '<ul>\n'
      n=$((n + 1))
      printf '<li><strong>%s</strong> <span class="signal">%s</span></li>\n' "$(echappe "$b")" "${wt_signaux[$i]}"
    fi
    i=$((i + 1))
  done
  if [ "$n" -gt 0 ]; then printf '</ul>\n'; else printf '<p>Aucun autre travail.</p>\n'; fi
  printf '</section>\n'
}

# Pilotage (PRD 016, RG-21 à RG-24) : temps de cycle et débit des issues terminées sur les 28 derniers jours (4 semaines de 7 jours, la plus ancienne d'abord), lus dans l'historique de generer
# (historique_lire : aucun appel à Git de plus, RG-26). Une issue compte si son statut effectif est le dernier du cycle des issues et si la date de son plus ancien passage à ce statut, toutes références
# lues confondues, tombe entre maintenant moins 28 jours et maintenant ; un identifiant ne compte qu'une fois. Temps de cycle = cette date moins celle du plus ancien passage au premier statut en travail
# (une issue sans tel passage lu, ou de durée négative, est comptée au débit seulement). Moyenne et médiane en jours, au dixième le plus proche (demi arrondi vers le haut), virgule décimale.
# Rien de lu n'entre dans la page : seuls des entiers calculés ici sont écrits.
pilotage() { # pilotage <maintenant> : section « Pilotage »
  local maintenant="$1" derniere=$((${#statuts_issues[@]} - 1)) debut vus=$'\n' k id semaine duree n=0 total=0 somme=0 s1=0 s2=0 s3=0 s4=0 durees=() tries milieu moyen mediane
  debut=$((maintenant - 28 * 86400))
  for k in "${!ids_issues[@]}"; do
    id="${ids_issues[$k]}"
    [ "${statuts_effectifs[$k]}" = "${statuts_issues[$derniere]}" ] || continue
    case "$vus" in *$'\n'"$id"$'\n'*) continue ;; esac
    vus="$vus$id"$'\n'
    historique_chercher i "$id" || continue
    case "$h_premier_fin" in ''|*[!0-9]*) continue ;; esac
    [ "$h_premier_fin" -ge "$debut" ] && [ "$h_premier_fin" -le "$maintenant" ] || continue
    semaine=$(( (h_premier_fin - debut) / (7 * 86400) )); [ "$semaine" -le 3 ] || semaine=3
    case "$semaine" in 0) s1=$((s1 + 1)) ;; 1) s2=$((s2 + 1)) ;; 2) s3=$((s3 + 1)) ;; *) s4=$((s4 + 1)) ;; esac
    total=$((total + 1))
    case "$h_premier_travail" in ''|*[!0-9]*) continue ;; esac
    duree=$((h_premier_fin - h_premier_travail)); [ "$duree" -ge 0 ] || continue
    durees+=("$duree"); somme=$((somme + duree)); n=$((n + 1))
  done
  printf '<section id="pilotage">\n<h2>Pilotage</h2>\n'
  if [ "$n" -eq 0 ]; then
    printf '<p>Temps de cycle (4 semaines) : aucune issue terminée</p>\n'
  else
    tries=($(printf '%s\n' "${durees[@]}" | sort -n)); milieu=$((n / 2))
    moyen="$(dixiemes_de_jour "$somme" $((n * 8640)))"
    if [ $((n % 2)) -eq 1 ]; then mediane="$(dixiemes_de_jour "${tries[$milieu]}" 8640)"
    else mediane="$(dixiemes_de_jour $((tries[milieu - 1] + tries[milieu])) 17280)"; fi
    printf '<p>Temps de cycle (4 semaines) : moyen %s j, médian %s j, sur %s issue(s)</p>\n' "$moyen" "$mediane" "$n"
  fi
  printf '<p>Débit (issues passées à Fait par semaine, la plus ancienne d'"'"'abord) : %s · %s · %s · %s (total %s)</p>\n</section>\n' "$s1" "$s2" "$s3" "$s4" "$total"
}
dixiemes_de_jour() { # dixiemes_de_jour <secondes> <dénominateur en dixièmes de jour> : le quotient en jours au dixième le plus proche (demi arrondi vers le haut), virgule décimale
  local t=$(( (2 * $1 + $2) / (2 * $2) ))
  printf '%s,%s' $((t / 10)) $((t % 10))
}

# Contrôle des statuts (PRD 004, RG-26) : scripts/statuts.sh est exécuté une fois par génération, son code de sortie est ignoré (1 = erreurs trouvées, la page ne change pas de code).
# Le résultat n'est affiché que s'il a la forme du contrat de statuts.sh : lignes « ERREUR … » / « AVIS … » puis récapitulatif en dernière ligne, rien d'autre ; sinon (script absent ou non exécutable,
# usage, plantage, sortie inattendue) la section dit « Contrôle indisponible », sans chemin ni détail brut (la sortie d'erreur est jetée). Chaque ligne est échappée HTML avant d'être écrite.
RECAPITULATIF_AUCUNE_INCOHERENCE="STATUTS : 0 erreur(s), 0 avis"
controle_statuts() {
  local sortie_controle="" recapitulatif corps="" ligne ok=1 re='^STATUTS : [0-9]+ erreur\(s\), [0-9]+ avis$'
  sortie_controle="$("$dossier_scripts/statuts.sh" 2>/dev/null </dev/null)"
  recapitulatif="${sortie_controle##*$'\n'}"
  [[ $recapitulatif =~ $re ]] || ok=0
  if [ "$ok" -eq 1 ] && [ "$recapitulatif" != "$sortie_controle" ]; then
    corps="${sortie_controle%$'\n'*}"
    while IFS= read -r ligne; do
      case "$ligne" in "ERREUR "*|"AVIS "*) ;; *) ok=0 ;; esac
    done <<< "$corps"
    [ "$recapitulatif" != "$RECAPITULATIF_AUCUNE_INCOHERENCE" ] || ok=0 # aucune incohérence annoncée, mais des constats listés
  fi
  printf '<section id="controle-statuts">\n<h2>Contrôle des statuts</h2>\n'
  if [ "$ok" -eq 1 ] && corps="$(echappe "$corps")" && recapitulatif="$(echappe "$recapitulatif")"; then
    printf '<p>%s</p>\n' "$recapitulatif"
    if [ -z "$corps" ] && [ "$recapitulatif" = "$RECAPITULATIF_AUCUNE_INCOHERENCE" ]; then
      printf '<p>Aucune incohérence.</p>\n'
    elif [ -n "$corps" ]; then
      printf '<ul>\n%s\n</ul>\n' "$(printf '%s\n' "$corps" | sed -e 's|^\(ERREUR .*\)$|<li class="constat-erreur">\1</li>|' -e 's|^\(AVIS .*\)$|<li class="constat-avis">\1</li>|')"
    fi
  else
    printf '<p>Contrôle indisponible</p>\n'
  fi
  printf '</section>\n'
}

palette() { # palette <light|dark> : variables CSS des couleurs de la page (les règles ne citent que ces variables ; valeurs du PRD 017, RG-04, maquette F-36)
  case "$1" in
    light) cat <<'CSS'
--fond: #f4f3f8; --colonne: #ffffff; --carte: #fbfaff; --texte: #1c1830; --discret: #5b5675; --accent: #6d28d9; --trait: #e2def0;
--st-afaire: #9d4edd; --st-clarification: #b7791f; --st-specifie: #2563eb; --st-encours: #15803d; --st-enrevue: #c2410c; --st-fait: #0f766e; --st-inconnu: #5b5675;
--pastille: #ede9fe; --pastille-texte: #5b21b6; --pastille2: #ccfbf1; --pastille2-texte: #0f766e; --alerte: #b91c1c;
--prochaine: #2563eb; --bloquee: #dc2626; --empilee: #7c3aed; --marqueur-texte: #fff;
--limite-depassee-fond: #b91c1c; --limite-depassee-texte: #fff;
CSS
    ;;
    dark) cat <<'CSS'
--fond: #07060f; --colonne: #0c0b1a; --carte: #0f0e22; --texte: #e9e6ff; --discret: #a39fc4; --accent: #b794ff; --trait: #26234a;
--st-afaire: #c026d3; --st-clarification: #eab308; --st-specifie: #3b82f6; --st-encours: #22c55e; --st-enrevue: #f97316; --st-fait: #14b8a6; --st-inconnu: #a39fc4;
--pastille: #2e1065; --pastille-texte: #d8b4fe; --pastille2: #134e4a; --pastille2-texte: #5eead4; --alerte: #f87171;
--prochaine: #2563eb; --bloquee: #dc2626; --empilee: #7c3aed; --marqueur-texte: #fff;
--limite-depassee-fond: #f87171; --limite-depassee-texte: #07060f;
CSS
    ;;
  esac
}
# Palettes du thème choisi : light = claire seule ; dark = sombre seule ; auto = claire, puis sombre sous prefers-color-scheme. L'impression revient toujours à la claire.
palettes() {
  case "$theme" in
    light) printf ':root {\n'; palette light; printf '}\n' ;;
    dark) printf ':root {\n'; palette dark; printf '}\n' ;;
    auto) printf ':root {\n'; palette light; printf '}\n@media (prefers-color-scheme: dark) {\n:root {\n'; palette dark; printf '}\n}\n' ;;
  esac
  printf '@media print {\n:root {\n'; palette light; printf '}\n}\n'
}

carte_release() { # section « Release en attente » (PRD 019, RG-10, RG-11) : le rappel de scripts/release-en-attente.sh (seul lecteur de la version et des tags : D-139), échappé ; rien sinon
  # Un seul sous-processus : au plus 4 appels Git, aucun réseau, aucune écriture ; clé vide, version taguée ou calcul impossible : aucune sortie (la page reste celle d'avant).
  local sortie_cmd ligne
  sortie_cmd="$("$dossier_scripts/release-en-attente.sh" 2>/dev/null </dev/null)" || return 0
  case "$sortie_cmd" in "RELEASE EN ATTENTE : "*) ;; *) return 0 ;; esac
  printf '\n<section id="release-en-attente">\n<h2>Release en attente</h2>\n'
  while IFS= read -r ligne; do
    case "$ligne" in # les commandes du rappel sont les lignes en retrait, quel que soit leur nombre ou leur rang
      "  "*) printf '<pre><code>%s</code></pre>\n' "$(echappe "$ligne")" ;;
      *) printf '<p>%s</p>\n' "$(echappe "$ligne")" ;;
    esac
  done <<< "$sortie_cmd"
  printf '</section>\n'
}

generer() { # page complète sur la sortie standard
  local b i id statut_local statut_effectif besoin_issue retenue maintenant
  maintenant="$(date +%s)"
  rattachements_charger # une seule lecture des branches locales par génération, avant tout sous-shell qui lit les rattachements
  i="$(issues_dossier)"; b="$(besoins_dates "$(besoins_backlog)" "$i")"
  signaux_worktrees "$maintenant"
  ids_issues=(); statuts_effectifs=(); statuts_lus=(); branches_retenues=(); besoins_issues=()
  while IFS="$sep" read -r id _ statut_effectif _ besoin_issue _ statut_local _ _ _ _ retenue; do
    [ -n "$id" ] || continue
    ids_issues+=("$id"); statuts_effectifs+=("$statut_effectif"); statuts_lus+=("$statut_local"); branches_retenues+=("$retenue"); besoins_issues+=("$besoin_issue")
  done <<< "$i"
  refs_retenues=() # branches retenues des issues, sans doublon : lues avec HEAD par le seul appel Git de l'âge des cartes (RG-20, RG-26)
  for id in ${branches_retenues[@]+"${branches_retenues[@]}"}; do
    [ -z "$id" ] || parmi "refs/heads/$id" ${refs_retenues[@]+"${refs_retenues[@]}"} || refs_retenues+=("refs/heads/$id")
  done
  historique=$'\n\n'
  [ -z "$git_commun" ] || historique_lire "$maintenant" "$historique_jours" "$historique_commits" "En cours" "${statuts_issues[$((${#statuts_issues[@]} - 1))]}" ${refs_retenues[@]+"${refs_retenues[@]}"}
  prochaine="$(prochaine_issue "$i")"; prochaine_limite=""
  prochaine_limitee # limite des issues En cours atteinte : aucune issue prête (RG-13)
  cat <<HTML
<!DOCTYPE html>
<html lang="fr"$html_theme>
<head>
<meta charset="utf-8">
<meta http-equiv="refresh" content="$attente">
<meta name="color-scheme" content="$color_scheme">
<title>Dashboard</title>
<style>
$(cat "$racine/factory/assets/pico.classless.min.css" 2>/dev/null)
</style>
<style>
@import url("https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600;700&display=swap");
$(palettes)
:root { --pico-font-size: 90%; }
body { font-family: "JetBrains Mono", ui-monospace, SFMono-Regular, Menlo, monospace; margin: 0; color: var(--texte); background-color: var(--fond); }
main { padding-block: 1.5rem; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
h1 { margin-bottom: .2rem; color: var(--texte); } h2 { font-size: .8rem; text-transform: uppercase; letter-spacing: .12em; color: var(--discret); margin: 1.4rem 0 .5rem; }
pre, code { background: var(--carte); color: var(--texte); } pre { border: 1px solid var(--trait); border-radius: .4rem; }
#agents-actifs, #en-cours, #autres-travaux, #pilotage, #controle-statuts, #release-en-attente { background: var(--colonne); border: 1px solid var(--trait); border-radius: .5rem; padding: .1rem .9rem .6rem; margin-top: 1rem; }
section ul { padding-left: 0; list-style: none; } section li { margin: 0; padding: .3rem 0; list-style: none; background: none; border: 0; border-radius: 0; }
li[class^="agent-"]::before { content: ""; display: inline-block; width: .5rem; height: .5rem; margin-right: .5rem; border-radius: 50%; }
li.agent-actif::before { background: var(--st-encours); } li.agent-sans-nouvelles::before { background: var(--st-clarification); }
li.agent-sans-nouvelles { color: var(--discret); font-style: italic; }
li.constat-erreur { color: var(--alerte); border-left: 3px solid var(--alerte); padding-left: .6rem; }
li.constat-avis { color: var(--texte); border-left: 3px solid var(--st-clarification); padding-left: .6rem; }
.kanban { display: grid; grid-auto-flow: column; grid-auto-columns: minmax(12rem, 1fr); gap: .8rem; overflow-x: auto; overflow-y: auto; max-height: 70vh; padding-bottom: .5rem; }
.statut-afaire, .colonne:has(> .statut-afaire) { --c: var(--st-afaire); } .statut-clarification, .colonne:has(> .statut-clarification) { --c: var(--st-clarification); }
.statut-specifie, .colonne:has(> .statut-specifie) { --c: var(--st-specifie); } .statut-encours, .colonne:has(> .statut-encours) { --c: var(--st-encours); }
.statut-enrevue, .colonne:has(> .statut-enrevue) { --c: var(--st-enrevue); } .statut-fait, .colonne:has(> .statut-fait) { --c: var(--st-fait); }
.statut-inconnu, .colonne:has(> .statut-inconnu) { --c: var(--st-inconnu); }
.colonne { background: var(--colonne); border: 1px solid var(--trait); border-radius: .5rem; min-width: 0; }
.colonne:has(> [class*="statut-"]) { border-color: color-mix(in srgb, var(--c) 55%, var(--colonne)); }
.colonne h3 { position: sticky; top: 0; z-index: 1; margin: 0; padding: .5rem .7rem; font-size: .8rem; text-transform: uppercase; letter-spacing: .1em; color: var(--texte); background: color-mix(in srgb, var(--c) 14%, var(--colonne)); border-bottom: 1px solid color-mix(in srgb, var(--c) 45%, var(--colonne)); border-radius: .5rem .5rem 0 0; }
.carte { background: var(--carte); border: 1px solid var(--trait); border-radius: .4rem; margin: .5rem; padding: .5rem .6rem; overflow-wrap: anywhere; break-inside: avoid; }
.carte:hover { border-color: var(--accent); }
.carte.prochaine { border-left: 4px solid var(--prochaine); } .carte.bloquee { border-left: 4px solid var(--bloquee); }
.carte strong { color: var(--accent); font-weight: 700; }
.marqueur { display: inline-block; margin-left: .3rem; padding: 0 .4rem; border-radius: .6rem; font-size: .75rem; color: var(--marqueur-texte); }
.marqueur-prochaine { background: var(--prochaine); } .marqueur-bloquee { background: var(--bloquee); } .marqueur-empilee { background: var(--empilee); }
.marqueur-vieille { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }
.detail { display: block; width: fit-content; max-width: 100%; margin-top: .25rem; padding: .1rem .5rem; border-radius: .3rem; font-size: .8rem; background: var(--pastille); color: var(--pastille-texte); }
.detail.signal { background: var(--pastille2); color: var(--pastille2-texte); }
/* .detail.desc : la couleur de cette ligne est reprise par .carte .detail.desc (--discret), plus spécifique ; la ligne reste lue par une garde de 003 */
.detail.desc { color: var(--texte); margin-top: .2rem; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; overflow: hidden; } .detail.desc:hover { -webkit-line-clamp: unset; }
.carte .detail.desc { width: auto; padding: .3rem 0 0; background: none; color: var(--discret); border-top: 1px dashed var(--trait); border-radius: 0; }
.vide { margin: .5rem; padding: .5rem; text-align: center; font-size: .85rem; color: var(--discret); border: 1px dashed var(--trait); border-radius: .4rem; }
.etiquette { padding: 0 .4rem; border-radius: .6rem; font-size: .8rem; color: var(--texte); background: color-mix(in srgb, var(--c) 14%, var(--colonne)); border: 1px solid color-mix(in srgb, var(--c) 45%, var(--colonne)); }
.colonne h3.limite-depassee { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }
.limite { font-size: .8rem; font-weight: normal; }
@media screen {
  .colonne:has(> [class*="statut-"]) { box-shadow: 0 0 1.1rem color-mix(in srgb, var(--c) 12%, var(--fond)); }
  li.agent-actif::before { box-shadow: 0 0 .5rem var(--st-encours); }
}
@media (prefers-reduced-motion: no-preference) { .carte { transition: border-color .15s; } }
@media print {
  body { margin: 0; } h1, h2, h3, h4, p, li, strong, small, code, a { color: var(--texte); } * { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  .kanban { grid-auto-flow: row; grid-template-columns: repeat(auto-fit, minmax(9rem, 1fr)); overflow: visible; max-height: none; }
  .colonne h3.limite-depassee { background: var(--limite-depassee-fond); color: var(--limite-depassee-texte); }
}
</style>
</head>
<body>
<main>
<h1>Dashboard</h1>
<p>Généré le $(date '+%Y-%m-%d à %H:%M:%S'), rafraîchi toutes les ${attente} s.</p>$(carte_release)
$(agents_actifs "$maintenant")
$(encart_en_cours "$i")
<section id="besoins">
<h2>Besoins</h2>
$(kanban besoin "$b" "$RANG_STATUT_BESOIN" 8 carte_besoin "${statuts_besoins[@]}")
</section>
<section id="issues">
<h2>Issues</h2>
<p>$(if [ -n "$prochaine" ]; then printf 'Prochaine issue prête : <strong>%s</strong>' "$(echappe "$prochaine")"; elif [ -n "$prochaine_limite" ]; then printf 'Prochaine issue prête : <strong>%s</strong>' "$prochaine_limite"; else printf 'Aucune issue prête.'; fi)</p>
$(kanban issue "$i" "$RANG_STATUT_ISSUE" 10 carte_issue "${statuts_issues[@]}")
</section>
$(encart_autres_travaux "$i")
$(pilotage "$maintenant")
$(controle_statuts)
</main>
</body>
</html>
HTML
}

# Fichier temporaire en cours d'écriture : supprimé à la sortie, y compris sur erreur ou interruption (Ctrl-C en --boucle).
tmp=""
trap '[ -z "$tmp" ] || rm -f "$tmp"' EXIT
trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
droits_umask="$(printf '%o' $(( 0666 & ~0$(umask) )))" # mktemp crée en 0600 : la page doit être lisible comme tout fichier créé

ecrire() { # écriture atomique : un navigateur ne lit jamais une page à moitié écrite
  # Fenêtre connue : un signal reçu entre la création du temporaire par mktemp et l'affectation de tmp laisse ce temporaire (trap EXIT sans son nom).
  # Elle dure le temps de rendre la main après mktemp ; on l'accepte plutôt que de créer le fichier à la main (nom non devinable, création exclusive).
  tmp="$(mktemp "${sortie}.XXXXXX")" || exit 1
  chmod "$droits_umask" "$tmp" && generer > "$tmp" || exit 1
  # Un lien symbolique à la place de la page est remplacé, jamais suivi : mv déplacerait la page dans le dossier qu'il désigne, hors du dossier de sortie.
  [ ! -L "$sortie" ] || rm -f "$sortie" || exit 1
  mv "$tmp" "$sortie" || exit 1
  tmp=""
}

if [ -n "$boucle" ]; then
  echo "Régénération de $sortie toutes les ${boucle} s (Ctrl-C pour arrêter)."
  # Une génération par tour : ce même fichier (chemin fixé au démarrage, jamais cherché dans le PATH ni le répertoire courant) est relancé depuis le disque
  # dans un processus séparé, avec les options résolues au démarrage (thème compris), passées comme arguments distincts : le code est relu à chaque tour.
  script_relance="$dossier_scripts/$(basename "$0")"
  # Chaque étape d'un tour (génération, puis attente) tourne en arrière-plan dans son propre groupe de processus (set -m) et la boucle l'attend (wait) :
  # INT, TERM ou HUP interrompt aussitôt cette attente, termine tout le groupe (la génération supprime alors son temporaire), puis la boucle (130, 143, 129).
  etape=""
  arreter() { # arreter <code> : termine l'étape en cours et tous ses processus, puis la boucle
    [ -z "$etape" ] || { kill -TERM -- "-$etape" 2>/dev/null; wait "$etape" 2>/dev/null; }
    exit "$1"
  }
  trap 'arreter 130' INT; trap 'arreter 143' TERM; trap 'arreter 129' HUP
  # Fenêtre connue : bash n'exécute un trap qu'entre deux commandes ; un signal reçu après le lancement de l'étape (« & ») et avant « etape=$! » trouve
  # etape vide, et la boucle sort sans terminer ce groupe : la génération (ou l'attente) qui vient de partir va alors seule à son terme, sans boucle,
  # page écrite de façon atomique et temporaire supprimé par sa propre sortie. Cette fenêtre de quelques instructions n'est pas fermée.
  executer_etape() { # executer_etape <commande...> : lance l'étape dans son groupe et l'attend ; son code de sortie dans code_etape
    set -m; "$@" & etape=$!; set +m
    wait "$etape"; code_etape=$?; etape=""
  }
  # Une génération en erreur n'arrête pas la boucle : la page précédente reste (écriture atomique de la génération), le message de la génération
  # passe tel quel sur la sortie d'erreur, suivi d'une ligne au texte fixe, et le tour suivant réessaie après l'attente (jamais de boucle serrée).
  while true; do
    executer_etape "$script_relance" --sortie "$sortie" --attente "$attente" --theme "$theme" > /dev/null
    [ "$code_etape" -eq 0 ] || echo "Génération en erreur (code $code_etape) : nouvel essai dans $boucle s." >&2
    executer_etape sleep "$boucle"
  done
fi
ecrire
echo "$sortie"
