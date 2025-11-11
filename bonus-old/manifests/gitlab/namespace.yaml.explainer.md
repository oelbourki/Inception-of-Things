### Purpose
- Declares the `gitlab` Namespace with labels for project scoping.

### apiVersion/kind
- `apiVersion: v1`
- `kind: Namespace`

### metadata
- `name: gitlab`
- `labels`:
  - `name: gitlab`
  - `project: bonus`

### Notes
- The install script applies this manifest if present; otherwise creates the namespace imperatively.
