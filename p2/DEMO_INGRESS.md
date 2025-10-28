# How to Demonstrate Your Ingress Works

This guide shows how to prove that your Kubernetes Ingress is functioning correctly and routing traffic based on hostnames.

## Prerequisites

1. Ensure your cluster is running: `make up` or `vagrant ssh oel-bour-S`
2. SSH into the server VM: `make ssh-server` or `vagrant ssh oel-bour-S`

## Step 1: Verify Ingress Status

First, check that your Ingress resource exists and has an address:

```bash
kubectl get ingress
```

Expected output:
```
NAME           CLASS   HOSTS                          ADDRESS   PORTS   AGE
apps-ingress   nginx   app1.com,app2.com,app3.com             80      5m
```

You can also describe it to see all the rules:

```bash
kubectl describe ingress apps-ingress
```

## Step 2: Test Host-Based Routing

Since your Ingress routes based on hostnames, you need to use the `Host` header in curl requests. The key command is:

```bash
# Test App1 routing
curl -H "Host: app1.com" http://localhost
# or from host machine:
curl -H "Host: app1.com" http://192.168.56.110

# Test App2 routing
curl -H "Host: app2.com" http://localhost
# or from host machine:
curl -H "Host: app2.com" http://192.168.56.110

# Test App3 routing
curl -H "Host: app3.com" http://localhost
# or from host machine:
curl -H "Host: app3.com" http://192.168.56.110

# Test default route (no Host header)
curl http://localhost
# This should route to app3 as the default
```

### Expected Results

- App1 request should return: "You are in app one, congratulations!"
- App2 request should return: "You are in app two, congratulations!"
- App3 request should return: "You are in app three, congratulations!"
- Default (no Host header) should return: "You are in app three, congratulations!" (falls back to app3)

## Step 3: Comprehensive Demonstration Script

Here's a script that demonstrates all routing rules:

```bash
#!/bin/bash
echo "=== Testing Ingress Routing ==="
echo ""
echo "Testing app1.com routing:"
curl -s -H "Host: app1.com" http://localhost | grep -o "app.*" || echo "Failed"
echo ""
echo "Testing app2.com routing:"
curl -s -H "Host: app2.com" http://localhost | grep -o "app.*" || echo "Failed"
echo ""
echo "Testing app3.com routing:"
curl -s -H "Host: app3.com" http://localhost | grep -o "app.*" || echo "Failed"
echo ""
echo "Testing default route (no Host header):"
curl -s http://localhost | grep -o "app.*" || echo "Failed"
```

## Step 4: Show Ingress Configuration

To show HOW your Ingress works, display its configuration:

```bash
kubectl get ingress apps-ingress -o yaml
```

Or in a more readable format:

```bash
kubectl describe ingress apps-ingress
```

This will show:
- All host-based routing rules
- Service backends for each host
- Default backend configuration

## Step 5: Verify Service Connectivity

Test that services are accessible through the Ingress:

```bash
# Check all services are running
kubectl get svc

# Verify pods are running
kubectl get pods

# Check Traefik (the Ingress controller) is running
kubectl get pods -n kube-system | grep traefik
```

## The Key Command

The command that proves your Ingress works is:

```bash
curl -H "Host: app1.com" http://localhost && \
curl -H "Host: app2.com" http://localhost && \
curl -H "Host: app3.com" http://localhost
```

This demonstrates:
1. Hostname-based routing (the -H flag sets the Host header)
2. Different hostnames route to different services
3. The Ingress controller (Traefik in K3s) is processing and routing requests

## Alternative: Using /etc/hosts

You can also configure your host machine's /etc/hosts file:

```bash
# On host machine, add to /etc/hosts:
sudo sh -c 'echo "192.168.56.110 app1.com app2.com app3.com" >> /etc/hosts'
```

Then test with normal curl:

```bash
curl http://app1.com
curl http://app2.com
curl http://app3.com
```

## Summary

To demonstrate your Ingress works, you must:

1. **Show** that the Ingress resource exists and is configured
2. **Test** that different hostnames route to different applications
3. **Prove** that the Host header determines which service receives the request

The key technical detail is using the `-H "Host: <hostname>"` flag in curl to simulate different domain names routing to different services, proving that the Ingress controller is performing host-based virtual hosting.

