---
id: 020-02
titre: Lecteurs de clés aux nouveaux noms, valeurs anglaises avec transition, configuration du dépôt
prd: docs/prd/020-parametres-en-anglais.md
besoin: F-41
statut: Fait
depend_de: [020-01]
criteres: [CA-04, CA-05, CA-08, CA-10, CA-11, CA-15, CS-05]
branche: feat/020-02-lecteurs-et-valeurs-anglaises
commits: [5fd6ef9, f349377, 6d1e131, 8aa720c, 682f0b4, 9457c9f, c4b04c3, 226ffda, 7013b6b, bc6e43a, f5acd67, fc3cb92, ab5ef5b, 23c97d3, 1fb1ab1, 48daef1, 615dc36, 902ed5c]
revue: docs/reviews/020-02.md
---

## Objectif
Notification, fin d'issue, dashboard, contrôle des critères et enveloppes d'agents lisent les nouveaux noms ; les valeurs fixes passent en anglais (`yes`/`no`, `single`/`parallel`, `light`/`dark`/`auto`, `unknown`), les anciennes restant acceptées avec avertissement ; `.factory.conf` de ce dépôt et son modèle n'emploient plus que les nouveaux noms et valeurs (PRD 020, RG-07 à RG-09, RG-14).

## Périmètre
- Dans : `notifier.sh`, `init-projet.sh` (notification), `fin-issue.sh`, `dashboard.sh` (minutes, thème, option `--theme`), `criteres-sans-test.sh`, `factory/sync-claude.sh` (modèles et efforts, par rôle) ; valeurs anglaises, défauts `no`, `parallel`, `light` ; anciennes valeurs exactes acceptées avec l'avertissement de RG-09 ; `.factory.conf` du dépôt et `factory/templates/.factory.conf` (noms, valeurs, commentaires en français citant les nouveaux noms).
- Hors : table et lecture des noms (020-01) ; migration (020-03) ; documents actifs, gardes de texte, version (020-04).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca04_…`, `cs05_…`). Texte du PRD :
- **CA-04** Given les clés de notification (`NOTIFICATION_COMMAND` vers le double, `NOTIFICATION_RECIPIENT`, `NOTIFICATION_SENDER`) puis `END_ISSUE_BUILD_ARGUMENTS` et `END_ISSUE_ALLOWED_SKIPPED_TESTS=1` sous leurs nouveaux noms, When on lance `notifier.sh --test` et `fin-issue.sh` sur un build double, Then le double reçoit le destinataire et l'en-tête `From` réglés, le build reçoit les arguments réglés et un test ignoré est admis.
- **CA-05** Given `AGENTS_SILENCE_MINUTES`, `AGENTS_REMOVAL_MINUTES`, `DASHBOARD_THEME=dark`, `BASH_TEST_FUNCTIONS`, `TESTS_DIR`, `AGENT_MODEL`, `AGENT_EFFORT` et les six clés par rôle sous leurs nouveaux noms, When on génère la page, lance `criteres-sans-test.sh` et `factory/sync-claude.sh`, Then la page suit les minutes et le thème réglés, les tests sont cherchés dans le dossier et par les fonctions réglés, et chaque enveloppe d'agent porte le modèle et l'effort réglés (par rôle pour les trois relecteurs).
- **CA-08** Given `NOTIFICATION_COMMAND=<double>` dans `.factory.conf` et `NOTIFICATION_COMMANDE=` (vide) dans `.factory.local.conf`, When on lance `notifier.sh --test`, Then la notification est désactivée comme avec `NOTIFICATION_COMMAND=` vide, et l'avertissement de RG-05 est écrit.
- **CA-10** Given `yes`/`no`, `single`/`parallel`, `unknown`, puis les anciennes valeurs `oui`, `non`, `unique`, `parallele`, `inconnu`, puis `Yes`, `YES`, `oui ` et `yes` suivi d'un saut de ligne, When on lance les options de `config-factory.sh` et `fin-issue.sh`, Then les nouvelles valeurs sont acceptées sans avertissement, les anciennes valent leur traduction avec la ligne `AVERTISSEMENT : valeur …` de RG-09, les autres sont refusées (code 64, jamais `yes`), et sans réglage les options rendent `no` et `parallel`.
- **CA-11** Given `DASHBOARD_THEME` à `light`, `dark`, `auto`, puis `clair`, `sombre`, puis l'option `--theme dark` et `--theme sombre`, When on génère la page, Then la page est celle du thème clair, sombre ou auto d'avant la livraison (balises et palette identiques, horodatage retiré), les anciennes valeurs produisent l'avertissement de RG-09, et sans réglage le thème est `light`.
- **CA-15** Given le dépôt livré, When on lit `.factory.conf` et `factory/templates/.factory.conf` et on lance `scripts/config-factory.sh` dans ce dépôt, Then aucune ligne de clé n'emploie un ancien nom ni une ancienne valeur, les valeurs effectives sont les traductions de celles d'avant la livraison (`MAX_REVIEW_ITERATIONS=3`, `CLEANUP_AFTER_MERGE=yes`, `TESTS_DIR=factory/scripts/tests`…), et la sortie d'erreur est vide.
- **CS-05** Given au même niveau `BESOIN_FAIT_AUTO=oui` et `AUTO_CLOSE_NEED=no`, puis `AUTO_CLOSE_NEED=` (vide) dans `.factory.local.conf` et `BESOIN_FAIT_AUTO=oui` dans `.factory.conf`, When on lance `--besoin-fait-auto`, Then il rend `no` dans le premier cas et 64 dans le second, jamais `yes`.

## Preuve attendue
Un test par critère RED puis GREEN ; pages du dashboard avant / après comparées sans horodatage pour les trois thèmes ; sortie de `scripts/config-factory.sh` du dépôt avant / après (valeurs traduites, sortie d'erreur vide) dans la PR ; `scripts/criteres-sans-test.sh 020-02` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Zones partagées : `scripts/dashboard.sh` (PRD 016, 017), `.factory.conf` et son modèle (PRD 013, 016, 019, F-40) : ne part pas en même temps qu'une issue qui les touche.
- 2026-12-03 : revue 020-01 (MINEURS reportés ici) : (1) `lib-config.sh` : l'avertissement d'ancien nom n'est pas dédupliqué quand `config_valeur` est appelée dans une substitution de commande (la variable est perdue dans le sous-shell) : RG-05 « au plus une fois par commande » doit être tenu quand 020-02 lit deux fois la même clé ; (2) cas de refus de `Yes`, `YES` et `yes` suivi d'un saut de ligne (CA-10) ; (3) messages de refus à mettre à jour (« oui ou non attendu », « unique ou parallele attendu ») ; (4) retirer les alias `AGENT_MODELE_DEFAUT` et `AGENTS_RETRAIT_MINUTES_DEFAUT` de `lib-config.sh` ; (5) `dashboard.sh` et `sync-claude.sh` affichent encore l'ancien nom dans leurs messages de refus.
- 2026-12-08 : FIN-ISSUE OK 020-02 902ed5c : 6135 tests, 0 échec, 0 ignoré
- 2026-12-08 : revue 020-02 (MINEURS reportés ici) : (1) message d'exécution de `consigner.sh` (lignes 437-438) qui cite encore l'ancien nom : à traiter en 020-04 ; (2) la déduplication de l'avertissement RG-09 n'est pas testée. FIN-ISSUE OK 020-02 902ed5c : 6135 tests, 0 échec, 0 ignoré.
