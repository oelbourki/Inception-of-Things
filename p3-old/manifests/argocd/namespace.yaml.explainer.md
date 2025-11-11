### Purpose
- Declares the `argocd` Namespace to host Argo CD components and related resources.

### apiVersion/kind
- `apiVersion: v1`
- `kind: Namespace`

### metadata
- `name: argocd`

### Notes
- Even though the install script creates the namespace, keeping it declarative aids reproducibility.
