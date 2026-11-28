# Leçons

Ce qui a coûté du temps ou de la qualité dans ce projet et ce qu'on en change. Une ligne par leçon : date, constat, décision.
L'orchestrateur la relit au début d'un cycle et y ajoute à sa clôture. Les leçons valables pour tous les projets remontent dans `factory/LESSONS.md`.
- 2026-11-25 : les relecteurs code-reviewer-conformite, -qualite et -securite (006-01, 006-02) n'avaient pas d'enveloppe dans .claude/agents/ de develop (non versionné, dernier sync.sh le 2026-11-17) ; /deliver n'a pas pu les lancer et les a joués par des agents généralistes, qui ont Write et Edit. Décision : après toute fusion qui touche factory/prompts/ ou factory/claude/roles.conf, relancer ./factory/sync.sh dans develop puis redémarrer la session (les agents ne sont lus qu'au démarrage).
