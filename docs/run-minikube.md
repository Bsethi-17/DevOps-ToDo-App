# Run the app on Minikube

Run these commands from the repository root. See [project setup](pre-requisites.md).

## Start the cluster

```bash
minikube start --driver=docker --cpus=2 --memory=3072
kubectl get nodes
```

## Build and load the images

From the repository root in Ubuntu WSL, build and load the two application images:

```bash
docker build -t devops-todo-backend:local ./backend
docker build -t devops-todo-frontend:local ./frontend
minikube image load devops-todo-backend:local
minikube image load devops-todo-frontend:local
```

## Deploy with Helm

The chart in `charts/devops-todo` defaults to the two `:local` images
loaded into Minikube.

```bash
helm lint charts/devops-todo
helm template todo charts/devops-todo --namespace devops-todo-helm
kubectl create namespace devops-todo-helm
openssl rand -hex 24 | tr -d '\n' |
  kubectl -n devops-todo-helm create secret generic postgres-credentials \
    --from-file=password=/dev/stdin
helm upgrade --install todo charts/devops-todo \
  --namespace devops-todo-helm --wait --timeout 4m
kubectl -n devops-todo-helm port-forward svc/todo-frontend 8082:8000
```

Create the namespace and database Secret once. On later upgrades, reuse the
Secret because PostgreSQL initializes its password when it first creates the
database. Open [My tasks](http://localhost:8082) while the port-forward is
running. Helm retains the PostgreSQL volume claim when you uninstall the
release. Deleting the namespace also deletes its claim.

## Share the chart

To share the chart, run `helm package charts/devops-todo` and distribute the
resulting archive. Publish both app images to a registry the recipient can
access. Their values file can set `frontend.image` and `backend.image` to
the published repositories and tags, `imagePullSecrets` for a private
registry, and `postgres.storage` for their cluster. They must create the
Secret named by `postgres.existingSecret` in the release namespace using
the key set by `postgres.passwordKey`.

The chart packages its own copy of `database/init.sql` under `files/`.
Keep both copies in sync when changing the bootstrap schema.
