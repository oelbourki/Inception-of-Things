### Purpose
- Applies an Argo CD `Application` manifest that points to the GitHub repo and waits for it to sync, demonstrating GitOps.

### Steps
1. Source `.env`, set `KUBECONFIG`.
2. `kubectl apply -n argocd manifests/dev/app.yaml` to create the Application.
3. Sleep briefly, then poll the Application `.status.sync.status` until `Synced` or timeout.
4. Prints URLs for ArgoCD UI and the application (`http://localhost:8888`).

### Notes
- Assumes `manifests/dev/app.yaml` points to `https://github.com/oelbourki/wil-playground-argocd` and configures resources exposed via LoadBalancer/Ingress accordingly.
- If multiple Applications exist, detection by `kubectl get application -o jsonpath` may pick the first; adjust to a known name if needed.
