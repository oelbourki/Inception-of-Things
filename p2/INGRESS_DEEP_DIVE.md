# Kubernetes Ingress Deep Dive - P2 Project Analysis

## Overview

This document provides a comprehensive analysis of the Kubernetes Ingress implementation in the P2 project, explaining how host-based routing works, the underlying architecture, and demonstrating the complete traffic flow from client request to application response.

## Table of Contents

1. [Ingress Architecture](#ingress-architecture)
2. [Configuration Analysis](#configuration-analysis)
3. [Traffic Flow Deep Dive](#traffic-flow-deep-dive)
4. [Service Discovery and Load Balancing](#service-discovery-and-load-balancing)
5. [Traefik Integration](#traefik-integration)
6. [Practical Demonstrations](#practical-demonstrations)
7. [Troubleshooting Guide](#troubleshooting-guide)
8. [Advanced Concepts](#advanced-concepts)

## Ingress Architecture

### What is Ingress?

Ingress is a Kubernetes resource that provides HTTP and HTTPS routing to services within a cluster. It acts as an entry point for external traffic and provides:

- **Host-based routing**: Different domains route to different services
- **Path-based routing**: Different URL paths route to different services
- **SSL/TLS termination**: HTTPS to HTTP conversion
- **Load balancing**: Distribution of traffic across service endpoints

### P2 Ingress Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Client Request                           │
│  curl -H "Host: app1.com" http://192.168.56.110            │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                Traefik Ingress Controller                   │
│  • Listens on port 80/443                                   │
│  • Reads Ingress rules                                      │
│  • Performs host-based routing                              │
│  • Load balances to service endpoints                       │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                    Kubernetes Service                       │
│  app-one-service:80                                         │
│  • ClusterIP type (internal only)                           │
│  • Selects pods with label app=app-one                      │
│  • Load balances across pod endpoints                       │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                    Application Pod                          │
│  • nginx container                                          │
│  • Serves HTML from ConfigMap                               │
│  • Responds with "You are in app one, congratulations!"     │
└─────────────────────────────────────────────────────────────┘
```

## Configuration Analysis

### Ingress Resource Structure

The `apps-ingress` resource defines four routing rules:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress
spec:
  rules:
    # Rule 1: app1.com → app-one-service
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
    
    # Rule 2: app2.com → app-two-service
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
    
    # Rule 3: app3.com → app-three-service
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
    
    # Rule 4: Default route (no host) → app-three-service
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

### Key Configuration Elements

#### 1. Host-Based Routing

Each rule specifies a `host` field that matches the `Host` header in HTTP requests:

- `app1.com` → Routes to `app-one-service`
- `app2.com` → Routes to `app-two-service`
- `app3.com` → Routes to `app-three-service`
- No host specified → Default route to `app-three-service`

#### 2. Path Configuration

All rules use:
- **Path**: `/` (root path)
- **PathType**: `Prefix` (matches any path starting with `/`)

This means:
- `http://app1.com/` → Matches
- `http://app1.com/any/path` → Matches
- `http://app1.com/api/users` → Matches

#### 3. Service Backend

Each rule specifies a service backend:
- **Service Name**: Must match an existing Kubernetes service
- **Port**: Must match a port exposed by the service

### Current Status Analysis

From your `kubectl describe ingress apps-ingress` output:

```
Name:             apps-ingress
Labels:           <none>
Namespace:        default
Address:          192.168.56.110
Ingress Class:    <none>
Default backend:  <default>
Rules:
  Host        Path  Backends
  ----        ----  --------
  app1.com    
              /   app-one-service:80 (10.42.0.7:80)
  app2.com    
              /   app-two-service:80 (10.42.0.8:80,10.42.0.9:80,10.42.0.10:80)
  app3.com    
              /   app-three-service:80 (10.42.0.11:80)
  *           
              /   app-three-service:80 (10.42.0.11:80)
```

#### Status Breakdown

1. **Address**: `192.168.56.110` - The external IP where Traefik listens
2. **Ingress Class**: `<none>` - Using default Traefik controller
3. **Backend Endpoints**: Shows actual pod IPs behind each service
4. **Load Balancing**: App2 shows 3 endpoints (10.42.0.8, 10.42.0.9, 10.42.0.10)

## Traffic Flow Deep Dive

### Step-by-Step Request Processing

#### 1. Client Request

```bash
curl -H "Host: app1.com" http://192.168.56.110
```

This creates an HTTP request with:
- **Method**: GET
- **Host Header**: `app1.com`
- **URL**: `http://192.168.56.110/`
- **Port**: 80 (default HTTP port)

#### 2. Network Routing

The request travels through the network stack:

```
Client Machine
    ↓ (Network Layer)
192.168.56.110:80
    ↓ (Transport Layer)
TCP Connection Established
    ↓ (Application Layer)
HTTP Request Received by Traefik
```

#### 3. Traefik Processing

Traefik receives the request and performs:

1. **Host Header Extraction**: Reads `Host: app1.com`
2. **Rule Matching**: Searches Ingress rules for matching host
3. **Path Matching**: Verifies path `/` matches rule pattern
4. **Service Resolution**: Resolves `app-one-service:80` to pod endpoints
5. **Load Balancing**: Selects target pod (only one for app1)

#### 4. Service Discovery

Traefik queries Kubernetes API to resolve service endpoints:

```bash
# Equivalent to what Traefik does internally
kubectl get endpoints app-one-service
```

Result:
```
NAME               ENDPOINTS       AGE
app-one-service    10.42.0.7:80    10m
```

#### 5. Pod Communication

Traefik forwards the request to the selected pod:

```
Traefik Pod (kube-system)
    ↓ (Cluster Network)
Pod IP: 10.42.0.7:80
    ↓ (Container Network)
nginx Container Port 80
```

#### 6. Application Response

The nginx container:
1. Receives HTTP request
2. Serves HTML from mounted ConfigMap
3. Returns response: "You are in app one, congratulations!"

#### 7. Response Path

The response follows the reverse path:

```
nginx Container
    ↓
Pod Network Interface
    ↓
Cluster Network
    ↓
Traefik Pod
    ↓
External Network
    ↓
Client Machine
```

### Load Balancing in Action

For App2 (which has 3 replicas), the process includes load balancing:

#### Round-Robin Distribution

```bash
# Multiple requests to app2.com
curl -H "Host: app2.com" http://192.168.56.110  # → Pod 10.42.0.8
curl -H "Host: app2.com" http://192.168.56.110  # → Pod 10.42.0.9
curl -H "Host: app2.com" http://192.168.56.110  # → Pod 10.42.0.10
curl -H "Host: app2.com" http://192.168.56.110  # → Pod 10.42.0.8 (cycle repeats)
```

#### Traefik Load Balancing Algorithm

Traefik uses weighted round-robin by default:
- Each pod gets equal weight (1:1:1)
- Requests distributed evenly across all healthy endpoints
- Health checks ensure only healthy pods receive traffic

## Service Discovery and Load Balancing

### Service Resource Analysis

Each application has a corresponding service:

```yaml
# app-one-service.yaml
apiVersion: v1
kind: Service
metadata:
  name: app-one-service
spec:
  selector:
    app: app-one  # Matches pod labels
  ports:
    - protocol: TCP
      port: 80      # Service port
      targetPort: 80 # Pod port
```

### Service Types and Networking

#### ClusterIP Service

All services use `ClusterIP` type (default):
- **Scope**: Cluster-internal only
- **Access**: Pods within cluster can reach service
- **External Access**: Only through Ingress or NodePort

#### Service Discovery Process

1. **Label Selection**: Service selector matches pod labels
2. **Endpoint Creation**: Kubernetes creates Endpoints resource
3. **DNS Resolution**: Service name resolves to ClusterIP
4. **Load Balancing**: kube-proxy distributes traffic to pod IPs

### Endpoint Management

Kubernetes automatically manages endpoints:

```bash
# View service endpoints
kubectl get endpoints

# Detailed endpoint information
kubectl describe endpoints app-one-service
```

Example output:
```
Name:         app-one-service
Namespace:    default
Labels:       <none>
Annotations:  <none>
Subsets:
  Addresses:          10.42.0.7
  NotReadyAddresses:  <none>
  Ports:
    Name     Port  Protocol
    ----     ----  --------
    <unset>  80    TCP
```

## Traefik Integration

### K3s Traefik Deployment

K3s includes Traefik as the default Ingress controller:

```bash
# Check Traefik pods
kubectl get pods -n kube-system | grep traefik
```

Your output shows:
```
helm-install-traefik-99m85                0/1     Completed   2          11m
helm-install-traefik-crd-mdm84            0/1     Completed   0          11m
svclb-traefik-38d2b820-2gl2z              2/2     Running     0          11m
traefik-c98fdf6fb-krlq4                   1/1     Running     0          11m
```

### Traefik Components Breakdown

#### 1. Helm Installation Jobs
- `helm-install-traefik-99m85`: Installs Traefik chart
- `helm-install-traefik-crd-mdm84`: Installs Traefik CRDs

#### 2. Service Load Balancer
- `svclb-traefik-38d2b820-2gl2z`: Provides external IP binding
- Maps external IP (192.168.56.110) to Traefik service

#### 3. Traefik Controller
- `traefik-c98fdf6fb-krlq4`: Main Traefik pod
- Processes Ingress rules and routes traffic

### Traefik Configuration

Traefik automatically discovers Ingress resources:

```bash
# Check Traefik service
kubectl get svc -n kube-system traefik
```

Expected output:
```
NAME      TYPE           CLUSTER-IP     EXTERNAL-IP     PORT(S)                      AGE
traefik   LoadBalancer   10.43.123.45   192.168.56.110  80:30080/TCP,443:30443/TCP   11m
```

### Traefik Dashboard (Optional)

Enable Traefik dashboard for monitoring:

```yaml
# traefik-dashboard.yaml
apiVersion: traefik.containo.us/v1alpha1
kind: IngressRoute
metadata:
  name: traefik-dashboard
spec:
  entryPoints:
    - web
  routes:
    - match: Host(`traefik.localhost`)
      kind: Rule
      services:
        - name: api@internal
          kind: TraefikService
```

## Practical Demonstrations

### Basic Host-Based Routing Test

```bash
#!/bin/bash
echo "=== Testing Host-Based Routing ==="

echo "1. Testing app1.com:"
curl -s -H "Host: app1.com" http://localhost | grep -o "app.*"

echo "2. Testing app2.com:"
curl -s -H "Host: app2.com" http://localhost | grep -o "app.*"

echo "3. Testing app3.com:"
curl -s -H "Host: app3.com" http://localhost | grep -o "app.*"

echo "4. Testing default route (no Host header):"
curl -s http://localhost | grep -o "app.*"
```

### Load Balancing Demonstration

```bash
#!/bin/bash
echo "=== Load Balancing Test for App2 ==="

for i in {1..10}; do
    echo "Request $i:"
    curl -s -H "Host: app2.com" http://localhost | grep -o "app.*"
    sleep 0.5
done
```

### Advanced Testing with Headers

```bash
#!/bin/bash
echo "=== Advanced Ingress Testing ==="

# Test with custom headers
echo "Testing with custom headers:"
curl -H "Host: app1.com" \
     -H "User-Agent: Ingress-Test" \
     -H "X-Custom-Header: test-value" \
     http://localhost

# Test path variations
echo "Testing path variations:"
curl -H "Host: app1.com" http://localhost/
curl -H "Host: app1.com" http://localhost/api
curl -H "Host: app1.com" http://localhost/any/nested/path
```

### Performance Testing

```bash
#!/bin/bash
echo "=== Performance Testing ==="

# Test response times
echo "Measuring response times:"
for host in app1.com app2.com app3.com; do
    echo "Testing $host:"
    time curl -s -H "Host: $host" http://localhost > /dev/null
done
```

## Troubleshooting Guide

### Common Issues and Solutions

#### 1. Ingress Not Working

**Symptoms**: Requests return 404 or connection refused

**Diagnosis**:
```bash
# Check Ingress status
kubectl get ingress
kubectl describe ingress apps-ingress

# Check Traefik pods
kubectl get pods -n kube-system | grep traefik

# Check Traefik logs
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik
```

**Solutions**:
- Ensure Traefik pods are running
- Verify Ingress rules are correct
- Check service endpoints exist

#### 2. Services Not Accessible

**Symptoms**: Ingress works but services return errors

**Diagnosis**:
```bash
# Check services
kubectl get svc
kubectl describe svc app-one-service

# Check endpoints
kubectl get endpoints

# Check pods
kubectl get pods
kubectl describe pod <pod-name>
```

**Solutions**:
- Verify pod labels match service selectors
- Check pod health and readiness
- Ensure ports are correctly configured

#### 3. DNS Resolution Issues

**Symptoms**: Host headers not matching

**Diagnosis**:
```bash
# Test with explicit Host header
curl -H "Host: app1.com" http://192.168.56.110

# Check if /etc/hosts is needed
cat /etc/hosts | grep app1.com
```

**Solutions**:
- Use `-H "Host: <hostname>"` in curl
- Add entries to /etc/hosts if needed
- Verify Ingress host rules

#### 4. Load Balancing Not Working

**Symptoms**: All requests go to same pod

**Diagnosis**:
```bash
# Check multiple replicas
kubectl get pods -l app=app-two

# Check endpoints
kubectl describe endpoints app-two-service

# Test multiple requests
for i in {1..5}; do
    curl -H "Host: app2.com" http://localhost
done
```

**Solutions**:
- Ensure multiple pod replicas are running
- Check pod health and readiness
- Verify service selector matches all pods

### Debugging Commands

#### Network Debugging

```bash
# Check cluster networking
kubectl get nodes -o wide
kubectl get pods -o wide

# Check service networking
kubectl get svc -o wide
kubectl get endpoints -o wide

# Test internal connectivity
kubectl run test-pod --image=busybox --rm -it -- sh
# Inside pod:
wget -qO- http://app-one-service.default.svc.cluster.local
```

#### Traefik Debugging

```bash
# Check Traefik configuration
kubectl get configmap -n kube-system | grep traefik
kubectl describe configmap traefik -n kube-system

# Check Traefik service
kubectl get svc -n kube-system traefik
kubectl describe svc -n kube-system traefik

# Monitor Traefik logs
kubectl logs -n kube-system -l app.kubernetes.io/name=traefik -f
```

## Advanced Concepts

### Ingress Classes

Modern Kubernetes uses Ingress Classes to specify which controller handles an Ingress:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress
spec:
  ingressClassName: traefik  # Specify Traefik controller
  rules:
    # ... rules
```

### TLS/HTTPS Configuration

Add SSL termination to your Ingress:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress-tls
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

### Path-Based Routing

Extend routing to include path-based rules:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress-advanced
spec:
  rules:
    - host: apps.com
      http:
        paths:
          - path: /app1
            pathType: Prefix
            backend:
              service:
                name: app-one-service
                port:
                  number: 80
          - path: /app2
            pathType: Prefix
            backend:
              service:
                name: app-two-service
                port:
                  number: 80
          - path: /
            pathType: Prefix
            backend:
              service:
                name: app-three-service
                port:
                  number: 80
```

### Annotations and Customization

Add Traefik-specific annotations:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: apps-ingress-annotated
  annotations:
    traefik.ingress.kubernetes.io/router.middlewares: "rate-limit@kubernetescrd"
    traefik.ingress.kubernetes.io/router.priority: "1"
spec:
  rules:
    # ... rules
```

### Monitoring and Observability

#### Prometheus Metrics

Traefik exposes metrics for monitoring:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: traefik-metrics
  namespace: kube-system
spec:
  ports:
    - name: metrics
      port: 8080
      targetPort: 8080
  selector:
    app.kubernetes.io/name: traefik
```

#### Logging Configuration

Configure Traefik logging:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: traefik-config
  namespace: kube-system
data:
  traefik.yaml: |
    log:
      level: DEBUG
    accessLog:
      format: json
```

## Conclusion

The P2 project demonstrates a complete Kubernetes Ingress implementation with:

1. **Host-based routing** using Traefik controller
2. **Service discovery** through Kubernetes services
3. **Load balancing** across multiple pod replicas
4. **Default routing** for unmatched requests
5. **ConfigMap integration** for application content

This setup provides a solid foundation for understanding how external traffic flows through Kubernetes clusters and how Ingress controllers manage routing decisions based on HTTP headers and paths.

The key takeaway is that Ingress provides a declarative way to configure external access to services, with the actual routing logic handled by specialized controllers like Traefik, which integrate deeply with Kubernetes' service discovery and networking primitives.
