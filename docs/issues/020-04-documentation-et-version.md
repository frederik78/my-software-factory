---
id: 020-04
titre: Documents actifs aux nouveaux noms, gardes de texte, recherche des anciens noms, version
prd: docs/prd/020-parametres-en-anglais.md
besoin: F-41
statut: À faire
depend_de: [020-03]
criteres: [CA-16, CA-17, CA-18, CA-19]
branche: feat/020-04-documentation-et-version
commits: []
revue:
---

## Objectif
Les documents actifs de la factory citent les nouveaux noms et valeurs, une garde échoue si un ancien nom y revient, les tests existants suivent sans qu'aucun cas ne soit retiré, et la version mineure suivante documente la transition et la migration (PRD 020, RG-15 à RG-17).

## Périmètre
- Dans : `AGENTS.md` et `factory/templates/AGENTS.md`, `README.md`, `factory/README.md` (table de correspondance, transition, migration, suppression prévue en majeure), `factory/START-A-PROJECT.md`, skills `deliver` et `code-review`, prompts (dont `report-format.md`), `factory/templates/docs/reviews/README.md`, commentaires des scripts ; gardes de texte à l'identique et fichier de référence (`golden/ca12-…`) de `run.sh` ; recherche des anciens noms ; `factory/VERSION` (mineure), `factory/CHANGELOG.md`, `factory/UPGRADE.md` ; inventaire des critères dans `run.sh`.
- Hors : documents historiques (entrées passées du CHANGELOG et d'UPGRADE, PRD livrés, `docs/issues/`, `docs/reviews/`, `backlog.md`, `docs/lessons.md`) ; amendements des PRD non livrés (PRD 020, section 2.6, faits par le spec-writer hors issues).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca16_…`). Texte du PRD :
- **CA-16** Given le dépôt livré, When on cherche chaque ancien nom de clé renommée (mot entier) dans les fichiers suivis hors documents historiques de RG-15 et hors PRD non livrés (section 2.6), Then il n'apparaît que dans la table de correspondance, la section « transition » de `factory/README.md`, l'entrée de cette version de `factory/CHANGELOG.md` et de `factory/UPGRADE.md`, et les cas de test de transition et de migration (CA-06 à CA-10, CA-12 à CA-14, CS) ; et Given un ancien nom ajouté à `AGENTS.md` sur une copie, Then la garde échoue.
- **CA-17** Given le dépôt livré, When on lit `AGENTS.md`, son modèle, `factory/README.md`, `factory/UPGRADE.md`, `factory/CHANGELOG.md` et `factory/VERSION`, Then ils contiennent ce que RG-15 et RG-16 décrivent, les lignes de `AGENTS.md` qui citent une clé sont identiques dans le modèle, et la version est la mineure suivant celle de `develop` avant la livraison.
- **CA-18** Given `run.sh` livré, When on compte ses cas, Then aucun cas d'avant la livraison n'est retiré (le nombre de cas hors critères de ce PRD est au moins celui d'avant), les gardes de texte à l'identique et le fichier de référence citent les nouveaux noms, et la suite passe.
- **CA-19** Given `run.sh`, When on le lance, Then CA-01 à CA-18 et CS-01 à CS-06 y figurent avec leur identifiant, `scripts/criteres-sans-test.sh` ne rend aucun critère pour les issues 020-01 à 020-04, et la suite ne modifie aucun fichier du dépôt de travail.

## Preuve attendue
Recherche des anciens noms avant (environ 490 occurrences dans 64 fichiers) et après (seulement les emplacements permis) dans la PR ; nombre de cas de `run.sh` avant / après ; garde CA-16 qui échoue sur la mutation ; `scripts/criteres-sans-test.sh 020-04` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Zones partagées : `AGENTS.md`, skill `deliver`, `factory/README.md` (PRD 013, 015, 018, 019) : ne part pas en même temps qu'une issue qui les touche ; la version suit celle de `develop` au moment de la livraison.
