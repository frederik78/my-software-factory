#!/usr/bin/env bash
# Tests de documentation : suites en conteneur et compatibilité des systèmes (PRD 035, issue 035-08). Lecture seule, aucun moteur.
[ "${suite_initialisee:-}" = "$$" ] || { suite_entete="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entete.sh"; [ ! -L "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests lien symbolique (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; [ -f "$suite_entete" ] && [ -r "$suite_entete" ] || { echo "GARDE-FOU : fichier de tests absent ou illisible (lib/entete.sh) : arrêt de la suite" >&2; exit 2; }; . "$suite_entete"; } # chargement : lib/entete.sh
if section "documentation de la suite en conteneur et de la compatibilité des systèmes (PRD 035, issue 035-08)" \
  factory/README.md factory/CHANGELOG.md factory/UPGRADE.md factory/VERSION 'factory/*' scripts/lib-suite.sh scripts/config-factory.sh scripts/suite-conteneur.sh scripts/lancer-suite.sh scripts/fin-issue.sh scripts/verify-clean.sh; then
dc_readme="$(lire_depot "$depot" factory/README.md)"
dc_sec() { awk -v t="### $1" '$0 == t { p = 1; next } /^##/ && !/^####/ { p = 0 } p' <<<"$dc_readme"; } # dc_sec <titre> : le corps d'une section « ### », sous-titres « #### » compris
dc_suites="$(dc_sec 'Suites en conteneur')"; dc_compat="$(dc_sec 'Compatibilité des systèmes')"
dc_ligne() { grep -qxF -- "$2" <<<"$1"; } # dc_ligne <texte> <ligne entière attendue> : une consigne inversée, reformulée ou retirée ne passe pas
dc_suite() { verifier "$1" 0 "" dc_ligne "$dc_suites" "$2"; }
# CA-28 : clés, moteur, construire, créneaux, repli, sécurité, limites
dc_suite "ca28_cle_container_suite" '| `CONTAINER_SUITE` | `yes` ou `no` | `no` | `yes` : `fin-issue.sh` et les suites de `lancer-suite.sh` tournent dans un conteneur jetable ; `no` : sur la machine. Lecture : `scripts/config-factory.sh --suite-conteneur` |'
dc_suite "ca28_cle_cpus" '| `CONTAINER_SUITE_CPUS` | entier de 1 à 64 | `4` | Processeurs de chaque conteneur |'
dc_suite "ca28_cle_memoire" '| `CONTAINER_SUITE_MEMORY` | de `512m` à `256g` (suffixe `m` ou `g`) | `3g` | Mémoire de chaque conteneur |'
dc_suite "ca28_cle_duree" '| `CONTAINER_SUITE_TIMEOUT` | minutes, de 1 à 720 | `60` | Durée maximale d'"'"'une suite ; au-delà, le conteneur est supprimé et la suite échoue |'
dc_suite "ca28_cle_moteur" '| `CONTAINER_SUITE_ENGINE` | `auto`, `docker` ou `podman` | `auto` | Moteur ; `auto` : le premier de `docker` puis `podman` présent et dont `info` réussit. Lecture : `scripts/config-factory.sh --moteur-conteneur` |'
dc_suite "ca28_cle_max" '| `CONTAINER_SUITE_MAX` | entier de 1 à 3 | `2` | Au plus `CONTAINER_SUITE_MAX` (2 par défaut) suites en conteneur en même temps. Dans cette version, la clé est lue et validée, mais `lancer-suite.sh` tient encore deux créneaux fixes : une autre valeur ne change pas leur nombre |'
dc_suite "ca28_valeur_invalide" 'Une valeur invalide est refusée (code 64, valeur jamais recopiée) avant toute suite.'
dc_suite "ca28_podman_non_verifie" 'Podman : non vérifié sous un vrai moteur. Il reçoit les mêmes commandes que Docker et n'"'"'est testé qu'"'"'avec un faux exécutable ; sans privilèges, `--user` et les montages en lecture seule peuvent s'"'"'y comporter autrement.'
dc_suite "ca28_construire" '- `scripts/suite-conteneur.sh construire` fabrique l'"'"'image locale `factory-suite:local` à partir de `factory/docker/Dockerfile`, sans registre. Une fois, avec du réseau (base Debian et paquets) ; jamais de construction implicite.'
dc_suite "ca28_creneaux" '- Créneaux : une suite en conteneur lancée par `scripts/lancer-suite.sh` tient un créneau jusqu'"'"'à sa fin (et tant que son conteneur vit). Deux créneaux par dépôt ; la suite de trop est refusée : `SUITE REFUSÉE : 2 suites en conteneur déjà en cours`. Une même cible ne tient jamais deux créneaux.'
dc_suite "ca28_copie_isolee" '- `lancer` ne rend la main qu'"'"'une fois le commit copié : un commit de la session ensuite ne change pas la suite en cours. Le résultat ne vaut que pour le commit annoncé.'
dc_suite "ca28_repli" '- Repli : projet autre que la factory, moteur absent, démon arrêté, image absente ou démarrage du conteneur refusé : une ligne `AVIS CONTAINER_SUITE : <raison> ; la suite tourne sur la machine (une seule suite à la fois).`, puis la suite tourne sur la machine comme avec `no`.'
dc_suite "ca28_pas_de_repli_apres_demarrage" '- Conteneur démarré puis arrêté (mémoire, démon, suppression) ou durée dépassée : la suite est en échec, sans repli et sans succès.'
dc_suite "ca28_securite_copie" '- Copie : le seul dernier commit et son historique, montés en lecture seule, dossier propre exigé ; ni fichier ignoré ou non suivi, ni crochet Git, ni remote, ni configuration Git de la machine.'
dc_suite "ca28_securite_conteneur" '- Conteneur : utilisateur 1000 (non administrateur), capacités Linux retirées, `no-new-privileges`, processus, processeurs et mémoire bornés, nom aléatoire ; jamais `--privileged`, ni socket du moteur, ni dossier personnel monté, ni port publié ; aucune valeur de l'"'"'environnement de la machine n'"'"'est transmise.'
dc_suite "ca28_securite_nettoyage" '- Fin : conteneur et copie supprimés, que la suite réussisse, échoue ou soit interrompue (`HUP`, `INT`, `TERM`) ; les orphelins d'"'"'un lancement tué sont supprimés au lancement suivant.'
dc_suite "ca28_limite_outillage" '- Outillage de la seule factory : dans un autre projet, `CONTAINER_SUITE=yes` donne l'"'"'avis puis le repli.'
dc_suite "ca28_limite_ressources" '- Ressources : deux conteneurs aux réglages par défaut demandent 2 × 4 processeurs et 2 × 3 Go ; la factory ne mesure pas la machine.'
dc_suite "ca28_limite_commande_verify" '- `COMMANDE_VERIFY` est ignorée en conteneur : la commande vient de `.factory-verify` ou du wrapper du commit testé.'
dc_suite "ca28_d165" '- Dans ce dépôt (décision D-165) : `fin-issue.sh` et les suites d'"'"'avant fusion tournent en conteneur ; la suite sur le Mac se lance sur `develop`, avant une release ou une fois par jour.'
dc_suite "ca28_nettoyage_images" '- Anciennes images : après une reconstruction, l'"'"'ancienne image reste sans nom. `docker image ls --filter dangling=true` les liste (celles d'"'"'autres projets comprises) ; vérifier chaque ligne, puis `docker image rm <id>` pour les seules images de la factory.'
dc_suite "ca28_nettoyage_cache" '- Cache de construction : `docker builder prune` le vide, pour tous les projets de la machine (les constructions suivantes seront plus longues).'
dc_suite "ca28_pas_de_system_prune" 'Ne pas utiliser `docker system prune` : il supprime aussi des conteneurs arrêtés étrangers à la factory.'
verifier "ca28_readme_lancer_suite_ne_dit_plus_une_seule_a_la_fois_par_depot" 0 "" test "$(grep -cF 'une seule à la fois par dépôt (verrou, refus immédiat)' <<<"$dc_readme")" = 0
verifier "ca28_readme_ne_dit_plus_suite_conteneur_pas_encore_appele" 0 "" test "$(grep -cF 'Pas encore appelé par `fin-issue.sh` ni par `lancer-suite.sh`' <<<"$dc_readme")" = 0
dc_compat_dit() { verifier "$1" 0 "" dc_ligne "$dc_compat" "$2"; }
dc_compat_dit "ca28_dependances_en_tete" '| Outil | Usage | macOS | Linux | Git Bash | WSL | Statut |'
dc_compat_dit "ca28_dependances_rsync_supprime" '| `rsync` | ancienne copie propre de `verify-clean.sh` | non requis | non requis | non requis | non requis | supprimé ici |'
dc_outils() { local o; for o in 'bash' 'git' '`tar`' '`stat`' '`setsid`' '`sha256sum` ou `shasum`' '`perl`' '`ps -o`' '`seq`' '`ln -s`' '`sed -i.bak`' '`docker` ou `podman`'; do grep -qF -- "| $o |" <<<"$dc_compat" || echo "$o"; done; }
verifier_exact "ca28_dependances_une_ligne_par_outil" 0 "" dc_outils
# CA-30 : une ligne par risque Windows, avec son statut
dc_compat_dit "ca30_crlf" '| Fins de ligne CRLF | **traité ici** : `.gitattributes` force LF (non vérifié sous un vrai Git pour Windows) |'
dc_compat_dit "ca30_liens_symboliques" '| Liens symboliques (`scripts/` vers `factory/scripts`, `.agents/skills`, `.claude/skills`) | **renvoyé au besoin suivant** |'
dc_compat_dit "ca30_droits_execution" '| Droits d'"'"'exécution | **renvoyé au besoin suivant** |'
dc_compat_dit "ca30_chemins" '| Chemins avec `\` | **renvoyé au besoin suivant** |'
dc_compat_dit "ca30_stat" '| Replis `stat -c … \|\| stat -f …` | **non vérifié** sous Git Bash |'
dc_compat_dit "ca30_setsid" '| `setsid` | **non vérifié** sous Git Bash (repli existant : `nohup`) |'
dc_compat_dit "ca30_rsync" '| `rsync` absent de Git Bash | **traité ici** : la copie propre ne l'"'"'emploie plus |'
dc_compat_dit "ca30_podman" '| Moteur Podman | **non vérifié sous un vrai moteur** |'
dc_compat_dit "ca30_besoin_suivant_sans_numero" 'Besoin suivant : « vérification réelle sous Git Bash ». Aucune suite de la factory n'"'"'a tourné sous Git Bash.'
# CS-08 : ce que la documentation dit de la sécurité
dc_suite "cs08_aucun_secret" '- Secrets : aucun secret dans l'"'"'image ni dans la copie ; `.env` n'"'"'est jamais copié.'
dc_suite "cs08_aucun_reseau" '- Réseau : aucun réseau pendant la suite (`--network none`) ; seul `construire` en a besoin.'
dc_suite "cs08_moteur_facultatif" 'Le moteur est facultatif : sans Docker ni Podman, les suites tournent sur la machine.'
dc_suite "cs08_acces_au_demon" '- Accès au démon : pouvoir parler au démon Docker équivaut à être administrateur de la machine (il peut monter n'"'"'importe quel dossier dans un conteneur). Ne donner cet accès qu'"'"'à qui peut déjà l'"'"'être.'
dc_jetons() { printf '%s\n%s\n' "$dc_suites" "$dc_compat" | LC_ALL=C grep -E '(ghp_|gho_|github_pat_|sk-|AKIA)[A-Za-z0-9_-]{16,}|(TOKEN|SECRET|PASSWORD)[A-Z_]*=[^ <]+'; true; }
verifier_exact "cs08_aucune_valeur_de_jeton" 0 "" dc_jetons
# CA-29 : version propre au besoin, CHANGELOG des trois groupes, UPGRADE
dc_version=1.43.0 # la version de la livraison ; factory/VERSION peut être plus récente
verifier "ca29_la_version_est_1_43_0_ou_plus_recente" 0 "" plus_recente_ou_egale "$(lire_depot "$depot" factory/VERSION | head -n1)" "$dc_version"
dc_changelog="$(lire_depot "$depot" factory/CHANGELOG.md | awk -v t="## $dc_version" '$0 == t { p = 1; next } /^## / { p = 0 } p')"
dc_upgrade="$(lire_depot "$depot" factory/UPGRADE.md | awk -v v="($dc_version)" '/^## / { p = index($0, v) > 0; next } p')"
verifier "ca29_changelog_groupe_1" 0 "" dc_ligne "$dc_changelog" '- Groupe 1, écarts Linux et Windows : la copie propre de `verify-clean.sh` n'"'"'utilise plus `rsync` ; la suite de la factory refuse de tourner en administrateur (root, code 64) ; un `.gitattributes` garde les scripts en fins de ligne LF.'
verifier "ca29_changelog_groupe_2" 0 "" dc_ligne "$dc_changelog" '- Groupe 2, suites en conteneur : clé `CONTAINER_SUITE` (défaut `no`) et ses réglages, `scripts/suite-conteneur.sh` (Docker ou Podman, Podman non vérifié sous un vrai moteur), appelé par `fin-issue.sh` et `lancer-suite.sh` ; moteur absent ou arrêté : avis puis suite sur la machine.'
verifier "ca29_changelog_groupe_3" 0 "" dc_ligne "$dc_changelog" '- Groupe 3, documentation et règles : sections « Suites en conteneur » et « Compatibilité des systèmes » de `factory/README.md` ; `AGENTS.md`, son modèle et la skill `deliver` limitent « jamais deux suites en même temps » à l'"'"'exécution hors conteneur.'
dc_up() { verifier "$1" 0 "" dc_ligne "$dc_upgrade" "$2"; }
dc_up "ca29_upgrade_cles_optionnelles" '- Clés optionnelles : `CONTAINER_SUITE` (défaut `no`) et ses réglages `CONTAINER_SUITE_*` ; sans elles, les suites tournent sur la machine comme avant.'
dc_up "ca29_upgrade_rien_a_migrer_mais_relancer_init_projet_pour_les_liens" '- Rien à migrer : remplacez `factory/`, puis relancez `./factory/init-projet.sh`, qui crée les liens `scripts/lib-suite.sh` et `scripts/suite-conteneur.sh` (sans eux, `scripts/lancer-suite.sh` ne fonctionne pas, même avec `CONTAINER_SUITE=no`). Aucune donnée, aucune clé à ajouter.'
verifier "ca29_changelog_migration_relance_init_projet_pour_les_liens" 0 "" dc_ligne "$dc_changelog" '- Migration : remplacer `factory/`, puis relancer `./factory/init-projet.sh`, qui crée les liens `scripts/lib-suite.sh` et `scripts/suite-conteneur.sh`. Voir `factory/UPGRADE.md`.'
dc_up "ca29_upgrade_moteur_facultatif" '- Le moteur (Docker ou Podman) est facultatif.'
dc_up "ca29_upgrade_rsync" '- `rsync` n'"'"'est plus requis.'
dc_up "ca29_upgrade_root" '- **Changement de comportement** : la suite de la factory (`factory/scripts/tests/run.sh`) refuse de tourner en administrateur (root, code 64).'
dc_up "ca29_upgrade_gitattributes" '- `.gitattributes` ajouté à la racine du dépôt de la factory (fins de ligne LF) ; il n'"'"'est pas dans `factory/` : un projet qui le veut le recopie.'
fi
if section "règles de la suite en conteneur : AGENTS.md, son modèle, skill deliver (PRD 035, issue 035-08)" \
  AGENTS.md factory/templates/AGENTS.md factory/skills/deliver/reprise-tours.md docs/ 'factory/*' scripts/config-factory.sh scripts/suite-conteneur.sh scripts/lancer-suite.sh scripts/fin-issue.sh scripts/verify-clean.sh; then
dr_annexe=factory/skills/deliver/reprise-tours.md
dr_ligne() { lire_fichier_depot "$depot" "$1" | grep_entier -xF -- "$2"; } # dr_ligne <chemin> <ligne entière attendue>
dr_nb() { lire_fichier_depot "$depot" "$1" | grep -cF -- "$2"; } # nombre de lignes du fichier qui contiennent la phrase
dr_options='  Options : `--section <texte>` (répétable), `--touchees <base>` (les sections que touche `<base>..HEAD` : l'"'"'usage pendant le développement) et `--lister-sections` ; sans option, la suite complète tourne (fin d'"'"'issue, avant une fusion) ; hors conteneur (suites sur la machine), jamais deux suites en même temps'
dr_commande='- `scripts/suite-conteneur.sh construire | verifier | historique` : la suite dans un conteneur jetable (Docker ou Podman) ; clé `CONTAINER_SUITE` (`yes` ou `no`, défaut `no`), lue par `scripts/config-factory.sh --suite-conteneur`. Avec `yes`, au plus `CONTAINER_SUITE_MAX` (2 par défaut) suites en conteneur en même temps, une par créneau (deux créneaux : leur nombre n'"'"'est pas encore réglable). Une suite en conteneur lancée par `scripts/lancer-suite.sh` teste sa copie du commit : un commit de la session ne la gêne pas, et le résultat ne vaut que pour le commit annoncé (voir `factory/README.md`)'
for dr_f in AGENTS.md factory/templates/AGENTS.md; do
  verifier "ca31_${dr_f}_jamais_deux_suites_limite_au_hors_conteneur" 0 "" dr_ligne $dr_f "$dr_options"
  verifier "ca31_${dr_f}_une_seule_ligne_jamais_deux_suites" 0 "" test "$(dr_nb $dr_f 'jamais deux suites en même temps')" = 1
  verifier "ca31_${dr_f}_commande_cle_lecture_creneaux_et_commit_annonce" 0 "" dr_ligne $dr_f "$dr_commande"
done
verifier "ca31_skill_jamais_deux_suites_limite_au_hors_conteneur_et_creneaux" 0 "" dr_ligne $dr_annexe '- Hors conteneur (suites sur la machine), jamais deux suites en même temps, partielles comprises. Avec `CONTAINER_SUITE=yes`, au plus `CONTAINER_SUITE_MAX` (2 par défaut) suites en conteneur en même temps, une par créneau (deux créneaux : leur nombre n'"'"'est pas encore réglable).'
verifier "ca31_skill_une_seule_ligne_jamais_deux_suites" 0 "" test "$(lire_fichier_depot "$depot" $dr_annexe | grep -ciF -- 'jamais deux suites en même temps')" = 1
verifier "ca31_skill_aucun_commit_de_la_session_limite_au_hors_conteneur" 0 "" dr_ligne $dr_annexe '- Aucun commit de la session entre cette vérification et la fin des relectures ; aucun non plus jusqu'"'"'à la fin de `scripts/fin-issue.sh` sur ce commit, sauf s'"'"'il est lancé en conteneur par `scripts/lancer-suite.sh` (lancé directement, même en conteneur, il relit `HEAD` après la suite et échoue). Une suite en conteneur lancée par `scripts/lancer-suite.sh` teste sa copie du commit : un commit de la session ne la gêne pas, et le résultat ne vaut que pour le commit annoncé.'
verifier "ca31_skill_une_seule_ligne_sur_les_commits_de_la_session" 0 "" test "$(dr_nb $dr_annexe 'Aucun commit de la session')" = 1
# CS-09 : ce qui ne porte ni sur le lieu ni sur le nombre des suites est mot pour mot celui d'avant le besoin (textes relevés en 76b498e)
dr_protege=(
  "**INTERDIT** aux agents : pousser, réécrire l'historique (\`git pu""sh\`, \`reset --hard\`, \`clean\`, \`branch -D\`, \`checkout --\`, \`restore\`) ; fusionner dans \`main\` ; lire ou copier les fichiers de secrets. Seul l'utilisateur pousse et fusionne dans \`main\`."
  "Fusion dans \`develop\` (décision D-86 de l'utilisateur) : seule la session fusionne, en local (\`git merge --no-ff\`, jamais de push), (1) une branche d'issue dont la revue est APPROUVÉ et dont \`scripts/fin-issue.sh\` rend \`FIN-ISSUE OK\`, (2) une branche \`docs/…\` dès sa relecture, sans attendre une demande par branche ; avant la fusion, la suite complète tourne avec l'historique Git, directement dans le worktree ; après, \`develop\` est vérifié et le worktree nettoyé (règle 4). Aucun autre agent ne fusionne."
  "- \`--no-verify\` réservé à l'utilisateur : un agent, session comprise, ne l'emploie jamais ; un refus du contrôle de fusion est remonté à l'utilisateur avec son message, sans contournement (\`git merge --no-verify\` et \`git commit --no-verify\` ou \`-n\` sautent ce contrôle : décision de l'utilisateur seulement, voir \`factory/README.md\`)."
  "fusionnée par la session aux seules conditions de D-86 (règle « INTERDIT » ci-dessus) et jamais dans \`main\`."
  "aucune ne donne le droit de pousser, ni de fusionner hors des conditions de D-86"
)
for dr_f in AGENTS.md factory/templates/AGENTS.md; do
  dr_i=1
  for dr_p in "${dr_protege[@]}"; do
    verifier "cs09_${dr_f}_passage_protege_${dr_i}_mot_pour_mot" 0 "" test "$(dr_nb $dr_f "$dr_p")" = 1
    dr_i=$((dr_i + 1))
  done
done
verifier "cs09_skill_la_suite_avant_fusion_d86_est_mot_pour_mot" 0 "" dr_ligne $dr_annexe '- Avant une fusion (D-86), la suite complète avec l'"'"'historique se lance par `factory/scripts/tests/run.sh` directement dans le worktree, sans résultat gardé.'
verifier "cs09_skill_le_tour_approuve_est_mot_pour_mot" 0 "" dr_ligne $dr_annexe '- Un tour `APPROUVÉ` n'"'"'est consigné qu'"'"'après le tour final et après `scripts/fin-issue.sh` ; un tour `CHANGEMENTS DEMANDÉS` est consigné avant les corrections.'
fi
suite_fichier_fini="${BASH_SOURCE[0]##*/}"; [ -z "$suite_seul" ] || . "$ici/lib/fin.sh" # fin du fichier de tests (RG-09, RG-11)
