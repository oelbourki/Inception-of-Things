### Purpose
- This file (`correction.txt`) mirrors the official peer-evaluation checklist for the Inception-of-Things project. It enumerates what evaluators verify during defense across Parts 1–3 and the Bonus.

### Structure and Key Sections
- Introduction/Guidelines: rules for fair evaluation and repository scope.
- Preliminary tests: cloning on the evaluated machine; VM usage requirement.
- Global configuration and explanation: candidates must explain K3s, Vagrant, K3d, CI/CD, Argo CD.
- Part 1 (Configuration/Usage): Vagrantfile with 2 VMs, naming, IPs, eth1 interface, K3s server/agent, cluster verification.
- Part 2 (Configuration/Usage): single VM, hostname/IP, K3s, 3 apps, Ingress-based host routing, replica count checks.
- Part 3 (Configuration/Usage): K3d cluster, namespaces `argocd` and `dev`, Argo CD access, GitHub repository naming, Docker image and tags v1/v2, sync and version bump via Git.
- Bonus: local GitLab integration; verify project creation/push and that Part 3 still works using GitLab.

### How It’s Used
- As a defense checklist: evaluators follow it point-by-point. Your repository should include scripts/manifests enabling you to demonstrate each requirement quickly.

### Important Parameters/Expectations Called Out
- Folder layout at repo root: `p1`, `p2`, `p3`, optional `bonus`.
- Part 1 IPs: Server `192.168.56.110`, ServerWorker `192.168.56.111`; hostnames `<login>S` and `<login>SW`.
- Part 2: one VM named `<login>S`, 3 apps, app2 with 3 replicas, host-based routing via Ingress.
- Part 3: Namespaces `argocd`, `dev`; deploy app from GitHub via Argo CD; Docker image `v1` → `v2` update.
- Bonus: local GitLab namespace `gitlab`, Argo CD uses GitLab repo; push and sync from GitLab.

### Practical Tips
- Prepare `make` targets and scripts to show each check fast (cluster up, app deploy, ingress demos, argocd login, git push update, etc.).
- Keep credentials retrieval scripted (e.g., Argo CD admin password, GitLab root password).
