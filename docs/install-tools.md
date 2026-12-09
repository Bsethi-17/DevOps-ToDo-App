# Install the prerequisite tools

Run these steps in Ubuntu WSL or Ubuntu. Skip tools you already have.

## 1. Git and Python

```bash
sudo apt update
sudo apt install git python3 python3-venv curl openssl
git --version
python3 --version
```

## 2. Docker

Set up Docker’s Apt repository, install Docker Engine, and configure access
for your Ubuntu user. [Docker Engine setup for Ubuntu](https://docs.docker.com/engine/install/ubuntu/), [Run Docker as a regular user](https://docs.docker.com/engine/install/linux-postinstall/)

```bash
docker info
```

## 3. kubectl and Minikube

Install the Linux binaries, then check both commands. [Install kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/), [Install Minikube](https://minikube.sigs.k8s.io/docs/start/)

```bash
kubectl version --client
minikube version
```

## 4. Java and Jenkins

Install a supported Java version, configure the Jenkins LTS Apt repository,
then install Jenkins. [Jenkins setup for Ubuntu](https://www.jenkins.io/doc/book/installing/linux/#debianubuntu)

```bash
sudo apt install fontconfig openjdk-21-jre
sudo apt install jenkins
java -version
```

## 5. Helm

Download the Helm v4.3.1 Linux archive and its SHA-256 checksum for your
architecture, then verify and extract it. [Official Helm installation guide](https://helm.sh/docs/intro/install/)

```bash
sudo install -m 0755 "linux-$(dpkg --print-architecture)/helm" /usr/local/bin/helm
helm version --short
```
