#!/usr/bin/env bash
# Tests des scripts de la factory (sans dépendance : bash, git, rsync). À lancer depuis n'importe où :
#     factory/scripts/tests/run.sh [--section <texte>]... | --touchees <base> | --lister-sections   (même forme que le message d'usage, code 64)
# Sans option, la suite complète (sortie et code inchangés) ; avec une option, les seules sections choisies et un résumé « TESTS PARTIELS … » qui ne passe
# jamais pour la suite complète (PRD 013, voir « Sections » dans lib/entete.sh). Pendant le développement : --touchees <base> ; la suite complète en fin d'issue.
# Chaque cas travaille dans un dépôt jetable ; rien n'est écrit dans le dépôt courant. Compatible bash 3.2 (macOS).
# Avec au moins un échec, la suite écrit juste avant sa ligne de résumé un récapitulatif : une ligne « - <nom> : <raison> » par échec, neutralisée, sans borne (PRD 012).
# Garde-fou (PRD 014) : une fonction d'aide qui écrirait ou commiterait hors du dossier temporaire de la suite refuse, et une commande introuvable (code 127) hors condition arrête la suite ; dans les deux cas, une ligne « GARDE-FOU : … » et le code 2, sans ligne de résumé.
# Un fichier de tests par script testé (PRD 022) : les cas de factory/scripts/<script>.sh sont dans factory/scripts/tests/<script>.sh (doc-<artefact>.sh pour
# une documentation, suite.sh pour la suite elle-même, reprise-branches-cas.sh pour l'outil reprise-branches.sh), chargés dans l'ordre de la liste de chargement.
# Ajouter un cas : dans le fichier de tests de son script ; un nouveau fichier de tests s'ajoute à la liste de chargement (suite_fichiers, plus bas).
# Lancement seul : bash factory/scripts/tests/<fichier>.sh, sans argument ; il finit par le résumé partiel « TESTS PARTIELS … », jamais pris pour la suite complète.
# Bibliothèque (lib/), jamais recopiée : entete.sh (en-tête commun), communs.sh (fonctions communes), fin.sh (récapitulatif et résumé).
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh

# Vérifications de documentation sur ce dépôt (racine de la factory) : elles lisent le dépôt par lire_depot / chercher_depot.
# (Le début de la ligne ci-dessus est un repère lu par r12_suite, PRD 012 : fin de l'en-tête recopié dans la suite factice ; unique, ne pas le changer.)
. "$ici/lib/communs.sh" # chargement : lib/communs.sh

# Liste de chargement (PRD 022, RG-07) : les fichiers de tests, un nom par ligne entre « suite_fichiers=( » et « ) », chargés en entier dans cet ordre, celui
# de la première section de chacun dans la version précédente. Tout autre *.sh de ce dossier est un outil déclaré par suite_outils, sinon la suite s'arrête (RG-08).
suite_fichiers=(
suite.sh
criteres-sans-test.sh
etat-issues.sh
dashboard.sh
hook-agents-claude.sh
fin-issue.sh
worktree-issue.sh
couverture-prd.sh
verify-clean.sh
sync.sh
sync-claude.sh
init-projet.sh
doc-upgrade.sh
doc-ci.sh
doc-noms.sh
config-factory.sh
notifier.sh
doc-agents.sh
verdict-revue.sh
doc-prompts.sh
doc-deliver.sh
doc-factory.sh
statuts.sh
doc-issues.sh
doc-code-review.sh
reprise-branches-cas.sh
doc-constats.sh
doc-roles.sh
controle-fusion.sh
release-en-attente.sh
consigner.sh
maj-skills.sh
taille-revue.sh
demarrer-issue.sh
doc-revue-parallele.sh
lancer-suite.sh
doc-controle-fusion.sh
fusionner-issue.sh
relancer-revue.sh
doc-gitattributes.sh
doc-conteneur.sh
suite-conteneur.sh
valider-rapport.sh
)
suite_outils=(reprise-branches.sh) # outils du dossier des tests : ni fichiers de tests, ni chargés (RG-08)
for suite_f in ${suite_fichiers[@]+"${suite_fichiers[@]}"}; do suite_fichier_fini=""; . "$ici/$suite_f"; [ "$suite_fichier_fini" = "$suite_f" ] || suite_arret "chargement interrompu" "$suite_f"; done # chargement : liste

# Fin de la suite : récapitulatif des échecs (s'il y en a) juste avant la ligne de résumé, que lisent verify-clean.sh et fin-issue.sh (PRD 012).
# (Le début de la ligne ci-dessus est un repère lu par r12_suite : d'ici à la fin, recopié dans la suite factice ; unique, ne pas le changer.)
. "$ici/lib/fin.sh" # chargement : lib/fin.sh
