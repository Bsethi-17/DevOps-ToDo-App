pipeline {
    agent { label 'linux-docker' }

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout()
        timeout(time: 30, unit: 'MINUTES')
    }

    parameters {
        string(name: 'REGISTRY_PREFIX', defaultValue: '', trim: true,
               description: 'Full image repository, for example docker.io/barsha17/todo-app. Leave empty for CI only.')
        booleanParam(name: 'DEPLOY', defaultValue: false,
                     description: 'Deploy the published images using Helm.')
        booleanParam(name: 'CLEANUP', defaultValue: false,
                     description: 'Uninstall the todo Helm release. Keep the database unless RESET_DATABASE is selected.')
        booleanParam(name: 'RESET_DATABASE', defaultValue: false,
                     description: 'Permanently delete saved tasks by removing the PostgreSQL PVC and Secret. Requires CLEANUP.')
        string(name: 'KUBE_CONTEXT', defaultValue: '', trim: true,
               description: 'Target context in the Jenkins kubeconfig. Required for deployment or cleanup.')
        string(name: 'KUBE_NAMESPACE', defaultValue: 'devops-todo-helm', trim: true,
               description: 'Target namespace. Created on first deployment if missing.')
        string(name: 'HELM_VALUES_FILE', defaultValue: '', trim: true,
               description: 'Optional path to an environment values file in the checkout.')
    }

    stages {
        stage('Validate parameters') {
            steps {
                script {
                    if (params.RESET_DATABASE && !params.CLEANUP) {
                        error('RESET_DATABASE requires CLEANUP.')
                    }
                    if (params.DEPLOY && params.CLEANUP) {
                        error('Select either DEPLOY or CLEANUP for this run.')
                    }
                    if ((params.DEPLOY || params.CLEANUP) && (!params.KUBE_CONTEXT || !params.KUBE_NAMESPACE)) {
                        error('Deployment and cleanup require KUBE_CONTEXT and KUBE_NAMESPACE.')
                    }
                    if (params.DEPLOY && !params.REGISTRY_PREFIX) {
                        error('Deployment requires REGISTRY_PREFIX.')
                    }
                    if (!params.CLEANUP && params.REGISTRY_PREFIX && !(params.REGISTRY_PREFIX ==~ /[a-z0-9.-]+(:[0-9]+)?\/[a-z0-9][a-z0-9._\/-]*/)) {
                        error('REGISTRY_PREFIX must contain a registry host and lowercase repository path, without a tag.')
                    }
                }
            }
        }

        stage('Checkout') {
            when { expression { !params.CLEANUP } }
            steps {
                checkout scm
                script {
                    def revision = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
                    env.IMAGE_TAG = "${revision}-${env.BUILD_NUMBER}"
                }
            }
        }

        stage('Build backend') {
            when { expression { !params.CLEANUP } }
            steps {
                sh 'docker build --tag "devops-todo-backend:$IMAGE_TAG" ./backend'
            }
        }

        stage('Integration test') {
            when { expression { !params.CLEANUP } }
            steps {
                sh '''
                    set -eu
                    test_dir=$(mktemp -d)
                    network="todo-ci-${test_dir##*/}"
                    database="$network-db"
                    cleanup() {
                        docker rm -fv "$database" >/dev/null 2>&1 || true
                        docker network rm "$network" >/dev/null 2>&1 || true
                        rmdir "$test_dir"
                    }
                    trap cleanup EXIT

                    docker network create "$network" >/dev/null
                    docker run --detach --name "$database" --network "$network" --network-alias db \
                        -e POSTGRES_DB=todo -e POSTGRES_PASSWORD=ci-test-password postgres:17 >/dev/null

                    attempts=0
                    until docker exec "$database" pg_isready -h 127.0.0.1 -U postgres -d todo; do
                        attempts=$((attempts + 1))
                        if [ "$attempts" -ge 30 ]; then
                            docker logs "$database"
                            exit 1
                        fi
                        sleep 1
                    done

                    docker run --rm --network "$network" \
                        --mount "type=bind,src=$WORKSPACE,dst=/workspace,readonly" --workdir /workspace \
                        -e TEST_DATABASE_URL=postgresql://postgres:ci-test-password@db:5432/todo \
                        "devops-todo-backend:$IMAGE_TAG" python -m unittest -v backend.test_app
                '''
            }
        }

        stage('Build frontend and validate chart') {
            when { expression { !params.CLEANUP } }
            steps {
                sh '''
                    set -eu
                    docker build --tag "devops-todo-frontend:$IMAGE_TAG" ./frontend
                    diff --strip-trailing-cr -q database/init.sql charts/devops-todo/files/init.sql
                    helm lint --strict charts/devops-todo
                '''
            }
        }

        stage('Publish images') {
            when { expression { !params.CLEANUP && params.REGISTRY_PREFIX != '' } }
            steps {
                withCredentials([usernamePassword(credentialsId: 'docker-registry', usernameVariable: 'REGISTRY_USER', passwordVariable: 'REGISTRY_PASSWORD')]) {
                    sh '''
                        set +x
                        set -eu
                        DOCKER_CONFIG=$(mktemp -d)
                        export DOCKER_CONFIG
                        trap 'rm -rf -- "$DOCKER_CONFIG"' EXIT
                        printf '%s' "$REGISTRY_PASSWORD" |
                            docker login "${REGISTRY_PREFIX%%/*}" --username "$REGISTRY_USER" --password-stdin
                        for service in backend frontend; do
                            image="devops-todo-$service:$IMAGE_TAG"
                            published_image="$REGISTRY_PREFIX:$service-$IMAGE_TAG"
                            docker tag "$image" "$published_image"
                            docker push "$published_image"
                        done
                    '''
                }
            }
        }

        stage('Deploy with Helm') {
            when { expression { params.DEPLOY } }
            steps {
                withCredentials([
                    file(credentialsId: 'ubuntu-kubeconfig', variable: 'KUBECONFIG'),
                    usernamePassword(credentialsId: 'docker-registry-pull', usernameVariable: 'REGISTRY_PULL_USER', passwordVariable: 'REGISTRY_PULL_TOKEN')
                ]) {
                    sh '''
                        set +x
                        set -eu
                        kube() {
                            kubectl --context "$KUBE_CONTEXT" --namespace "$KUBE_NAMESPACE" "$@"
                        }

                        namespace=$(kube get namespace "$KUBE_NAMESPACE" --ignore-not-found -o name)
                        if [ -z "$namespace" ]; then
                            kube create namespace "$KUBE_NAMESPACE"
                        fi

                        registry_host=${REGISTRY_PREFIX%%/*}
                        if [ "$registry_host" = docker.io ]; then
                            registry_host=https://index.docker.io/v1/
                        fi
                        registry_auth=$(printf '%s' "$REGISTRY_PULL_USER:$REGISTRY_PULL_TOKEN" | openssl base64 -A)
                        printf '{"auths":{"%s":{"auth":"%s"}}}' "$registry_host" "$registry_auth" |
                            kube create secret generic dockerhub-pull --type=kubernetes.io/dockerconfigjson \
                                --from-file=.dockerconfigjson=/dev/stdin --dry-run=client -o yaml |
                            kube apply --server-side --force-conflicts --field-manager=jenkins -f -
                        unset registry_auth REGISTRY_PULL_USER REGISTRY_PULL_TOKEN

                        secret=$(kube get secret postgres-credentials --ignore-not-found -o name)
                        if [ -z "$secret" ]; then
                            claim=$(kube get pvc todo-postgres-data --ignore-not-found -o name)
                            if [ -n "$claim" ]; then
                                echo 'Restore postgres-credentials for the existing PostgreSQL volume before deploying.' >&2
                                exit 1
                            fi
                            password=$(openssl rand -hex 32)
                            printf '%s' "$password" |
                                kube create secret generic postgres-credentials --from-file=password=/dev/stdin
                            unset password
                        fi

                        set -- todo charts/devops-todo --kube-context "$KUBE_CONTEXT" --namespace "$KUBE_NAMESPACE"
                        if [ -n "$HELM_VALUES_FILE" ]; then
                            set -- "$@" --values "$HELM_VALUES_FILE"
                        fi
                        helm upgrade --install "$@" --wait --timeout 4m \
                            --set-string registryPullSecret=dockerhub-pull \
                            --set-string postgres.existingSecret=postgres-credentials \
                            --set-string postgres.passwordKey=password \
                            --set-string "backend.image.repository=$REGISTRY_PREFIX" \
                            --set-string "frontend.image.repository=$REGISTRY_PREFIX" \
                            --set-string "backend.image.tag=backend-$IMAGE_TAG" \
                            --set-string "frontend.image.tag=frontend-$IMAGE_TAG"
                    '''
                }
            }
        }

        stage('Clean up Helm release') {
            when { expression { params.CLEANUP } }
            steps {
                withCredentials([file(credentialsId: 'ubuntu-kubeconfig', variable: 'KUBECONFIG')]) {
                    sh '''
                        helm uninstall todo --kube-context "$KUBE_CONTEXT" --namespace "$KUBE_NAMESPACE" \
                            --ignore-not-found --cascade foreground --wait --timeout 4m
                    '''
                }
            }
        }

        stage('Reset database') {
            when { expression { params.CLEANUP && params.RESET_DATABASE } }
            steps {
                withCredentials([file(credentialsId: 'ubuntu-kubeconfig', variable: 'KUBECONFIG')]) {
                    sh '''
                        set -eu
                        kube() {
                            kubectl --context "$KUBE_CONTEXT" --namespace "$KUBE_NAMESPACE" "$@"
                        }
                        kube delete pvc todo-postgres-data --ignore-not-found --wait=true --timeout=4m
                        kube delete secret postgres-credentials --ignore-not-found --wait=true --timeout=1m
                    '''
                }
            }
        }
    }
}
