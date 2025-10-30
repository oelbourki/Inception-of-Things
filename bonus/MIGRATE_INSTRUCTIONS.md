# Repository Migration Instructions

## Quick Steps

### 1. Create Repository in GitLab UI

1. **Open GitLab**: http://localhost:8080
2. **Login**: 
   - Username: `root`
   - Password: Run `make gitlab-info` to get it
3. **Create Project**:
   - Click **"New project"** or **"+"** → **"New project"**
   - **Project name**: `wil-playground-argocd`
   - **Owner**: `root`
   - **Visibility**: **Public** ⚠️ (Important for ArgoCD!)
   - **Initialize repository with README**: ❌ **NO** (uncheck this!)
   - Click **"Create project"**

### 2. Run Migration

```bash
make migrate-repo
```

The script will:
- Clone from GitHub
- Copy manifests
- Push to GitLab
- Update ArgoCD

## Why Manual Creation?

The GitLab API requires authentication tokens that are complex to set up automatically. Manual creation:
- ✅ Is more reliable
- ✅ Allows you to verify settings (especially **Public** visibility)
- ✅ Matches bonus requirement: "create a new repository with the help of the evaluated group"

## Troubleshooting

### "Repository does not exist" Error
- Make sure you created it in GitLab UI
- Verify name is exactly: `wil-playground-argocd`
- Check visibility is **Public**

### "Failed to clone from GitLab" Error
- Ensure port-forward is running: `make gitlab-port-forward`
- Check repository name matches exactly
- Verify repository exists in GitLab UI

ained
