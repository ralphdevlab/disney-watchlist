# Disney Watchlist

[![CI](https://github.com/ralphdevlab/disney-watchlist/actions/workflows/ci.yml/badge.svg)](https://github.com/ralphdevlab/disney-watchlist/actions/workflows/ci.yml)

A small web app for tracking which Disney movies you've watched, with a full delivery pipeline around it. The app is simple on purpose. The focus is getting it from a commit to a running container: tests, a published image, Kubernetes, Terraform, logging and load testing.

**Stack:** Java 17 · Spring Boot 4 · Thymeleaf · PostgreSQL · JUnit · Docker · GitHub Actions · Kubernetes · Terraform

## From commit to container

```mermaid
flowchart LR
    A[Push to main] --> B[Build and run tests]
    B -->|pass| C[Build Docker image]
    C --> D[(GitHub Container Registry)]
    D --> E[Local Kubernetes]
    D --> F[Terraform:<br/>2 app containers + PostgreSQL]
```

GitHub Actions handles everything up to the registry. The image is built only if the tests pass, and it's tagged with the commit SHA so a deployment can pin an exact version. Deploying is a manual step, and everything runs on a local machine.

## What the app does

- Loads 109 movies into an empty database on first start
- Searches titles, ignoring case
- Filters by all, watched or unwatched, and combines the filter with search
- Marks movies as watched or unwatched
- Adds new movies

## Run it locally

You need JDK 17 and Docker.

```bash
# 1. Start PostgreSQL
docker run -d --name watchlist-db -p 5432:5432 \
  -e POSTGRES_DB=disney_watchlist \
  -e POSTGRES_USER=disney \
  -e POSTGRES_PASSWORD=disney \
  postgres:16

# 2. Start the app
./gradlew bootRun
```

Open http://localhost:8080/movies.

The app reads `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` and `DB_PASSWORD`. The defaults match the command above and are for local use only.

## Tests

```bash
./gradlew test
```

The 15 tests cover the model, the repository queries, the controller and application startup. They use an in-memory H2 database, so PostgreSQL isn't needed.

## Run it with Terraform

Terraform starts PostgreSQL and two copies of the app that share it, on ports 8090 and 8091.

First, set `host` in the `provider "docker"` block of `terraform/main.tf` to your own Docker socket. On Linux that's usually `unix:///var/run/docker.sock`.

```bash
cd terraform
terraform init
terraform plan  -var="image_tag=latest"
terraform apply -var="image_tag=latest"
terraform destroy    # when you're done
```

Open http://localhost:8090/movies. Set `instance_count` to run more copies.

## Run it on Kubernetes

```bash
kubectl apply -f k8s/
kubectl port-forward service/disney-watchlist-service 9090:8080
```

Open http://localhost:9090/movies.

The manifest pins an earlier image that uses an in-memory database, so data resets when the pod restarts. The PostgreSQL version runs through Terraform.

## Logging

The app logs through SLF4J and Logback: `DEBUG` for request details, `INFO` for completed actions, `WARN` for odd input and `ERROR` for failed updates.

```bash
kubectl logs deployment/disney-watchlist | grep -E ' (WARN|ERROR) '
```

Change the level without rebuilding the image:

```bash
kubectl set env deployment/disney-watchlist \
  SPRING_APPLICATION_JSON='{"logging.level.com.ralph.disney_watchlist":"INFO"}'
```

## Monitoring and load testing

The load scripts use ApacheBench (`ab`). `sample.sh` uses `kubectl top`, which needs metrics-server:

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Docker Desktop only: accept its self-signed certificates
kubectl patch deployment metrics-server -n kube-system --type='json' \
  -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
```

| Script | What it does |
|---|---|
| `monitoring/sample.sh [samples] [seconds]` | Prints CPU and memory use for the app pod |
| `monitoring/workload.sh` | Sends requests for 60 seconds through the port-forward on 9090 |
| `profiling/workload.sh` | Tests the list, search and filter pages on port 8080 |

To see how the app behaves under load, run `sample.sh` in one terminal and `monitoring/workload.sh` in another.

## Design choices

- **Tests don't need a real database.** H2 keeps CI fast and simple. The tradeoff is that PostgreSQL-only problems won't show up in tests.
- **Only one instance loads the starter movies.** With two copies sharing a database, both could see it empty and load the list twice. Terraform turns loading on for the first copy only, through `APP_SEED_DATA`.
- **Bad input doesn't break the page.** An unknown filter falls back to showing everything and logs a warning.

## Known limits

- There are no user accounts, so everyone shares one list.
- The Kubernetes setup doesn't use PostgreSQL yet.

## About

Built by [Ralph Alexandre](https://github.com/ralphdevlab). It started as coursework for Software Integration, Configuration, and Testing at Valencia College.

Features went from issue to pull request. For example, the watched filter started as [issue #3](../../issues/3) and landed in [pull request #4](../../pull/4).

This is a student project and isn't affiliated with or endorsed by Disney.
