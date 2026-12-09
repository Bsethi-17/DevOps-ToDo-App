## Pre-reqs

```
git --version
docker --version
docker info
kubectl version --client
minikube version
java -version
```

------------------------------------------

## Start Kubernetes Cluster using minikube

```
minikube start --driver=docker --cpus=2 --memory=3072
```
This command will allocate 2 CPU cores, 3 GB RAM and Docker as container driver

### Verify kubernetes

```
kubectl get nodes
```
```
kubectl get pods -A
```

## Jenkins

```
sudo systemctl enable jenkins
sudo systemctl start jenkins
sudo systemctl status jenkins
```
