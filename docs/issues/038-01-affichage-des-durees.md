---
id: 038-01
titre: La suite affiche la durée de chaque section et la liste des plus lentes
prd: docs/prd/038-duree-des-suites.md
besoin: F-56
statut: En cours
depend_de: []
criteres: [CA-01, CA-02, CA-03, CA-04, CA-05, CA-06, CA-07, CA-08, CA-09, CS-01, CS-02]
criteres_justification: un seul affichage (quelques lignes de sortie), les 11 critères en vérifient les contrats sur la même suite d essai
branche: feat/038-01-affichage-des-durees
commits: []
revue:
---

## Objectif
La suite affiche la durée de chaque section et la liste des plus lentes.

## Périmètre
- Dans : lignes de durée, liste des sections les plus lentes, contrats de sortie inchangés par ailleurs (sections 2.1 et 4).
- Hors : accélérations (038-02), optimisation des scripts et documentation (038-03).

## Critères d'acceptation
Les critères listés dans l'en-tête (`criteres`), tels que définis dans le PRD 038. Chaque critère doit être couvert par au moins un test
dont le nom contient son identifiant (ex. `ca01_…`, `cs01_…`).

## Preuve attendue
Un test par critère, RED puis GREEN ; `scripts/criteres-sans-test.sh 038-01` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
