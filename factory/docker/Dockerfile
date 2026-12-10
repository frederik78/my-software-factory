# Image de la suite de la factory (PRD 035, RG-10), construite sur la machine par « scripts/suite-conteneur.sh construire », jamais publiée dans un registre.
# Base : debian:bookworm-slim désignée par son empreinte (relevée le 2026-12-10) ; pour la mettre à jour, relever la nouvelle empreinte et relancer une suite complète.
# Ni fichier du projet, ni secret, ni argument venu de la machine ; identité Git fictive. La suite y tourne sans réseau, en utilisateur 1000.
# Liste des outils : celle de la suite complète verte du 2026-12-10, non réduite (chaque retrait se prouve par une suite complète).
FROM docker.io/library/debian@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e
RUN apt-get update && apt-get install -y --no-install-recommends bash git perl gawk ca-certificates procps python3 && rm -rf /var/lib/apt/lists/*
RUN git config --system user.name "Suite factory" \
 && git config --system user.email "suite@factory.invalid" \
 && git config --system safe.directory '*' \
 && git config --system init.defaultBranch develop
RUN groupadd --gid 1000 suite && useradd --uid 1000 --gid 1000 --create-home suite && install -d -o 1000 -g 1000 /travail
USER 1000:1000
WORKDIR /travail
