# service.yaml Documentation

## Purpose

The `service.yaml` files define Kubernetes Service resources that expose applications and provide stable networking endpoints. Each of the three applications has its own Service that routes traffic to its pods.

## Overview

Services in P2:
- **app-one-service**: Exposes App1 (1 pod)
- **app-two-service**: Exposes App2 (3 pods, load-balanced)
- **app-three-service**: Exposes App3 (1 pod)

All services use ClusterIP type and port 80.

## Example: App1 Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: app-one-service
spec:
  selector:
    app: app-one
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

## Breakdown

### API Version and Kind

```yaml
apiVersion: v1
kind: Service
```

- **API Version**: `v1` (core Kubernetes API)
- **Kind**: Service (network abstraction)

### Metadata

```yaml
metadata:
  name: app-one-service
```

- **Name**: `app-one-service`
- Unique identifier in the namespace
- Used by Ingress to route traffic
- DNS name: `app-one-service.default.svc.cluster.local`

### Selector

```yaml
spec:
  selector:
    app: app-one
```

**Purpose**: Select pods to route traffic to

**How it works**:
- Matches pods with label `app: app-one`
- Automatically discovers matching pods
- Updates endpoints as pods are created/deleted
- Must match Deployment's `template.metadata.labels`

**Relationship**:
```
Deployment → Pods with label app: app-one
                ↓
Service selector: app: app-one → Routes to these pods
```

### Ports Configuration

```yaml
spec:
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

**Protocol**: TCP
- Standard HTTP protocol
- Also supports UDP, SCTP

**Port**: 80
- Port exposed by the Service
- Clients connect to this port
- Internal cluster port

**Target Port**: 80
- Port on the pod/container
- Where traffic is forwarded
- Matches `containerPort` in Deployment

**Flow**:
```
Ingress → Service:80 → Pod:80 → Container:80 → Nginx
```

## Service Type

```yaml
# Default type (ClusterIP), not explicitly specified
spec:
  type: ClusterIP  # Implicit
```

**ClusterIP**: Internal cluster IP
- Only accessible within cluster
- Stable IP address
- Default service type
- Not accessible from outside cluster

**Why ClusterIP?**
- Applications don't need external access
- Ingress provides external routing
- More secure (internal only)
- Simpler configuration

**Other types** (not used in P2):
- **NodePort**: Exposes on each node's IP
- **LoadBalancer**: Cloud load balancer
- **ExternalName**: DNS CNAME

## Service Variants

### App1 Service

```yaml
metadata:
  name: app-one-service
spec:
  selector:
    app: app-one
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

**Routes to**: 1 pod (app-one-deployment)

### App2 Service

```yaml
metadata:
  name: app-two-service
spec:
  selector:
    app: app-two
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

**Routes to**: 3 pods (app-two-deployment)
**Load balancing**: Automatically distributes across all 3 pods

### App3 Service

```yaml
metadata:
  name: app-three-service
spec:
  selector:
    app: app-three
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
```

**Routes to**: 1 pod (app-three-deployment)
**Special**: Default backend in Ingress

## Traffic Flow

### Complete Request Path

```
User Browser
    ↓
http://app1.com
    ↓
Traefik Ingress Controller (192.168.56.110:80)
    ↓
Checks Ingress rules (Host: app1.com)
    ↓
Routes to app-one-service:80
    ↓
Service ClusterIP (e.g., 10.43.123.45:80)
    ↓
Service selects pod (label: app=app-one)
    ↓
Pod IP (e.g., 10.42.0.5:80)
    ↓
Container (nginx:80)
    ↓
Nginx serves /usr/share/nginx/html/index.html
    ↓
Response back through same path
```

### Load Balancing (App2)

```
Request → app-two-service:80
    ↓
Service has 3 endpoints:
    ├─→ Pod1 (10.42.0.6:80)
    ├─→ Pod2 (10.42.0.7:80)
    └─→ Pod3 (10.42.0.8:80)
    ↓
Selects one pod (round-robin or random)
    ↓
Forwards request to selected pod
```

**Algorithm**: Round-robin by default (can be configured)

## Service Discovery

### DNS Resolution

Services are automatically registered in cluster DNS:

```bash
# Full DNS name
app-one-service.default.svc.cluster.local

# Short forms (within same namespace)
app-one-service.default
app-one-service

# From within a pod:
curl http://app-one-service
curl http://app-one-service.default
curl http://app-one-service.default.svc.cluster.local
```

All resolve to the ClusterIP.

### Environment Variables

Kubernetes injects service details as environment variables:

```bash
APP_ONE_SERVICE_SERVICE_HOST=10.43.123.45
APP_ONE_SERVICE_SERVICE_PORT=80
APP_ONE_SERVICE_PORT=tcp://10.43.123.45:80
APP_ONE_SERVICE_PORT_80_TCP=tcp://10.43.123.45:80
APP_ONE_SERVICE_PORT_80_TCP_PROTO=tcp
APP_ONE_SERVICE_PORT_80_TCP_PORT=80
APP_ONE_SERVICE_PORT_80_TCP_ADDR=10.43.123.45
```

**Note**: Only injected for services that exist before pod creation.

## Endpoints

### What Are Endpoints?

Endpoints are the actual pod IPs that the Service routes to:

```bash
kubectl get endpoints app-one-service

# Output:
# NAME              ENDPOINTS         AGE
# app-one-service   10.42.0.5:80      5m
```

### Multiple Endpoints (App2)

```bash
kubectl get endpoints app-two-service

# Output:
# NAME              ENDPOINTS                           AGE
# app-two-service   10.42.0.6:80,10.42.0.7:80,10.42.0.8:80   5m
```

Three endpoints = three pods.

### Endpoint Management

- **Automatically managed** by Kubernetes
- Updated when pods start/stop
- Service routes only to ready endpoints
- Unhealthy pods removed from endpoints

## Deployment and Verification

### Apply Service

```bash
kubectl apply -f /vagrant_shared/app1/service.yaml
```

### Check Service

```bash
kubectl get svc app-one-service

# Output:
# NAME              TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
# app-one-service   ClusterIP   10.43.123.45   <none>        80/TCP    5m
```

**Fields**:
- **TYPE**: ClusterIP (internal only)
- **CLUSTER-IP**: Stable internal IP
- **EXTERNAL-IP**: None (ClusterIP doesn't have external)
- **PORT(S)**: 80/TCP (service port)

### Describe Service

```bash
kubectl describe svc app-one-service
```

**Shows**:
- ClusterIP
- Ports
- Selector
- Endpoints (pod IPs)
- Session affinity
- Events

### Test Service Internally

```bash
# From within cluster (any pod):
kubectl run test --rm -it --image=busybox -- sh

# Inside test pod:
wget -qO- http://app-one-service
# Should return app1 HTML
```

### Test via Port Forward

```bash
# Forward local port to service
kubectl port-forward svc/app-one-service 8080:80

# In another terminal:
curl http://localhost:8080
# Should return app1 HTML
```

## Session Affinity

By default, no session affinity (stateless):

```yaml
# Not specified, defaults to None
spec:
  sessionAffinity: None
```

**None**: Each request can go to any pod

**To enable sticky sessions**:
```yaml
spec:
  sessionAffinity: ClientIP
  sessionAffinityConfig:
    clientIP:
      timeoutSeconds: 10800  # 3 hours
```

This routes requests from the same client IP to the same pod.

## Health Checks

Services automatically handle pod health:
- Only routes to ready pods
- Removes failing pods from endpoints
- Re-adds pods when they become ready

**Pod readiness** determined by:
- Readiness probe (if configured)
- Container status

## Troubleshooting

### Service Not Routing

```bash
# Check service exists
kubectl get svc app-one-service

# Check selector matches pods
kubectl get pods -l app=app-one

# Check endpoints exist
kubectl get endpoints app-one-service

# If no endpoints:
# 1. Verify pod labels match selector
# 2. Verify pods are ready
# 3. Check targetPort matches containerPort
```

### Wrong Pods Receiving Traffic

```bash
# Verify selector
kubectl get svc app-one-service -o yaml | grep -A2 selector

# Check which pods match
kubectl get pods -l app=app-one

# Should only show app-one pods
```

### Connection Refused

```bash
# Check targetPort matches container
kubectl describe deployment app-one-deployment | grep -A5 Ports

# Should show: 80/TCP

# Test pod directly
kubectl get pods -l app=app-one -o wide
# Note pod IP
curl http://<pod-ip>:80
```

## Load Balancing Verification

For App2 with 3 replicas:

```bash
# Check all 3 endpoints
kubectl get endpoints app-two-service

# Make multiple requests
for i in {1..10}; do
  kubectl run test-$i --rm -it --image=busybox --restart=Never -- \
    wget -qO- http://app-two-service
done

# Check each pod's logs to see if they received requests
kubectl logs -l app=app-two
```

## Best Practices

1. **Use meaningful names** that reflect the application
2. **Match selectors carefully** to avoid routing issues
3. **Use labels consistently** across Deployments and Services
4. **Specify targetPort explicitly** even if it matches port
5. **Document port usage** for team understanding
6. **Use health checks** in applications for proper endpoint management

## Advanced Configurations

### Multiple Ports

```yaml
spec:
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 8080
    - name: metrics
      protocol: TCP
      port: 9090
      targetPort: 9090
```

### Named Target Ports

```yaml
# In Deployment:
spec:
  containers:
    - ports:
        - name: http-port
          containerPort: 80

# In Service:
spec:
  ports:
    - port: 80
      targetPort: http-port
```

Benefits: Change container port without updating Service.

### Headless Service

```yaml
spec:
  clusterIP: None  # Headless
  selector:
    app: app-one
```

Returns pod IPs directly instead of load balancing (for StatefulSets).

## Security Considerations

### Internal Only

ClusterIP services are:
- Not accessible from outside cluster
- Protected by network policies (if configured)
- Only accessible via Ingress

**No authentication** at service level:
- Anyone in cluster can access
- Use NetworkPolicies to restrict

### Service Account

Services run with default service account permissions.

For production, create dedicated ServiceAccounts with minimal permissions.

## Performance Considerations

- **Minimal overhead**: Services are implemented in kernel (iptables/IPVS)
- **Fast routing**: Direct pod-to-pod communication after first lookup
- **Connection pooling**: Keeps connections open for performance
- **Load balancing**: Even distribution of traffic

## Related Files

- `manifests/app1/deployment.yaml` - Creates pods this Service routes to
- `manifests/ingress.yaml` - Routes external traffic to this Service
- `scripts/server.sh` - Applies this Service

## References

- [Kubernetes Services](https://kubernetes.io/docs/concepts/services-networking/service/)
- [Service Types](https://kubernetes.io/docs/concepts/services-networking/service/#publishing-services-service-types)
- [DNS for Services](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
- [Service Load Balancing](https://kubernetes.io/docs/concepts/services-networking/service/#virtual-ips-and-service-proxies)

## Testing Checklist

After deploying:

```bash
# Check service exists
kubectl get svc app-one-service

# Verify ClusterIP assigned
kubectl get svc app-one-service -o jsonpath='{.spec.clusterIP}'

# Check endpoints exist
kubectl get endpoints app-one-service

# Test DNS resolution (from within cluster)
kubectl run test --rm -it --image=busybox -- nslookup app-one-service

# Test HTTP (from within cluster)
kubectl run test --rm -it --image=busybox -- wget -qO- http://app-one-service

# Test via port-forward (from host)
kubectl port-forward svc/app-one-service 8080:80 &
curl http://localhost:8080

# Test via Ingress (end-to-end)
curl -H "Host: app1.com" http://192.168.56.110
```

All should work without errors.

