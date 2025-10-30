### Purpose
- Exposes `app=app-three` on port 80 for Ingress and default routing.

### spec
- `selector.app: app-three`
- `ports`: `port: 80`, `targetPort: 80`

### Notes
- This service is referenced by both `host: app3.com` and the catch-all Ingress rule.
