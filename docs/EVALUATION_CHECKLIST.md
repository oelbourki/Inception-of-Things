# 🎯 Evaluation Checklist: Inception-of-Things Project

This checklist maps directly to the evaluation criteria from the correction page. Use this during your defense to ensure all requirements are met.

## 📋 Preliminary Tests

- [ ] **Defense can only happen if evaluated group is present**
- [ ] **Git repository cloned on group's machine**
- [ ] **Virtual machine of 42 is used** (if required)

## 🔧 General Instructions

- [ ] **All required files are in folders p1, p2, and p3**
- [ ] **Bonus folder present** (optional)
- [ ] **Evaluated group can help verify requirements**

## 🎓 Global Configuration and Explanation

The evaluated group should explain in simple terms:

- [ ] **K3s basic operation** - Lightweight Kubernetes distribution
- [ ] **Vagrant basic operation** - Infrastructure as Code tool
- [ ] **K3d basic operation** - Local Kubernetes development
- [ ] **Continuous Integration and Argo CD** - GitOps deployment

## 🚀 Part 1: K3s and Vagrant (Configuration)

### File Structure
- [ ] **Vagrantfile present in p1 folder**
- [ ] **Vagrantfile content understandable** (similar to subject example)
- [ ] **Two virtual machines defined** in Vagrantfile
- [ ] **Latest stable distribution used** for both VMs
- [ ] **eth1 interface with required IP addresses**:
  - [ ] First machine: 192.168.56.110
  - [ ] Second machine: 192.168.56.111
- [ ] **Machine names include team login**:
  - [ ] First machine: `{login}S` (e.g., `wilS`)
  - [ ] Second machine: `{login}SW` (e.g., `wilSW`)

### Installation
- [ ] **Vagrant provisioning installs K3s server and agent**
- [ ] **Passwordless SSH works for both machines**

## 🧪 Part 1: K3s and Vagrant (Usage)

### SSH Access
- [ ] **Can SSH into both machines using Vagrant**
- [ ] **eth1 interface shows correct IP addresses**:
  - [ ] `ifconfig eth1` or `ip a show eth1` shows expected IPs
- [ ] **Hostnames match requirements**:
  - [ ] First machine: `{login}S`
  - [ ] Second machine: `{login}SW`

### K3s Functionality
- [ ] **Both machines use K3s**
- [ ] **Server and Agent in same cluster**
- [ ] **`kubectl get nodes -o wide` shows two nodes**:
  - [ ] Server node visible
  - [ ] Worker node visible
  - [ ] Both nodes show internal IP addresses

## 🌐 Part 2: K3s and Three Applications (Configuration)

### File Structure
- [ ] **Vagrantfile present in p2 folder**
- [ ] **Vagrantfile content understandable** (similar to Part 1)
- [ ] **Only one virtual machine defined**
- [ ] **Latest stable distribution used**
- [ ] **eth1 interface with IP 192.168.56.110**
- [ ] **Machine name includes login followed by S** (e.g., `wilS`)
- [ ] **Extra files verified and explained** (if present)

## 🧪 Part 2: K3s and Three Applications (Usage)

### SSH Access
- [ ] **Can SSH into virtual machine using Vagrant**
- [ ] **eth1 interface shows IP 192.168.56.110**
- [ ] **Hostname matches requirements** (`{login}S`)

### K3s Functionality
- [ ] **Virtual machine uses K3s**
- [ ] **`kubectl get nodes -o wide` shows controller node with internal IP**

### Application Requirements
- [ ] **`kubectl get all -n kube-system` shows 3 applications**
- [ ] **Second application has 3 replicas** (critical requirement)
- [ ] **Ingress functionality demonstrated** (evaluator must see how it works)

### Host-based Routing
- [ ] **Three applications accessible based on HOST header**:
  - [ ] `app1.com` → displays app1
  - [ ] `app2.com` → displays app2
  - [ ] **Default** → displays app3
- [ ] **Testing methods**:
  - [ ] Using curl with Host header
  - [ ] Using web browser
  - [ ] Changing HOST to see differences

## 🔧 Part 3: K3d and Argo CD (Configuration)

### Infrastructure Setup
- [ ] **Infrastructure started up with evaluated group help**
- [ ] **Configuration files present in p3 folder**
- [ ] **Configuration content explained** (essential for understanding)

### Namespace Requirements
- [ ] **At least 2 namespaces in K3d**:
  - [ ] `argocd` namespace exists
  - [ ] `dev` namespace exists
- [ ] **`kubectl get ns` shows required namespaces**

### Pod Requirements
- [ ] **At least 1 pod in dev namespace**
- [ ] **`kubectl get pods -n dev` shows application pod**

### Understanding
- [ ] **Group understands differences between namespace and pod**
- [ ] **All required services running** (with evaluated group help)

### Argo CD Installation
- [ ] **Argo CD installed and configured**
- [ ] **Accessible in web browser**
- [ ] **Login and password provided by evaluated group**

### Repository Requirements
- [ ] **GitHub repository name includes team member login**:
  - [ ] Examples: `wil_config`, `wil-ception`
- [ ] **Docker image used in GitHub repository**:
  - [ ] Either Wil's application (`wil42/playground`)
  - [ ] Or custom application with Dockerhub repository
- [ ] **If custom application**:
  - [ ] Login in Dockerhub repository name
  - [ ] Two required tags: `v1` and `v2`

## 🧪 Part 3: K3d and Argo CD (Usage)

### Argo CD Understanding
- [ ] **Group can explain how Argo CD basically works**
- [ ] **Can navigate through application** (with evaluated group help)
- [ ] **No confusion in explanations** (evaluation stops if unclear)

### Application Access
- [ ] **v1 application accessible from machine**
- [ ] **`curl http://localhost:8888/` works**
- [ ] **Dockerhub usage verified** (critical - evaluation stops if unclear)

### Version Update Process
- [ ] **Can update application with evaluated group help**
- [ ] **Uses GitHub configuration file that Argo CD relies on**
- [ ] **Can commit and push modifications**
- [ ] **Automatically triggers application update**
- [ ] **Group understands whole process**

### Synchronization
- [ ] **If auto-sync didn't happen, can manually sync in Argo CD**
- [ ] **Application successfully synchronized**
- [ ] **Version change verified** (v1 → v2)

## 🏆 Bonus: GitLab Integration

### Prerequisites
- [ ] **Mandatory part entirely and perfectly done**
- [ ] **Error management handles unexpected usage**
- [ ] **All mandatory points passed during defense**

### GitLab Configuration
- [ ] **Configuration files in bonus folder**
- [ ] **Each configuration explained**

### GitLab Functionality
- [ ] **GitLab functions correctly and properly implemented**
- [ ] **Can create new repository with evaluated group help**
- [ ] **Can add code to repository**
- [ ] **Operation successful on GitLab**

### Integration Testing
- [ ] **Part 3 operations still function correctly**
- [ ] **Argo CD uses local GitLab repository**
- [ ] **Operations work with two versions of chosen application**
- [ ] **Synchronization and version change completed without errors**

## 🚨 Critical Failure Points

**Evaluation stops immediately if:**

1. **Part 1**: Machine names don't include login with S/SW suffixes
2. **Part 2**: Second application doesn't have exactly 3 replicas
3. **Part 3**: Group can't explain Argo CD process clearly
4. **Part 3**: Dockerhub usage unclear or not verified
5. **Any part**: Configuration doesn't work as expected

## 📝 Defense Preparation

### Before Defense
- [ ] **All VMs tested and working**
- [ ] **All applications deployed and accessible**
- [ ] **Argo CD functional and tested**
- [ ] **GitHub repository ready with correct structure**
- [ ] **Bonus part tested** (if attempting)

### During Defense
- [ ] **Have all commands ready**
- [ ] **Know expected outputs**
- [ ] **Can explain each step clearly**
- [ ] **Have troubleshooting steps ready**
- [ ] **Can demonstrate live functionality**

### Key Commands to Know
```bash
# Part 1
kubectl get nodes -o wide
ip a show eth1
hostname

# Part 2
kubectl get all -n iot-apps
kubectl get deployment app2 -n iot-apps
curl -H "Host: app1.com" http://192.168.56.110

# Part 3
kubectl get ns
kubectl get pods -n dev
curl http://localhost:8888/
```

## 🎯 Success Criteria

- [ ] **All mandatory parts work flawlessly**
- [ ] **Group can explain all concepts clearly**
- [ ] **All functionality demonstrated successfully**
- [ ] **No critical failures during evaluation**
- [ ] **Bonus part functional** (if attempted)

**Remember: The bonus part is ONLY evaluated if ALL mandatory parts are flawless!**
