---
title: Run CALM Hub with C4 and Layers
description: Start CALM Hub locally with the C4 and enterprise architecture layers extensions using Docker Compose
---

## Requirements

* Docker with Docker Compose
* Node.js 26

## Start CALM Hub

From the repository root, install the npm workspaces and copy the CALM schemas that MongoDB needs:

```bash
npm ci
npm run calm-hub:copy-schemas
```

Then start the Compose stack:

```bash
cd calm-hub/deploy
docker compose up --build
```

The `deploy/.env` file selects the `jvm` profile by default. Compose starts CALM Hub, MongoDB,
the C4 sidecar, and the `ea-layers` sidecar. It builds the extension images from the repository
source and shares their manifests with Hub.

Open [http://localhost:8080](http://localhost:8080). In the Diagram tab, select the C4 or Layers
lens. The API documentation is at [http://localhost:8080/q/swagger-ui/](http://localhost:8080/q/swagger-ui/).

## Stop CALM Hub

From `calm-hub/deploy`, stop the stack:

```bash
docker compose down
```

Compose keeps the extension-manifest and identity-key volumes. MongoDB data is not stored in a
named volume in this local Compose setup. To remove the named volumes as well:

```bash
docker compose down --volumes
```

## Security

The `jvm` profile uses the `no-auth` Quarkus profile for local testing. Do not use this configuration
in production.

See the [CALM Hub README](../calm-hub/README.md) and
[Docker Compose configuration](../calm-hub/deploy/docker-compose.yml) for details.
