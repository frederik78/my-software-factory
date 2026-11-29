---
id: 021-06
titre: Procédures de deliver en scripts : skill, AGENTS.md, prompts, documentation et version
prd: docs/prd/021-procedures-deliver-en-scripts.md
besoin: F-42
statut: À faire
depend_de: [021-02, 021-05, 018-04]
criteres: [CA-23, CA-24, CA-25, CS-08, CS-09]
branche: feat/021-06-skill-documentation-version
commits: []
revue:
---

## Objectif
La skill `deliver` ne garde qu'une ligne par procédure ; `AGENTS.md` et son modèle listent les quatre commandes, ajoutent la règle 11, complètent la ligne INTERDIT (D-86) et l'étape 6 ; les prompts des sous-agents leur interdisent ces scripts ; README, CHANGELOG, UPGRADE et version suivent (RG-26 à RG-32 ; D-124, D-126).

## Périmètre
- Dans : quatre lignes du noyau de la skill à la place des procédures écrites à la main, jugement conservé (RG-26) ; taille du noyau mesurée avant et après (RG-27) ; commandes et règle 11 dans `AGENTS.md` et son modèle (RG-28) ; ligne INTERDIT (RG-29) ; étape 6 (RG-30) ; ligne d'interdit dans `factory/prompts/developer.md` et les prompts des relecteurs (RG-31) ; `factory/README.md`, liens posés par `init-projet.sh`, `factory/VERSION`, `CHANGELOG.md`, `UPGRADE.md` (RG-32) ; inventaire des tests (CA-25) ; absence d'opération réseau des quatre scripts (CS-09).
- Hors : comportement des scripts (021-01 à 021-05) ; règle 10 (PRD 019).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca23_…`, `cs08_…`). Texte exact : PRD 021, section 5 (CA-23 à CA-25) et section 6 (CS-08, CS-09).

## Preuve attendue
Gardes de texte lues dans `HEAD` avec mutations sur copie (D-85) qui font échouer chaque garde ; taille du noyau (`wc -c`) au commit de départ figée dans le test et chiffre après dans la PR et le CHANGELOG ; `scripts/criteres-sans-test.sh 021-06` à OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- 2026-11-29 : D-126 (Q-04 : étape 6 amendée, branche de clôture fusionnée aussitôt ; Q-05 : ligne INTERDIT complétée, la fusion reste interdite aux sous-agents, `main`, push et réécriture restent interdits à tous les agents).
- 2026-11-29 : zones partagées avec 015-01, 018-04, 019-03, 020-04 (skill, `AGENTS.md` et modèle) : ne pas partir en même temps ; numéro de règle = suivant la dernière règle de l'orchestrateur au moment de la livraison (11 si 015 et 019 sont livrés).
