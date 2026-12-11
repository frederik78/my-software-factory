#!/usr/bin/env bash
# Prépare un nouveau projet autour de la factory : fichiers de départ (AGENTS.md, backlog, docs/...), fichiers propres à la stack (CI, Dependabot,
# .gitignore, commande de vérification), scripts, alias de skills et d'agents.
# À lancer depuis la racine d'un dépôt qui contient le dossier factory/ (copié ou cloné) :
#     ./factory/init-projet.sh [--nom "Nom du projet"] [--stack java-maven|python|node|aucune] [--sans-claude]
# --stack choisit le dossier factory/stacks/<stack>/ (défaut : aucune = squelette indépendant de la stack ; voir factory/stacks/*/README.md).
# --sans-claude : projet sans Claude Code ; ni CLAUDE.md ni rien sous .claude/ n'est créé, et sync.sh est lancé avec --sans-claude.
# Crée aussi .factory.conf (configuration de la factory : limite des revues, notification) depuis factory/templates/.
# N'écrase JAMAIS un fichier existant : chaque fichier déjà présent est conservé et signalé. Relançable sans risque.
# N'écrit JAMAIS à travers un lien symbolique, même pendant : une destination, ou un dossier de son chemin sous la racine du projet, en lien = ligne « refusé », rien n'est écrit.
#   Une destination en lien qui résout vers un fichier existant reste « conservé ». Vaut aussi pour .gitignore, .factory-version et scripts/.
#   Les autres fichiers sont traités ; le résumé finit par « , <n> refusé(s) » et le code de sortie est 1.
#   .agents en lien : factory/sync.sh n'est pas lancé.
#   Tout fichier .md en lien symbolique sous .claude/agents est refusé, même un agent que la factory n'écrit pas (D-167) ; comme .claude ou .claude/agents en lien, il empêche l'installation de la configuration Claude.
#   Avec --sans-claude, ces liens sous .claude/agents ne sont ni refusés ni comptés.
set -euo pipefail

racine="$(cd "$(dirname "$0")/.." && pwd)"
cd "$racine"
nom="$(basename "$racine")"
stack="aucune"
sans_claude=0
usage() { echo "Usage : $0 [--nom \"Nom du projet\"] [--stack $(ls factory/stacks 2>/dev/null | paste -sd'|' -)] [--sans-claude]" >&2; exit 64; }
while [ $# -gt 0 ]; do
  case "$1" in
    --nom) nom="${2:?--nom attend une valeur}"; shift ;;
    --stack) stack="${2:?--stack attend une valeur}"; shift ;;
    --sans-claude) sans_claude=1 ;;
    *) usage ;;
  esac
  shift
done

modeles="factory/templates"
[ -d "$modeles" ] || { echo "Modèles introuvables : $modeles" >&2; exit 1; }
[ -d "factory/stacks/$stack" ] || { echo "Stack inconnue : $stack" >&2; usage; }

nom_sed="$(printf '%s' "$nom" | sed -e 's/[\/&|]/\\&/g')"
crees=0; gardes=0; refus=0

# Jamais d'écriture à travers un lien symbolique (PRD 027, RG-09 à RG-11) : une destination ou un composant de son chemin (au-dessous de la racine du projet)
# qui est un lien symbolique n'est jamais suivi, qu'il résolve ou non ; la ligne « refusé » ne cite jamais la cible du lien ; le script continue, puis sort en code 1.
lien_dans_parents() { # lien_dans_parents <chemin relatif> : succès si un dossier parent du chemin (le dernier composant exclu) est un lien symbolique
  local reste="$1" cumul=""
  while [ "${reste#*/}" != "$reste" ]; do
    cumul="${cumul}${reste%%/*}"; reste="${reste#*/}"
    if [ -L "$cumul" ]; then return 0; fi
    cumul="$cumul/"
  done
  return 1
}
refuser() { echo "refusé     $1 : lien symbolique, rien n'est écrit"; refus=$((refus + 1)); }

copier() { # copier <source> <destination relative> : sans jamais écraser ; le nom du projet remplace __NOM_PROJET__
  local src="$1" rel="$2"
  if lien_dans_parents "$rel"; then refuser "$rel"; return 0; fi
  if [ -e "$rel" ]; then
    echo "conservé   $rel"; gardes=$((gardes + 1)); return 0
  fi
  if [ -L "$rel" ]; then refuser "$rel"; return 0; fi # lien pendant ou circulaire
  mkdir -p "$(dirname "$rel")"
  sed "s|__NOM_PROJET__|${nom_sed}|g" "$src" > "$rel"
  echo "créé       $rel"; crees=$((crees + 1))
}

# Fichiers renommés (version 1.6.1) : un projet déjà initialisé garde l'ancien nom. On ne crée pas de doublon et on ne renomme
# jamais seul : on indique la commande à lancer. Format : "<nouveau nom>:<ancien nom>".
renommes="docs/lessons.md:docs/lecons.md docs/issues/_template.md:docs/issues/_modele.md"
ancien_nom() { # ancien_nom <nouveau nom> : affiche l'ancien nom s'il existe encore alors que le nouveau n'existe pas
  local paire
  for paire in $renommes; do
    if [ "${paire%%:*}" = "$1" ] && [ -e "${paire#*:}" ] && [ ! -e "$1" ]; then printf '%s' "${paire#*:}"; return 0; fi
  done
  return 1
}

# 1. Tronc commun
gitignore_cree=0; [ -e .gitignore ] || [ -L .gitignore ] || gitignore_cree=1
while IFS= read -r -d '' src; do
  rel="${src#"$modeles"/}"
  if [ "$sans_claude" -eq 1 ]; then
    case "$rel" in CLAUDE.md|.claude/*) continue ;; esac # propres à Claude Code
  fi
  if ancien="$(ancien_nom "$rel")"; then
    echo "à migrer   $ancien porte l'ancien nom : git mv $ancien $rel (puis relancez ce script)"; gardes=$((gardes + 1)); continue
  fi
  copier "$src" "$rel"
done < <(find "$modeles" -type f ! -name '.DS_Store' -print0 | sort -z)

# 2. Fichiers propres à la stack
pile="factory/stacks/$stack"
while IFS= read -r -d '' src; do
  rel="${src#"$pile"/}"
  case "$rel" in
    README.md|gitignore.append|factory-verify) continue ;;
  esac
  copier "$src" "$rel"
done < <(find "$pile" -type f ! -name '.DS_Store' -print0 | sort -z)
if [ -f "$pile/factory-verify" ]; then copier "$pile/factory-verify" .factory-verify; fi
# .factory.local.conf (configuration personnelle) ne doit jamais être versionné ; un .gitignore existant n'est pas modifié, la ligne est signalée.
if ! grep -qx '.factory.local.conf' .gitignore 2>/dev/null; then
  echo "à faire    .gitignore : ajoutez la ligne .factory.local.conf (configuration personnelle, à ne pas versionner)"
fi
if [ -f "$pile/gitignore.append" ]; then
  if [ "$gitignore_cree" -eq 1 ]; then
    cat "$pile/gitignore.append" >> .gitignore; echo "complété   .gitignore (lignes de la stack $stack)"
  else
    echo "à faire    .gitignore existait déjà : ajoutez-y les lignes de $pile/gitignore.append"
  fi
fi

# 3. Scripts de la factory, exposés par des liens symboliques (la source reste factory/scripts/).
if [ -L scripts ]; then
  refuser scripts # ni mkdir ni lien à travers un dossier scripts qui est un lien symbolique
else
  mkdir -p scripts
  for s in factory/scripts/*.sh; do
    cible="scripts/$(basename "$s")"
    if [ -e "$cible" ] || [ -L "$cible" ]; then
      echo "conservé   $cible"
    else
      ln -s "../$s" "$cible"
      echo "lié        $cible"
    fi
  done
  # Lien vers un script de la factory retiré ou renommé (ex. version 1.8.0) : signalé avec la commande, jamais supprimé seul.
  for cible in scripts/*.sh; do
    if [ -L "$cible" ] && [ ! -e "$cible" ]; then
      case "$(readlink "$cible")" in
        ../factory/scripts/*) echo "à supprimer $cible : lien mort (script retiré ou renommé), supprimez-le : rm $cible" ;;
      esac
    fi
  done
fi

# 4. Version de la factory utilisée par ce projet (marqueur, mis à jour à chaque exécution).
version=""; [ -f factory/VERSION ] && version="$(tr -d '[:space:]' < factory/VERSION)"
if [ -n "$version" ] && [ -L .factory-version ]; then
  # Lien symbolique : jamais d'écriture à travers lui ; pendant ou circulaire = refusé, résolu vers un fichier existant = conservé.
  if [ -e .factory-version ]; then echo "conservé   .factory-version"; gardes=$((gardes + 1)); else refuser .factory-version; fi
elif [ -n "$version" ]; then
  precedente=""; [ -f .factory-version ] && precedente="$(tr -d '[:space:]' < .factory-version)"
  if [ -z "$precedente" ]; then
    echo "$version" > .factory-version; echo "créé       .factory-version ($version)"
  elif [ "$precedente" != "$version" ]; then
    echo "$version" > .factory-version; echo "mis à jour .factory-version ($precedente -> $version) : lire factory/CHANGELOG.md et factory/UPGRADE.md"
  fi
fi

# sync.sh écrit .agents/ et, sans --sans-claude, .claude/ (liens, enveloppes d'agents, réglages). Il ne contrôle pas ces liens lui-même : ils sont refusés ici,
# avant de le lancer. sync-claude.sh réécrit .claude/agents/<rôle>.md à travers un lien : tout *.md en lien (extension en toute casse, pour les systèmes qui
# l'ignorent) suffit à ne pas lancer la configuration Claude. Le nom vient du projet : ses caractères de contrôle sont neutralisés avant affichage.
if [ -L .agents ]; then
  refuser .agents
  non_installes="les hooks Git de contrôle de fusion et la configuration Claude ne sont pas installés"
  [ "$sans_claude" -eq 0 ] || non_installes="les hooks Git de contrôle de fusion ne sont pas installés"
  echo "à faire    .agents est un lien symbolique : factory/sync.sh n'est pas lancé, $non_installes ; remplacez le lien par un dossier puis relancez ce script"
else
  sync_option=""
  if [ "$sans_claude" -eq 1 ]; then
    sync_option="--sans-claude"
  else
    refus_avant=$refus
    if [ -L .claude ]; then
      : # déjà refusé à la copie des réglages ; on ne regarde pas au travers
    elif [ -L .claude/agents ]; then
      refuser .claude/agents
    else
      for agent in .claude/agents/*.[mM][dD]; do
        if [ -L "$agent" ]; then refuser "${agent//[[:cntrl:]]/?}"; fi
      done
    fi
    if [ -L .claude ] || [ "$refus" -gt "$refus_avant" ]; then
      sync_option="--sans-claude"
      echo "à faire    configuration Claude non installée (liens, enveloppes d'agents, réglages locaux) : remplacez les liens symboliques refusés sous .claude puis relancez ce script"
    fi
  fi
  ./factory/sync.sh $sync_option
fi

echo
resume_refus=""; [ "$refus" -eq 0 ] || resume_refus=", $refus refusé(s)"
echo "$crees fichier(s) créé(s), $gardes conservé(s) (stack : $stack). Étapes suivantes : voir factory/START-A-PROJECT.md$resume_refus"
if [ ! -f .factory-verify ] && [ ! -x ./mvnw ] && [ ! -x ./gradlew ] && [ -z "${COMMANDE_VERIFY:-}" ]; then
  echo "À faire : créer .factory-verify (une ligne : la commande de vérification complète) ; scripts/verify-clean.sh et la CI en ont besoin."
fi
# shellcheck source=scripts/lib-config.sh
. factory/scripts/lib-config.sh
if [ -z "$(config_valeur NOTIFICATION_COMMAND "")" ] || [ -z "$(config_valeur NOTIFICATION_RECIPIENT "")" ]; then
  echo "Notifications : renseignez NOTIFICATION_COMMAND et NOTIFICATION_RECIPIENT dans .factory.local.conf (non versionné) pour être prévenu d'une issue bloquée en revue."
fi
echo "Modèle de branches : main = releases (tags vX.Y.Z), develop = intégration ; les branches de travail partent de develop et y reviennent par PR."
if ! git show-ref --verify --quiet refs/heads/develop; then
  echo "À faire : créer la branche develop (git branch develop), la définir comme branche par défaut sur GitHub ; les agents ne travaillent ni sur main ni sur develop."
fi
[ "$refus" -eq 0 ] || exit 1 # au moins un refus : code 1 (RG-11), après avoir traité les autres fichiers
