#!/usr/bin/env bash
# Tests de factory/init-projet.sh (un fichier de tests par script testé, PRD 022).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

if section "init-projet.sh --sans-claude" \
  AGENTS.md CLAUDE.md factory/init-projet.sh; then
p="$(mktemp -d "$racine_tmp/s.XXXXXX")" # dossier des copies de depot_sync (RG-02 du PRD 013 : la section ne reprend plus celui d'une autre)
d="$(depot_sync i-sans)"; cd "$d" || exit 1
verifier "init --sans-claude : réussit" 0 "créé +AGENTS.md" ./factory/init-projet.sh --sans-claude
[ ! -e CLAUDE.md ] && [ ! -e .claude ] && ok "init --sans-claude : ni CLAUDE.md ni dossier .claude/" || ko "init --sans-claude : rien de Claude" "$(ls -A 2>&1 | tr '\n' ' ')"
[ -L .agents/skills ] && [ -f AGENTS.md ] && [ -f .github/workflows/ci.yml ] && ok "init --sans-claude : .agents/skills, AGENTS.md et CI créés" || ko "init --sans-claude : fichiers neutres"
verifier "init --sans-claude relancé : toujours rien de Claude" 0 "" ./factory/init-projet.sh --sans-claude
[ ! -e CLAUDE.md ] && [ ! -e .claude ] && ok "init --sans-claude relancé : ni CLAUDE.md ni .claude/" || ko "init --sans-claude relancé" "$(ls -A 2>&1 | tr '\n' ' ')"
verifier "init : option inconnue = 64 et usage citant --sans-claude" 64 "Usage.*--sans-claude" ./factory/init-projet.sh --bidon
fi

if section "init-projet.sh --stack" \
  'factory/*' scripts/verify-clean.sh; then
p="$(mktemp -d "$racine_tmp/stack.XXXXXX")"; mkdir "$p/stackpy"; cp -R "$factory" "$p/stackpy/factory"; rm -rf "$p/stackpy/factory/scripts/tests"; cd "$p/stackpy" || exit 1
git init -q .
verifier "stack inconnue = 64" 64 "Stack inconnue" ./factory/init-projet.sh --stack cobol
verifier "stack python : CI Python créée" 0 "créé +\.github/workflows/ci.yml" ./factory/init-projet.sh --stack python
grep -q 'setup-python' .github/workflows/ci.yml && ! grep -q 'mvnw' .github/workflows/ci.yml && ok "ci.yml de la stack python (sans Maven)" || ko "ci.yml de la stack python"
grep -q 'package-ecosystem: pip' .github/dependabot.yml && ok "dependabot pip" || ko "dependabot pip"
[ "$(cat .factory-verify)" = "python3 -m unittest discover -s tests -t ." ] && ok ".factory-verify de la stack python" || ko ".factory-verify de la stack python" "$(cat .factory-verify 2>&1)"
grep -q '__pycache__' .gitignore && ! grep -q 'maven' .gitignore && ok ".gitignore complété pour python (sans Maven)" || ko ".gitignore complété pour python"
mkdir "$p/stackj"; cp -R "$factory" "$p/stackj/factory"; rm -rf "$p/stackj/factory/scripts/tests"; cd "$p/stackj" || exit 1
git init -q .; printf 'mon-gitignore\n' > .gitignore
verifier "stack java-maven avec .gitignore existant : lignes à ajouter signalées" 0 "à faire +\.gitignore existait déjà" ./factory/init-projet.sh --stack java-maven
out="$(cat .gitignore)"; [ "$out" = "mon-gitignore" ] && ok ".gitignore existant intact" || ko ".gitignore existant intact"
printf '%s\n' "$(./factory/init-projet.sh --stack java-maven 2>&1)" | grep_entier -xF "à faire    .gitignore : ajoutez la ligne .factory.local.conf (configuration personnelle, à ne pas versionner)" && ok ".gitignore existant sans .factory.local.conf : ligne à ajouter signalée" || ko ".gitignore existant : .factory.local.conf signalé"
grep -q 'mvnw' .github/workflows/ci.yml && ok "ci.yml de la stack java-maven" || ko "ci.yml de la stack java-maven"
mkdir "$p/stackn"; cp -R "$factory" "$p/stackn/factory"; rm -rf "$p/stackn/factory/scripts/tests"; cd "$p/stackn" || exit 1
git init -q .
verifier "sans --stack : squelette et rappel de créer .factory-verify" 0 "créer .factory-verify" ./factory/init-projet.sh
grep -q 'scripts/verify-clean.sh' .github/workflows/ci.yml && ! grep -q 'uses: actions/setup-' .github/workflows/ci.yml && [ ! -e .factory-verify ] && ok "stack aucune : CI neutre, pas de .factory-verify imposé" || ko "stack aucune"
fi
if section "init-projet.sh liens symboliques" \
  factory/init-projet.sh factory/scripts/tests/ref/init-projet-avant.sh 'factory/*' AGENTS.md backlog.md docs/issues docs/issues/README.md docs/lessons.md 'scripts/*'; then
p="$(mktemp -d "$racine_tmp/ls.XXXXXX")"; p="$(cd -P "$p" && pwd)" || exit 1 # chemin physique : sinon le « // » du TMPDIR de macOS et /var -> /private/var cachent une cible citée
lien_nb=0
nouveau_lien() { # nouveau_lien : projet jetable dans un conteneur (hors = dossier hors du projet), on s'y place ; range dans proj, cont, hors
  garde_ecriture nouveau_lien "${p:-}" || return $?
  lien_nb=$((${lien_nb:-0} + 1)); cont="$p/c$lien_nb"; mkdir "$cont" "$cont/hors"; hors="$cont/hors"
  proj="$cont/proj"; mkdir "$proj"; cp -R "$factory" "$proj/factory"; rm -rf "$proj/factory/scripts/tests"; git -C "$proj" init -q .; cd "$proj" || exit 1
}
lancer_init() { sortie="$(./factory/init-projet.sh "$@" 2>&1)" && code=0 || code=$?; }
snap() { # snap <dossier> [<exclu>] : liste et sommes de contrôle de l'arborescence
  local dir="$1" ex="${2:-$1/__aucun__}"
  { find "$dir" -path "$ex" -prune -o -print | LC_ALL=C sort; find "$dir" -path "$ex" -prune -o -type f -exec cksum {} + | LC_ALL=C sort; }
}
hors_hooks() { # hors_hooks : la sortie sans les deux seules lignes qui nomment le projet lui-même (hooks posés par factory/sync.sh), écartées à l'identique
  printf '%s\n' "$sortie" | grep -vxF -e "Hook installé : pre-merge-commit ($proj/.git/hooks/pre-merge-commit)" -e "Hook installé : pre-commit ($proj/.git/hooks/pre-commit)"
}
refus() { printf 'refusé     %s : lien symbolique, rien n'"'"'est écrit' "$1"; }

# CA-06 : destination de modèle en lien symbolique
for cas in pendant-fichier-hors pendant-dossier-hors circulaire; do
  nouveau_lien; mkdir "$hors/dossier"
  case "$cas" in
    pendant-fichier-hors) ln -s "$hors/absent" AGENTS.md ;;
    pendant-dossier-hors) ln -s "$hors/dossier/absent" AGENTS.md ;;
    circulaire) ln -s AGENTS.md AGENTS.md ;;
  esac
  avant="$(snap "$hors")"; lancer_init
  [ "$(snap "$hors")" = "$avant" ] && [ ! -e "$hors/absent" ] && [ ! -e "$hors/dossier/absent" ] && ok "ca06_destination_lien_$cas : rien n'est écrit hors du projet" || ko "ca06_destination_lien_$cas : écriture hors du projet" "$(snap "$hors" | tr '\n' ' ')"
  printf '%s\n' "$sortie" | grep_entier -xF "$(refus AGENTS.md)" && ok "ca06_destination_lien_$cas : ligne refusé" || ko "ca06_destination_lien_$cas : ligne refusé" "$(printf '%s' "$sortie" | grep AGENTS.md)"
  ! printf '%s' "$sortie" | grep_entier -F "créé       AGENTS.md" && [ -L AGENTS.md ] && ok "ca06_destination_lien_$cas : le lien reste, pas de ligne créé" || ko "ca06_destination_lien_$cas : lien remplacé ou ligne créé"
done
nouveau_lien; printf 'contenu hors\n' > "$hors/existant"; touch -t 202001010000 "$hors/existant"; ln -s "$hors/existant" AGENTS.md
avant="$(ls -l "$hors/existant")"; lancer_init
printf '%s\n' "$sortie" | grep_entier -xF "conservé   AGENTS.md" && [ "$(cat "$hors/existant")" = "contenu hors" ] && [ "$(ls -l "$hors/existant")" = "$avant" ] && ok "ca06_lien_vers_fichier_existant : conservé, contenu et date intacts" || ko "ca06_lien_vers_fichier_existant" "$(printf '%s' "$sortie" | grep AGENTS.md)"
! printf '%s' "$sortie" | grep_entier -F "refusé" && [ "$code" -eq 0 ] && ok "ca06_lien_vers_fichier_existant : ni refusé ni code 1" || ko "ca06_lien_vers_fichier_existant : code $code"

# CA-07 : composant de chemin en lien symbolique vers un dossier hors du projet
for comp in docs .claude scripts docs/issues; do
  nouveau_lien; mkdir "$hors/d"; mkdir -p "$(dirname "$comp")"; ln -s "$hors/d" "$comp"
  avant="$(snap "$hors")"; lancer_init; nom="ca07_composant_$(printf '%s' "$comp" | tr '/.' '__')"
  [ "$(snap "$hors")" = "$avant" ] && ok "$nom : rien n'est créé hors du projet" || ko "$nom : écriture hors du projet" "$(snap "$hors" | tr '\n' ' ')"
  case "$comp" in scripts) dest=scripts ;; docs) dest=docs/lessons.md ;; docs/issues) dest=docs/issues/README.md ;; *) dest=.claude/settings.json ;; esac
  printf '%s\n' "$sortie" | grep_entier -xF "$(refus "$dest")" && ok "$nom : destination refusée" || ko "$nom : ligne refusé pour $dest" "$(printf '%s' "$sortie" | grep refus | head -3)"
  printf '%s\n' "$sortie" | grep_entier -E '^créé +AGENTS.md$' && [ -f AGENTS.md ] && ok "$nom : les autres fichiers sont créés" || ko "$nom : autres fichiers"
  [ "$code" -eq 1 ] && ok "$nom : code 1" || ko "$nom : code $code au lieu de 1"
  [ "$comp" != .claude ] || { printf '%s\n' "$sortie" | grep_entier -xF "à faire    configuration Claude non installée (liens, enveloppes d'agents, réglages locaux) : remplacez les liens symboliques refusés sous .claude puis relancez ce script" && ok "$nom : configuration Claude non installée, dit" || ko "$nom : ligne configuration Claude"; }
done
nouveau_lien; ln -s "$hors/gi" .gitignore; ln -s "$hors/fv" .factory-version
avant="$(snap "$hors")"; lancer_init --stack java-maven
[ "$(snap "$hors")" = "$avant" ] && [ ! -e "$hors/gi" ] && [ ! -e "$hors/fv" ] && ok "ca07_gitignore_factory_version_pendants : rien n'est écrit hors du projet" || ko "ca07_gitignore_factory_version_pendants : écriture hors du projet" "$(snap "$hors" | tr '\n' ' ')"
printf '%s\n' "$sortie" | grep_entier -xF "$(refus .gitignore)" && printf '%s\n' "$sortie" | grep_entier -xF "$(refus .factory-version)" && ok "ca07_gitignore_factory_version_pendants : les deux refusés" || ko "ca07_gitignore_factory_version_pendants : lignes refusé" "$(printf '%s' "$sortie" | grep -i 'gitignore\|version' | head -4)"
[ -d scripts ] && [ ! -L scripts ] && [ -L scripts/statuts.sh ] && [ -L scripts/verify-clean.sh ] && ok "ca07_liens_scripts : les liens scripts/*.sh sont créés dans le vrai dossier" || ko "ca07_liens_scripts"
nouveau_lien; printf 'x\n' > "$hors/gi"; printf '0.0.1\n' > "$hors/fv"; ln -s "$hors/gi" .gitignore; ln -s "$hors/fv" .factory-version
avant="$(snap "$hors")"; lancer_init --stack java-maven
[ "$(snap "$hors")" = "$avant" ] && ok "ca07_liens_resolus_gitignore_factory_version : fichiers cibles intacts (pas d'ajout ni de redirection)" || ko "ca07_liens_resolus_gitignore_factory_version : cibles modifiées" "$(cat "$hors/gi" "$hors/fv" | tr '\n' ' ')"
nouveau_lien; ln -s "$hors" .agents; avant="$(snap "$hors")"; lancer_init
[ "$(snap "$hors")" = "$avant" ] && ok "ca07_agents_lien : rien n'est écrit hors du projet (sync.sh non lancé à travers le lien)" || ko "ca07_agents_lien" "$(snap "$hors" | tr '\n' ' ')"
agents_absent="à faire    .agents est un lien symbolique : factory/sync.sh n'est pas lancé, les hooks Git de contrôle de fusion et la configuration Claude ne sont pas installés ; remplacez le lien par un dossier puis relancez ce script"
printf '%s\n' "$sortie" | grep_entier -xF "$(refus .agents)" && printf '%s\n' "$sortie" | grep_entier -xF "$agents_absent" && ok "ca07_agents_lien : lignes refusé et hooks et configuration Claude non installés" || ko "ca07_agents_lien : lignes" "$(printf '%s' "$sortie" | grep -i 'agents\|hook')"
[ "$code" -eq 1 ] && printf '%s\n' "$sortie" | grep_entier -E 'factory/START-A-PROJECT\.md, 1 refusé\(s\)$' && [ ! -e .git/hooks/pre-commit ] && [ ! -e .claude/skills ] && ok "ca07_agents_lien : code 1, 1 refusé, ni hook ni lien .claude/skills" || ko "ca07_agents_lien : code $code" "$(printf '%s' "$sortie" | grep 'fichier(s)')"
nouveau_lien; ln -s "$hors" .agents; lancer_init --sans-claude
printf '%s\n' "$sortie" | grep_entier -xF "à faire    .agents est un lien symbolique : factory/sync.sh n'est pas lancé, les hooks Git de contrôle de fusion ne sont pas installés ; remplacez le lien par un dossier puis relancez ce script" && [ "$code" -eq 1 ] && ok "ca07_agents_lien_sans_claude : ligne sans la configuration Claude, code 1" || ko "ca07_agents_lien_sans_claude : code $code" "$(printf '%s' "$sortie" | grep -i 'agents\|hook')"

# CA-07 / CS-03 : une enveloppe d'agent en lien symbolique est refusée AVANT la synchronisation Claude (qui écrirait à travers elle)
claude_absent="à faire    configuration Claude non installée (liens, enveloppes d'agents, réglages locaux) : remplacez les liens symboliques refusés sous .claude puis relancez ce script"
resume_de() { printf '%s\n' "$sortie" | grep_entier -E "factory/START-A-PROJECT\.md, $1 refusé\(s\)\$"; }
for cas in pendant existant extension_majuscule; do
  nouveau_lien; mkdir -p .claude/agents; agent=.claude/agents/developer.md
  [ "$cas" != extension_majuscule ] || agent=.claude/agents/Developer.MD
  [ "$cas" = pendant ] || { printf 'contenu hors\n' > "$hors/agent"; touch -t 202001010000 "$hors/agent"; }
  ln -s "$hors/agent" "$agent"
  avant="$(snap "$hors"; ls -l "$hors")"; lancer_init; nom="cs03_agent_lien_$cas"
  [ "$(snap "$hors"; ls -l "$hors")" = "$avant" ] && [ -L "$agent" ] && ok "$nom : rien n'est écrit hors du projet" || ko "$nom : écriture hors du projet" "$(snap "$hors" | tr '\n' ' ')"
  printf '%s\n' "$sortie" | grep_entier -xF "$(refus "$agent")" && printf '%s\n' "$sortie" | grep_entier -xF "$claude_absent" && ok "$nom : lignes refusé et configuration Claude non installée" || ko "$nom : lignes" "$(printf '%s' "$sortie" | grep -i 'refus\|claude')"
  [ "$code" -eq 1 ] && resume_de 1 && [ ! -e .claude/skills ] && ! printf '%s' "$sortie" | grep_entier -F -- "$hors" && ok "$nom : code 1, 1 refusé au résumé, synchronisation Claude non lancée, cible non citée" || ko "$nom : code $code" "$(printf '%s' "$sortie" | grep 'fichier(s)')"
done
nouveau_lien; mkdir -p .claude/agents; ln -s "$hors/a" .claude/agents/developer.md; ln -s "$hors/b" .claude/agents/$'x\nfaux\033.md'; lancer_init
printf '%s\n' "$sortie" | grep_entier -xF "$(refus '.claude/agents/x?faux?.md')" && [ "$code" -eq 1 ] && resume_de 2 && [ ! -e "$hors/b" ] && ok "cs03_agent_lien_nom_hostile : caractères de contrôle neutralisés, 2 refusés" || ko "cs03_agent_lien_nom_hostile : code $code" "$(printf '%s' "$sortie" | grep -i 'refus\|faux')"
nouveau_lien; mkdir -p .claude/agents; ln -s "$hors/a" .claude/agents/developer.md; lancer_init --sans-claude
[ "$code" -eq 0 ] && [ ! -e "$hors/a" ] && ! printf '%s' "$sortie" | grep_entier -F "refusé" && ok "ca07_agent_lien_sans_claude : rien n'y est écrit, ni refus ni code 1" || ko "ca07_agent_lien_sans_claude : code $code"
for cas in dossier_hors pendant; do
  nouveau_lien; mkdir .claude; vise="$hors"; [ "$cas" = dossier_hors ] || vise="$hors/inexistant"; ln -s "$vise" .claude/agents
  avant="$(snap "$hors")"; lancer_init; nom="ca07_claude_agents_lien_$cas"
  [ "$(snap "$hors")" = "$avant" ] && ok "$nom : rien n'est créé hors du projet" || ko "$nom : écriture hors du projet" "$(snap "$hors" | tr '\n' ' ')"
  printf '%s\n' "$sortie" | grep_entier -xF "$(refus .claude/agents)" && printf '%s\n' "$sortie" | grep_entier -xF "$claude_absent" && ok "$nom : lignes refusé et configuration Claude non installée" || ko "$nom : lignes" "$(printf '%s' "$sortie" | grep -i 'refus\|claude')"
  [ "$code" -eq 1 ] && resume_de 1 && ok "$nom : code 1 et 1 refusé au résumé" || ko "$nom : code $code" "$(printf '%s' "$sortie" | grep 'fichier(s)')"
done

# CA-08 : sortie identique à la référence sans lien, résumé et code avec refus
normaliser() { sed -e "s|$proj|<P>|g" -e "s|$(cd "$proj" && pwd)|<P>|g" -e "s|$(cd "$proj" && pwd -P)|<P>|g"; } # le chemin du projet (aussi résolu : /private/var sous macOS) devient <P>
for pile in aucune java-maven; do
  nouveau_lien; cp "$ici/ref/init-projet-avant.sh" factory/init-projet-avant.sh; chmod +x factory/init-projet-avant.sh
  cont2="$cont"
  mkdir "$cont2/ref"; cp -R "$proj/factory" "$cont2/ref/factory"; git -C "$cont2/ref" init -q .
  lancer_init --nom Demo --stack "$pile"; sortie1="$sortie"; code1="$code"
  ./factory/init-projet.sh --nom Demo --stack "$pile" > "$cont2/nv2.txt" 2>&1; sortie2="$(cat "$cont2/nv2.txt")"
  sums_nv="$(snap "$proj" "$proj/factory"; )"
  ( cd "$cont2/ref" && ./factory/init-projet-avant.sh --nom Demo --stack "$pile" > "$cont2/r1.txt" 2>&1; echo "code $?" >> "$cont2/r1.txt"; ./factory/init-projet-avant.sh --nom Demo --stack "$pile" > "$cont2/r2.txt" 2>&1 )
  refn() { sed -e "s|$cont2/ref|<P>|g" -e "s|$(cd "$cont2/ref" && pwd)|<P>|g" -e "s|$(cd "$cont2/ref" && pwd -P)|<P>|g"; }
  ref1="$(cat "$cont2/r1.txt")"; ref1="${ref1%code *}"; ref1="${ref1%$'\n'}"
  [ "$(printf '%s' "$sortie1" | normaliser)" = "$(printf '%s' "$ref1" | refn)" ] && ok "ca08_sortie_identique_$pile : première sortie identique à la référence" || ko "ca08_sortie_identique_$pile : première sortie" "$(diff <(printf '%s' "$sortie1" | normaliser) <(printf '%s' "$ref1" | refn) | head -4 | tr '\n' '|')"
  [ "$(printf '%s' "$sortie2" | normaliser)" = "$(refn < "$cont2/r2.txt")" ] && ok "ca08_sortie_identique_$pile : seconde sortie identique à la référence" || ko "ca08_sortie_identique_$pile : seconde sortie"
  [ "$(snap "$proj" "$proj/factory" | sed -e "s|$proj|<P>|g")" = "$(snap "$cont2/ref" "$cont2/ref/factory" | sed -e "s|$cont2/ref|<P>|g")" ] && ok "ca08_sortie_identique_$pile : fichiers créés identiques" || ko "ca08_sortie_identique_$pile : fichiers créés"
  [ "$code1" -eq 0 ] && ! printf '%s' "$sortie1$sortie2" | grep_entier -F "refusé" && ok "ca08_sortie_identique_$pile : code 0, ni refusé ni suffixe" || ko "ca08_sortie_identique_$pile : code $code1 ou refusé"
done
nouveau_lien; ln -s "$hors/a" AGENTS.md; ln -s "$hors/b" backlog.md; lancer_init
printf '%s\n' "$sortie" | grep_entier -E ' fichier\(s\) créé\(s\), [0-9]+ conservé\(s\) \(stack : aucune\)\. Étapes suivantes : voir factory/START-A-PROJECT\.md, 2 refusé\(s\)$' && [ "$code" -eq 1 ] && ok "ca08_resume_refus : résumé terminé par « , 2 refusé(s) » et code 1" || ko "ca08_resume_refus : code $code" "$(printf '%s' "$sortie" | grep 'fichier(s)')"

# CS-03 : le dossier visé n'est jamais touché, aucun message ne cite la cible
for cible in hors parent racine circulaire pendant; do
  for dest in docs AGENTS.md .claude scripts .gitignore .factory-version; do
    nouveau_lien; mkdir "$hors/sous"; printf 'v\n' > "$hors/sous/f"; fausse="$cont/racine"; mkdir -p "$fausse/etc" "$fausse/usr/bin"; printf 'k\n' > "$fausse/etc/passwd"
    case "$cible" in
      hors) vise="$hors"; surveille="$hors"; ex="" ;;
      parent) vise=".."; surveille="$cont"; ex="$proj" ;;
      racine) vise="$fausse"; surveille="$fausse"; ex="" ;;
      circulaire) vise="$dest"; surveille="$hors"; ex="" ;;
      pendant) vise="$hors/inexistant"; surveille="$hors"; ex="" ;;
    esac
    ln -s "$vise" "$dest"
    avant="$(snap "$surveille" "${ex:-$surveille/__aucun__}")"; lancer_init --stack java-maven
    [ "$(snap "$surveille" "${ex:-$surveille/__aucun__}")" = "$avant" ] && ok "cs03_lien_${cible}_${dest} : arborescence et sommes inchangées" || ko "cs03_lien_${cible}_${dest} : dossier visé modifié"
    if [ "$cible" = parent ]; then cite="$cont"; else cite="$vise"; fi
    [ "$cible" = circulaire ] && cite="$cont" # la cible d'un lien circulaire est le chemin lui-même : on vérifie seulement le dossier du conteneur
    ecrit=("$cite"); [ "$cible" != parent ] || ecrit+=("..") # parent : ni le dossier visé, ni le texte du lien
    citees="$(for c in "${ecrit[@]}"; do hors_hooks | grep -F -- "$c"; done)"
    [ -z "$citees" ] && ok "cs03_lien_${cible}_${dest} : aucun message ne cite la cible" || ko "cs03_lien_${cible}_${dest} : cible citée" "$(printf '%s' "$citees" | head -2)"
  done
done
fi

# PRD 027, issue 027-03 : l'en-tête d'init-projet.sh décrit les refus (CA-10, RG-09 à RG-11, D-167).
if section "init-projet.sh : en-tête des refus de liens symboliques (PRD 027, issue 027-03)" \
  factory/init-projet.sh factory/sync.sh scripts/; then
d27i_entete="$(lire_depot "$depot" factory/init-projet.sh | awk '/^set -/ { exit } NR > 1 { sub(/^# ? ? ?/, ""); print }')"
d27i_dit() { grep -qF -e "$1" <<<"$d27i_entete" || { echo "absent : $1"; return 1; }; }
verifier "ca10_en_tete_init_jamais_d_ecriture_a_travers_un_lien" 0 "" d27i_dit "N'écrit JAMAIS à travers un lien symbolique, même pendant : une destination, ou un dossier de son chemin sous la racine du projet, en lien = ligne « refusé », rien n'est écrit."
verifier "ca10_en_tete_init_lien_resolu_conserve" 0 "" d27i_dit "Une destination en lien qui résout vers un fichier existant reste « conservé »."
verifier "ca10_en_tete_init_gitignore_version_et_scripts" 0 "" d27i_dit "Vaut aussi pour .gitignore, .factory-version et scripts/."
verifier "ca10_en_tete_init_resume_et_code_1" 0 "" d27i_dit "Les autres fichiers sont traités ; le résumé finit par « , <n> refusé(s) » et le code de sortie est 1."
verifier "ca10_en_tete_init_agents_en_lien" 0 "" d27i_dit ".agents en lien : factory/sync.sh n'est pas lancé."
verifier "ca10_en_tete_init_tout_md_en_lien_sous_claude_agents_est_refuse" 0 "" d27i_dit "Tout fichier .md en lien symbolique sous .claude/agents est refusé, même un agent que la factory n'écrit pas (D-167) ; comme .claude ou .claude/agents en lien, il empêche l'installation de la configuration Claude."
verifier "ca10_en_tete_init_sans_claude" 0 "" d27i_dit "Avec --sans-claude, ces liens sous .claude/agents ne sont ni refusés ni comptés."
fi

suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
