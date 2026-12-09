# DevOps Task Manager

A To-Do app for the Containerized Microservices Deployment Using Docker,
Kubernetes, and Jenkins project. The Flask frontend calls a separate Flask API,
which stores tasks in PostgreSQL.

## Start here

1. [Install the tools](install-tools.md) on Ubuntu WSL or Ubuntu.
2. [Check the tools and start Minikube and Jenkins](pre-requisites.md).
3. Pick a workflow:
   - [Run manually](run-manually.md) to start Flask locally and use PostgreSQL in Docker.
   - [Run on Minikube](run-minikube.md) to deploy the three services with Helm.
   - [Run Jenkins](jenkins.md) to automate testing, builds, and optional publishing and deployment.

## Repository layout

| Path | Purpose |
| --- | --- |
| `frontend/` | Flask web UI and its Dockerfile |
| `backend/` | Flask API, integration test, and Dockerfile |
| `database/` | PostgreSQL initialization SQL |
| `charts/devops-todo/` | Helm deployment chart |
| `Jenkinsfile` | CI/CD pipeline |
