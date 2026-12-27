# GitOps on Kubernetes with K3s, Argo CD and GitLab

**A Git push is all it takes to deploy: Argo CD watches a repository and keeps the Kubernetes cluster identical to what is in it.** The project builds up to that in four steps, from an empty virtual machine to a self-hosted GitLab.

```mermaid
flowchart LR
    Dev([Developer]) -->|git push| Repo[(Git repository<br/>GitHub or local GitLab)]

    subgraph cluster [K3d cluster on Docker]
        Argo[Argo CD]
        subgraph dev [namespace: dev]
            App[Application pods]
        end
        Traefik[Traefik ingress]
    end

    Argo -->|watches| Repo
    Argo -->|creates, updates,<br/>deletes, repairs| App
    User([Browser]) --> Traefik --> App
```

If someone changes the cluster by hand, Argo CD puts it back (`selfHeal`). If a file is removed from Git, the matching resource is removed from the cluster (`prune`).

## The four parts

| Part | What it builds | Tools |
|---|---|---|
| [`p1`](p1) | A two-node cluster: one server and one worker that joins it automatically | K3s, Vagrant, VirtualBox |
| [`p2`](p2) | Three web apps behind one address, chosen by host name | Deployments, Services, Ingress |
| [`p3`](p3) | Continuous deployment from GitHub | K3d, Argo CD |
| [`bonus`](bonus) | The same, from a self-hosted GitLab in its own virtual machine | GitLab CE, Vagrant |

Part 3 deploys the manifests of [oel-bour-playground-argocd](https://github.com/oelbourki/oel-bour-playground-argocd). To see it work, change the image version in that kind of repository, push, and watch Argo CD update the app.

## Run part 3

It needs Linux and Docker.

```bash
git clone https://github.com/oelbourki/Inception-of-Things.git
cd Inception-of-Things
./utils/install_project_dependencies.sh   # Vagrant, Docker, k3d, kubectl, Argo CD CLI, Helm

cd p3
./setup.sh
make up             # create the cluster, install Argo CD, deploy the app
make argocd-info    # address and password of the Argo CD interface
```

- Argo CD: http://localhost:8081
- The deployed app: http://localhost:8888

`make down` stops everything. The other parts work the same way: `./setup.sh`, then `make up`. Parts 1 and 2 and the bonus also need VirtualBox and virtualization enabled in the BIOS.

Commands, settings and troubleshooting are in [docs/GUIDE.md](docs/GUIDE.md).

## Scope

This runs on one computer, for learning. A production setup would also need TLS, a secret manager, backups and more than one server node.

---

A project from the [42](https://42.fr) curriculum ("Inception-of-Things"), by [Otmane El Bourki](https://oelbourki.com).
