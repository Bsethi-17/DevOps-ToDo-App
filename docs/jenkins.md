# Run the Jenkins pipeline

## Start Jenkins

For a local Ubuntu installation, start the Jenkins service and open its web UI on port 8080.
See [tool installation](install-tools.md#4-java-and-jenkins) if Jenkins still needs to be installed.

```bash
sudo systemctl enable --now jenkins
sudo systemctl status jenkins
```

## Configure the job

Create a Jenkins Pipeline job using **Pipeline script from SCM**, point it
at this repository and branch, and set the script path to `Jenkinsfile`.
The branch must contain the committed `Jenkinsfile` and chart. The Jenkins
agent needs the label `linux-docker`, Git, Docker with a local
daemon accessible to the agent account, and Helm. Deployments also require
`kubectl` and `openssl` on the agent. The job uses the
Declarative Pipeline and Credentials Binding plugins.

- **CI only.** Leave `REGISTRY_PREFIX` blank and both `DEPLOY` and `CLEANUP` unchecked. Jenkins
  builds the backend, runs its integration test against a temporary PostgreSQL
  container, builds the frontend, and lints the chart.
- **Publish.** Set `REGISTRY_PREFIX` to the full repository,
  `docker.io/barsha17/todo-app`. Add a Jenkins username/password credential
  named `docker-registry` using a registry token with push access. Jenkins
  pushes both images to that repository with tags
  `backend-<commit>-<build>` and `frontend-<commit>-<build>`.
- **Deploy.** Also check `DEPLOY`, set `KUBE_NAMESPACE`, and add a Jenkins
  secret-file credential named `ubuntu-kubeconfig`. Jenkins uses the current
  context saved in that file. The cluster must be reachable from the agent,
  and the credential must be authorized to manage Helm
  release records and chart resources. Jenkins needs permission to read the
  namespace and create it if missing. It then creates `postgres-credentials` with a generated
  `password` if the Secret and PVC are both absent. Later deploys reuse the
  Secret. If the PVC exists but the Secret is missing, restore the original
  Secret before deploying. Add a Jenkins username/password credential named
  `docker-registry-pull` with the Docker Hub username and a read-only token.
  Jenkins creates or refreshes `dockerhub-pull` in the target namespace and
  wires it into both app deployments. The kubeconfig needs permission to
  create and patch Secrets in that namespace. Leave `HELM_VALUES_FILE` blank
  unless you need other chart overrides.
- **Cleanup.** Check `CLEANUP`, leave `DEPLOY` and `RESET_DATABASE` unchecked,
  and set `KUBE_NAMESPACE`. Jenkins skips builds and publishing and uninstalls the
  `todo` Helm release. The namespace, `postgres-credentials`, and PostgreSQL
  PVC are retained for the next deploy.
- **Reset the database.** Check both `CLEANUP` and `RESET_DATABASE` and leave
  `DEPLOY` unchecked. After Helm uninstalls the app, Jenkins deletes the
  PostgreSQL PVC and then the Secret. **This can permanently delete all saved
  tasks.** The namespace stays in place. The next deploy creates a fresh
  Secret and an empty database. The Kubernetes credential also needs
  permission to delete the PVC and Secret.

For local frontend access, see [Run the app on Minikube](run-minikube.md).
