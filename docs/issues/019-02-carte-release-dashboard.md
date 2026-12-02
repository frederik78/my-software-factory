---
id: 019-02
titre: Carte « Release en attente » du dashboard, sans réseau et en lecture seule
prd: docs/prd/019-rappel-de-release.md
besoin: F-39
statut: Fait
depend_de: [019-01]
criteres: [CA-09, CA-10, CA-11, CS-01, CS-03]
branche: feat/019-02-carte-release-dashboard
commits: [60fd96e, a0cdcc4, b2fcb2f, 970838f, 31d4d92]
revue: docs/reviews/019-02.md
---

## Objectif
Le dashboard affiche une section « Release en attente », juste après la ligne « Généré le … », tant que la version de `develop` n'a pas de tag local, avec le même texte que `scripts/release-en-attente.sh` ; aucun appel réseau, au plus 4 appels Git par génération, rien n'est modifié (PRD 019, RG-02, RG-10, RG-11).

## Périmètre
- Dans : section de la page (texte échappé, commandes en code), absente sans release en attente, en calcul impossible ou avec la clé vide ; coût borné ; absence de sous-commande réseau pour la commande et la page ; tags hostiles ignorés ; lecture seule mesurée (références, tags, HEAD, état de l'arbre).
- Hors : calcul et textes de la commande (019-01) ; règle 10, refus de `git tag`, documentation et version (019-03) ; style de la carte au-delà de la section (PRD 017).

## Critères d'acceptation
Chaque critère doit être couvert par au moins un test dont le nom contient son identifiant (`ca09_…`, `cs01_…`). Texte du PRD :
- **CA-09** Given la situation de CA-01, When on génère la page, Then elle contient une seule section « Release en attente », juste après la ligne « Généré le … », dont le texte (balises retirées, hors titre de la section, D-143) est égal à la sortie de la commande ; Given la situation de CA-02, de CA-07 ou une clé vide, Then aucune section « Release en attente », le code reste 0 et les autres sections sont identiques à celles d'une page générée sans le calcul.
- **CA-10** Given 200 tags de version et 500 commits, When on génère la page, Then le calcul ajoute au plus 4 appels Git (comptés par le double) par génération, comme avec 2 tags ; et Given une clé vide, Then il n'en ajoute aucun.
- **CA-11** Given un distant configuré vers une adresse injoignable et un tag `v1.29.0` présent seulement sur ce distant, When on lance la commande puis la génération de la page, Then aucune sous-commande réseau n'est appelée (journal du double), le résultat est rendu sans attente réseau et la release est dite en attente (tag local absent).
- **CS-01** Given des tags `v1.0.0<script>`, `v1.0.0;touch x` et `v9.9.9$(touch pwned)` (noms permis par Git ou créés directement dans `refs/tags`), When on lance la commande puis la génération de la page, Then ces tags sont ignorés (le dernier tag est un tag valide), aucun fichier `x` ni `pwned` n'est créé et la page ne contient aucune balise venue d'un nom de tag.
- **CS-03** Given les situations de CA-01 et CA-02, When on lance la commande et la génération, Then la liste des références (`git for-each-ref`), les tags, HEAD et `git status --porcelain` sont identiques avant et après.

## Preuve attendue
Un test par critère, RED avant (page sans section) puis GREEN ; extrait HTML de la section et comptes d'appels Git du double (2 tags et 200 tags) dans la PR ; `scripts/criteres-sans-test.sh 019-02` répond OK.

## Notes
Décisions et écarts survenus pendant la livraison (une ligne chacun, datée).
- Zone `scripts/dashboard.sh` : ne part pas en même temps qu'une autre issue qui touche le dashboard (PRD 016, 017).
- 2026-12-02 : FIN-ISSUE OK 019-02 7a5cb17 : 4567 tests, 0 échec, 0 ignoré (2e passage : le premier a échoué sur le garde-fou ca36 de statuts.sh, qui lisait les motifs réseau du texte des tests de la carte) ; revue APPROUVÉE (itération 2) ; CA-09 amendé (D-143).
