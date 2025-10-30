### Purpose
- Declares the `dev` Namespace where the demo application’s resources will be created by Argo CD.

### apiVersion/kind
- `apiVersion: v1`
- `kind: Namespace`

### metadata
- `name: dev`

### Notes
- Even though the Application has `CreateNamespace=true`, keeping this manifest is useful for explicitness or pre-creation.
