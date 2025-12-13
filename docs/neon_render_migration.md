Migrer la base locale vers Neon et déployer l'API sur Render

Ce document décrit une procédure simple et reproductible pour :

- exporter la base Postgres locale (conteneur `christmas-db`),
- l'importer dans une base Neon distante,
- configurer et déployer l'API (backend) sur Render en pointant vers Neon.

Prérequis
- pg_dump / pg_restore (installés sur ta machine). Sur Debian/Ubuntu : `sudo apt install postgresql-client`
- Accès au projet GitHub (pour Render) ou accès direct au dépôt depuis Render
- Un compte Neon (create project & database)
- Un compte Render

1) Exporter la base locale

Option A — si tu as `pg_dump` sur l'hôte et la DB exposée sur localhost:5432 :

```bash
# crée un dump compressé
pg_dump --format=custom --no-owner --no-acl -h localhost -p 5432 -U postgres -d christmas_gifts -f /tmp/christmas_gifts.dump
```

Option B — depuis le container docker `christmas-db` :

```bash
docker exec -i christmas-db pg_dump --format=custom --no-owner --no-acl -U postgres -d christmas_gifts > /tmp/christmas_gifts.dump
```

2) Créer une base Neon et récupérer la connection string

- Dans Neon, crée un projet et une base. Récupère la connection string (format `postgresql://<user>:<password>@<host>:<port>/<db>?sslmode=require`).
- Neon fournit souvent un utilisateur et mot de passe temporaires ; garde la connection string sécurisée.

3) Importer le dump dans Neon

Option A — avec `pg_restore` et la connection string :

```bash
export NEON_CONN="postgresql://USER:PASSWORD@HOST:PORT/DBNAME?sslmode=require"
pg_restore --no-owner --no-acl -h <host> -p <port> -U <user> -d "${NEON_CONN}" /tmp/christmas_gifts.dump
```

Option B — si Neon fournit un psql-friendly connection string :

```bash
pg_restore --no-owner --no-acl --dbname="$NEON_CONN" /tmp/christmas_gifts.dump
```

Remarques :
- Si import échoue à cause d'extensions manquantes (ex: uuid-ossp), crée-les dans la base Neon :

```sql
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
```

4) Déployer l'API sur Render

- Render peut déployer des services Docker à partir du repo. Deux options :
  - Utiliser l'UI Render pour créer un service Web et pointer vers le repo GitHub ; choisir `Docker` et préciser le `Dockerfile` du backend (`backend/Dockerfile`).
  - Utiliser un `render.yaml` pour déclarer le service (exemple fourni ci-dessous).

- Variables d'environnement sur Render :
  - `DATABASE_URL` : mettre la connection string Neon (ex: `postgresql://...`).
  - `PORT` : 8080 (si le service écoute sur 8080)

- Le backend exécute `CreateTables()` au démarrage, donc la DB sera initialisée automatiquement si la connexion est valide.

Exemple minimal `render-backend.yml` (à adapter) :

```yaml
services:
  - type: web
    name: christmas-api
    env: docker
    plan: free
    repo: https://github.com/<ton-repo>/2025-devops-tp-final
    branch: main
    buildCommand: ''
    dockerfilePath: backend/Dockerfile
    envVars:
      - key: DATABASE_URL
        fromService: '' # set as secret in Render UI
      - key: PORT
        value: "8080"
```

5) Tests & vérifications

- Vérifie que l'API répond sur Render : `https://<service>.onrender.com/health` doit renvoyer `OK`.
- Met à jour le frontend `render.yml` (si tu déploies le frontend sur Render) pour rediriger `/api/*` vers l'URL Render de l'API.

Sécurité
- N'expose jamais la connection string en clair dans le repo public. Utilise les secrets / environment variables de Render.

Dépannage rapide
- Erreur d'auth : vérifie la connection string et que la base Neon autorise les connexions depuis Render.
- Erreur d'extension manquante : crée l'extension requise ou retire les dépendances.

— Fin —

