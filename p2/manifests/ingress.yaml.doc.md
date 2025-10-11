# ingress.yaml Documentation

## Purpose

The `ingress.yaml` file defines a Kubernetes Ingress resource that routes HTTP traffic to different applications based on the Host header. It leverages K3s's built-in Traefik Ingress Controller to provide host-based virtual routing.

## Overview

This Ingress:
- Routes traffic for three different hostnames to three different services
- Provides a default route for requests without a Host header
- Uses Traefik (K3s default) as the Ingress Controller
- Enables access to all applications through a single IP address

## Complete File Content

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress
spec:
  rules:
    - host: app1.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-one-service
                port:
                  number: 80
    - host: app2.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-two-service
                port:
                  number: 80
    - host: app3.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-three-service
                port:
                  number: 80
    - http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-three-service
                port:
                  number: 80
```

## Breakdown

### API Version and Kind

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
```

- **API Version**: `networking.k8s.io/v1` (stable API)
- **Kind**: Ingress (routing resource)

### Metadata

```yaml
metadata:
  name: apps-ingress
```

- **Name**: `apps-ingress`
- Unique identifier for this Ingress resource
- Used in kubectl commands: `kubectl get ingress apps-ingress`

### Routing Rules

The Ingress has **4 rules**:

#### Rule 1: App1 Routing

```yaml
- host: app1.com
  http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-one-service
            port:
              number: 80
```

**When**: Request has `Host: app1.com` header
**Then**: Route to `app-one-service` on port 80
**Path**: All paths starting with `/` (i.e., everything)

**Examples**:
- `http://app1.com/` → app-one-service
- `http://app1.com/page` → app-one-service
- `http://app1.com/api/data` → app-one-service

#### Rule 2: App2 Routing

```yaml
- host: app2.com
  http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-two-service
            port:
              number: 80
```

**When**: Request has `Host: app2.com` header
**Then**: Route to `app-two-service` on port 80

**Special**: App2 has 3 replicas, so this service load-balances across 3 pods.

#### Rule 3: App3 Routing

```yaml
- host: app3.com
  http:
    paths:
      - path: /
        pathType: Prefix
        backend:
              service:
                name: app-three-service
                port:
                  number: 80
```

**When**: Request has `Host: app3.com` header
**Then**: Route to `app-three-service` on port 80

#### Rule 4: Default Route

```yaml
- http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-three-service
            port:
              number: 80
```

**When**: Request has **no Host header** or unmatched host
**Then**: Route to `app-three-service` on port 80 (fallback)

**Examples**:
- `http://192.168.56.110/` → app-three-service
- `http://unknown.com/` → app-three-service (if accessing via IP)

**Note**: No `host` field means this rule matches any host.

## Path Types

### Prefix Path Type

```yaml
pathType: Prefix
```

**Meaning**: Match if request path starts with specified path

**Examples with `path: /`**:
- ✓ `/` matches
- ✓ `/page` matches
- ✓ `/api/data` matches
- ✓ Everything matches (since all paths start with `/`)

**Other options**:
- `Exact`: Must match exactly
- `ImplementationSpecific`: Depends on Ingress Controller

## Traffic Flow

### With Host Header

```
User Request: http://app1.com/
    ↓
Traefik Ingress Controller (192.168.56.110:80)
    ↓
Checks Host header: "app1.com"
    ↓
Matches Rule 1
    ↓
Routes to app-one-service:80
    ↓
Service selects pod (selector: app=app-one)
    ↓
Pod serves response
    ↓
Response returned to user
```

### Without Host Header

```
User Request: http://192.168.56.110/
    ↓
Traefik Ingress Controller
    ↓
No Host header or doesn't match app1/app2/app3
    ↓
Matches Rule 4 (default)
    ↓
Routes to app-three-service:80
    ↓
Response returned
```

## Traefik Integration

K3s includes Traefik by default:

### Traefik Configuration

- **Deployment**: Runs in `kube-system` namespace
- **Service**: LoadBalancer type (uses host ports)
- **Ports**: 80 (HTTP), 443 (HTTPS)
- **Ingress Class**: `traefik` (default)

### Implicit Ingress Class

This Ingress doesn't specify `ingressClassName`:

```yaml
# Not specified:
# spec:
#   ingressClassName: traefik
```

**Why**: Traefik is the default Ingress Controller in K3s, so it's used automatically.

**If multiple controllers**: Would need to specify:
```yaml
spec:
  ingressClassName: traefik
```

## Service References

The Ingress routes to three services:

| Service | Selector | Replicas | Backend |
|---------|----------|----------|---------|
| `app-one-service` | `app=app-one` | 1 | Nginx with app1 HTML |
| `app-two-service` | `app=app-two` | 3 | Nginx with app2 HTML |
| `app-three-service` | `app=app-three` | 1 | Nginx with app3 HTML |

All services are ClusterIP type on port 80.

## Access Methods

### Option 1: Using Hostnames (Recommended)

Add to `/etc/hosts` on host machine:

```bash
# /etc/hosts
192.168.56.110 app1.com app2.com app3.com
```

Then access:
```bash
curl http://app1.com
curl http://app2.com
curl http://app3.com
```

### Option 2: Using Host Header

Without modifying `/etc/hosts`:

```bash
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl -H "Host: app3.com" http://192.168.56.110
```

### Option 3: Direct IP (Default Route)

```bash
curl http://192.168.56.110
# Returns app3 content (default route)
```

## Deployment

### Apply Ingress

```bash
kubectl apply -f /vagrant_shared/ingress.yaml
```

### Verify Ingress

```bash
kubectl get ingress

# Output:
# NAME           CLASS     HOSTS                      ADDRESS         PORTS   AGE
# apps-ingress   traefik   app1.com,app2.com,app3.com 192.168.56.110  80      5m
```

### Describe Ingress

```bash
kubectl describe ingress apps-ingress
```

**Shows**:
- Rules configuration
- Backend services
- Traefik-specific annotations
- Events

## Load Balancing Demonstration

App2 with 3 replicas demonstrates load balancing:

```bash
# Multiple requests to app2
for i in {1..10}; do
  curl -H "Host: app2.com" http://192.168.56.110
  echo ""
done
```

**What happens**:
1. Ingress routes to `app-two-service`
2. Service load-balances across 3 pods
3. Different pods may handle different requests
4. Default algorithm: Round-robin

## Troubleshooting

### Ingress Not Working

```bash
# Check Ingress exists
kubectl get ingress apps-ingress

# Check Traefik is running
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik

# Check Traefik service
kubectl get svc -n kube-system traefik

# Check Ingress details
kubectl describe ingress apps-ingress
```

### Wrong App Served

```bash
# Verify Host header
curl -v -H "Host: app1.com" http://192.168.56.110

# Check Ingress rules
kubectl get ingress apps-ingress -o yaml

# Check service endpoints
kubectl get endpoints app-one-service
```

### DNS Issues

If `curl http://app1.com` doesn't work:

```bash
# Check /etc/hosts
cat /etc/hosts | grep app1

# Add if missing:
echo "192.168.56.110 app1.com app2.com app3.com" | sudo tee -a /etc/hosts

# Or use Host header:
curl -H "Host: app1.com" http://192.168.56.110
```

### Services Not Found

```bash
# Verify services exist
kubectl get svc

# Should show:
# app-one-service, app-two-service, app-three-service

# Check service details
kubectl describe svc app-one-service
```

## Customization Examples

### Add Another Application

```yaml
- host: app4.com
  http:
    paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: app-four-service
            port:
              number: 80
```

### Path-Based Routing

```yaml
- host: app1.com
  http:
    paths:
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: api-service
            port:
              number: 8080
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port:
              number: 80
```

**Result**:
- `app1.com/api/...` → api-service
- `app1.com/...` → web-service

### Add TLS/HTTPS

```yaml
spec:
  tls:
    - hosts:
        - app1.com
        - app2.com
        - app3.com
      secretName: apps-tls-secret
  rules:
    # ... existing rules
```

Requires creating TLS secret first.

## Best Practices

1. **Use meaningful host names** that reflect app purpose
2. **Always have a default route** for unmatched requests
3. **Document access methods** for users
4. **Use path prefixes** carefully to avoid conflicts
5. **Test all routes** after deployment
6. **Consider TLS** for production use

## Security Considerations

### No Authentication

This Ingress has no authentication:
- Anyone with access to the IP can access apps
- No username/password required
- No API keys

**For production**, add:
- Basic auth annotations
- OAuth2 proxy
- External auth services

### No Rate Limiting

No rate limiting configured:
- Vulnerable to abuse
- No request throttling

**For production**, add Traefik middleware:
```yaml
metadata:
  annotations:
    traefik.ingress.kubernetes.io/ratelimit-average: "100"
```

## Performance Considerations

- **Traefik overhead**: Minimal (reverse proxy)
- **Connection pooling**: Traefik reuses backend connections
- **Load balancing**: Even distribution across pods
- **Caching**: Can add via Traefik middleware

## Related Files

- `manifests/app1/service.yaml` - app-one-service definition
- `manifests/app2/service.yaml` - app-two-service definition
- `manifests/app3/service.yaml` - app-three-service definition
- `scripts/server.sh` - Deploys this Ingress
- `Vagrantfile` - Shares manifests folder

## References

- [Kubernetes Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [Traefik Kubernetes Ingress](https://doc.traefik.io/traefik/providers/kubernetes-ingress/)
- [K3s Networking](https://docs.k3s.io/networking)
- [Ingress Path Types](https://kubernetes.io/docs/concepts/services-networking/ingress/#path-types)

## Testing Checklist

After deploying, test:

```bash
# Test each app via hostname
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl -H "Host: app3.com" http://192.168.56.110

# Test default route
curl http://192.168.56.110

# Verify load balancing (app2)
for i in {1..5}; do curl -H "Host: app2.com" http://192.168.56.110; done

# Check Ingress status
kubectl get ingress apps-ingress
kubectl describe ingress apps-ingress

# Verify Traefik
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik
```

All should return appropriate HTML content without errors.

