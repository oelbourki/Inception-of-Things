# Part 2: K3s + Three Applications + Ingress

This part deploys **three web applications** behind an **Ingress controller** with **host-based routing** and demonstrates **replica management**.

## 🚀 Quick Start

```bash
# Navigate to p2 directory
cd p2

# Start the VM
vagrant up

# SSH into the VM
vagrant ssh yourloginS

# Check application status
kubectl get all -n iot-apps
kubectl get ingress -n iot-apps

# Test applications
curl -H "Host: app1.com" http://192.168.56.110
curl -H "Host: app2.com" http://192.168.56.110
curl http://192.168.56.110  # Should hit default (app3)
```

## 🔧 Configuration

### Machine Configuration
- **Single VM**: `yourloginS` with IP `192.168.56.110`
- **K3s**: Server mode with Ingress controller (Traefik)

### Applications
- **App1**: Host `app1.com` → Single replica
- **App2**: Host `app2.com` → **3 replicas (required)**
- **App3**: Default → Single replica

## 📋 Requirements Met

- [x] Single VM with K3s server mode
- [x] Three web applications deployed
- [x] App2 has exactly 3 replicas
- [x] Ingress routing based on HOST header
- [x] Default routing to app3
- [x] All applications accessible via IP 192.168.56.110

## 🧪 Testing

### Verify Applications
```bash
# Check all resources
kubectl get all -n iot-apps

# Verify app2 has 3 replicas
kubectl get deployment app2 -n iot-apps
kubectl get pods -l app=app2 -n iot-apps
```

### Test Ingress Routing
```bash
# Test app1
curl -H "Host: app1.com" http://192.168.56.110
# Expected: {"app":"app1","message":"Hello from Application 1"}

# Test app2
curl -H "Host: app2.com" http://192.168.56.110
# Expected: {"app":"app2","message":"Hello from Application 2","replicas":"3"}

# Test default (app3)
curl http://192.168.56.110
# Expected: {"app":"app3","message":"Default Application"}
```

### Verify System Status
```bash
# Check K3s system pods
kubectl get all -n kube-system

# Check Ingress controller
kubectl get pods -n kube-system | grep traefik
```

## 🆘 Troubleshooting

### Ingress Not Working
1. Check Traefik is running: `kubectl get pods -n kube-system | grep traefik`
2. Verify IngressClass: `kubectl get ingressclass`
3. Check Ingress status: `kubectl describe ingress -n iot-apps`

### Applications Not Responding
1. Check pod status: `kubectl get pods -n iot-apps`
2. Check service endpoints: `kubectl get endpoints -n iot-apps`
3. Check pod logs: `kubectl logs <pod-name> -n iot-apps`

## 📁 Files

- `Vagrantfile` - Single VM configuration
- `scripts/deploy_applications.sh` - Application deployment automation
- `k8s/deployments/app1.yaml` - App1 deployment and service
- `k8s/deployments/app2.yaml` - App2 deployment (3 replicas) and service
- `k8s/deployments/app3.yaml` - App3 deployment and service
- `k8s/ingress/ingress.yaml` - Ingress configuration for host-based routing

## 🔍 Key Features

- **Host-based routing**: Different applications respond to different HOST headers
- **Replica management**: App2 demonstrates scaling with 3 replicas
- **Default routing**: Any unmatched host goes to app3
- **Lightweight images**: Uses `hashicorp/http-echo` for simple responses
- **Resource limits**: Proper CPU and memory constraints
