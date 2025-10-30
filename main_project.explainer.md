### Purpose
- `main_project.txt` is the project subject: requirements for Parts 1–3 and Bonus. Use it as the canonical spec.

### High-Level Breakdown
- Part 1: Vagrant + K3s (server/agent) on two VMs.
- Part 2: K3s single VM running 3 apps behind Ingress with host-based routing; app2 has 3 replicas.
- Part 3: K3d + Argo CD; deploy an app from GitHub; update from v1→v2 via Git.
- Bonus: Add local GitLab; wire Argo CD to GitLab instead of GitHub.

### Part 1 – Parameters and Expectations
- VMs: 2
  - Names: `<login>S` and `<login>SW` (Server and ServerWorker)
  - IPs (eth1): Server `192.168.56.110`, ServerWorker `192.168.56.111`
  - Resources: 1 CPU, 512–1024MB RAM recommended
- K3s:
  - Server node runs controller (server) mode
  - Worker joins as agent mode
- SSH: passwordless access expected
- Validation: `kubectl get nodes -o wide` shows both nodes in cluster

### Part 2 – Parameters and Expectations
- VM: 1
  - Name: `<login>S`
  - IP (eth1): `192.168.56.110`
- K3s server mode
- Applications: 3 simple web apps
  - Ingress routes by HTTP Host header: `app1.com`, `app2.com`, default to app3
  - app2 has 3 replicas
- Validation: `kubectl get all -n kube-system` displays 3 apps; Ingress demo works with curl using `-H "Host: appX.com"`

### Part 3 – Parameters and Expectations
- K3d cluster
- Namespaces: `argocd`, `dev`
- Argo CD installed, accessible (login provided during defense)
- Git repository: public, contains manifests; repository name includes a member login
- Application image:
  - Either `wil42/playground` (ports 8888) or your own image on Docker Hub
  - Tags: `v1` and `v2` must exist and be different
- Workflow: change manifest image tag in Git, push, Argo CD syncs to new version

### Bonus – Parameters and Expectations
- Local GitLab in namespace `gitlab`
- Argo CD sources manifests from GitLab (not GitHub)
- Must demonstrate push-to-deploy flow with version bump via GitLab

### Practical Usage
- Keep automated scripts (`make` or shell) to:
  - Bring up clusters
  - Install Argo CD
  - Apply manifests
  - Configure Ingress and demo host-routing
  - Switch image versions and trigger sync
- Ensure secrets/passwords retrieval is automated and demo-friendly.
