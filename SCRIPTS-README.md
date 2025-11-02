# Tekton Automation Scripts

This directory contains helpful scripts to automate Tekton setup and management.

## 📋 Quick Reference

| Script | Purpose | Usage |
|--------|---------|-------|
| `setup-ci.sh` | Complete CI/CD setup | `./setup-ci.sh` |
| `test-pipeline.sh` | Test the pipeline | `./test-pipeline.sh` |
| `start-dashboard.sh` | Open Tekton Dashboard | `./start-dashboard.sh` |
| `expose-eventlistener.sh` | Expose webhook listener | `./expose-eventlistener.sh` |
| `cleanup.sh` | Clean up resources | `./cleanup.sh` |

## 🚀 Getting Started (Quick Path)

### 1. Complete Setup (One Command)

```bash
# Run the full setup script
./setup-ci.sh
```

This script will:
- ✅ Check prerequisites (kubectl, openssl)
- ✅ Install Tekton Pipelines
- ✅ Install Tekton Triggers
- ✅ Install Tekton Dashboard
- ✅ Install all Tasks and Pipeline
- ✅ Generate webhook secret
- ✅ Configure RBAC
- ✅ Set up EventListener
- ✅ Provide next steps

**Time:** ~5-10 minutes

### 2. Test the Pipeline

```bash
# Run a test pipeline
./test-pipeline.sh
```

Optional parameters:
```bash
./test-pipeline.sh <repo-url> <revision> <image-name>

# Example:
./test-pipeline.sh https://github.com/myorg/myapp main docker.io/myorg/myapp
```

### 3. Access the Dashboard

```bash
# Start the dashboard
./start-dashboard.sh
```

Then open: **http://localhost:9097**

### 4. Set Up Continuous Integration

```bash
# Expose EventListener for GitHub webhooks
./expose-eventlistener.sh
```

Choose from:
1. Port Forward + ngrok (recommended for local)
2. Port Forward only
3. NodePort (for Minikube)

## 📖 Detailed Script Documentation

### setup-ci.sh

**Complete CI/CD Setup Script**

Automates the entire Tekton setup process from scratch.

```bash
./setup-ci.sh
```

**What it does:**
1. Checks prerequisites (kubectl, openssl, cluster connectivity)
2. Installs Tekton Pipelines (if not present)
3. Installs Tekton Triggers and Interceptors
4. Installs Tekton Dashboard
5. Applies all Tasks and Pipeline definitions
6. Generates secure webhook secret token
7. Creates RBAC resources
8. Deploys EventListener for GitHub webhooks
9. Displays configuration summary

**Output:**
- Installation status for each component
- Webhook secret token (save this!)
- EventListener URL (if using Minikube)
- Next steps for GitHub webhook configuration

**Prerequisites:**
- kubectl installed and configured
- openssl installed
- Kubernetes cluster running

**Safe to run multiple times:** Yes (skips already-installed components)

---

### test-pipeline.sh

**Pipeline Testing Script**

Runs a test pipeline and helps you monitor it.

```bash
# Default (uses current repository)
./test-pipeline.sh

# Custom repository
./test-pipeline.sh https://github.com/myorg/myapp main ttl.sh/myapp
```

**Parameters:**
1. Repository URL (default: https://github.com/lucdrt/test)
2. Git revision (default: claude/create-tekton-example-011CUj17h1L3c5kTu1NmYRpk)
3. Image name (default: ttl.sh/tekton-test-TIMESTAMP)

**What it does:**
1. Creates a PipelineRun with specified parameters
2. Shows PipelineRun status
3. Lists running pods
4. Optionally follows logs in real-time
5. Provides useful kubectl commands

**Interactive:**
- Asks if you want to follow logs
- Shows watch mode for pipeline status

**Use cases:**
- Test pipeline configuration
- Verify tasks are working
- Debug pipeline issues
- Learn Tekton workflow

---

### start-dashboard.sh

**Tekton Dashboard Launcher**

Simple script to access the Tekton web UI.

```bash
./start-dashboard.sh
```

**What it does:**
1. Checks if dashboard is installed
2. Installs dashboard if needed
3. Port-forwards to localhost:9097
4. Opens access to web UI

**Access:** http://localhost:9097

**Dashboard Features:**
- View all pipelines and tasks
- Monitor pipeline runs in real-time
- View logs for each step
- See pipeline visualization
- Browse resources

**Keep running:** Leave terminal open while using dashboard

---

### expose-eventlistener.sh

**EventListener Exposure Script**

Helps you expose the EventListener for GitHub webhooks.

```bash
./expose-eventlistener.sh
```

**Options:**

**1. Port Forward + ngrok (Recommended for Local)**
- Port-forwards to localhost:8080
- Uses ngrok to create public HTTPS URL
- Best for local development
- Requires ngrok installation

**2. Port Forward Only**
- Exposes on localhost:8080 only
- Good for local testing
- Not accessible from GitHub

**3. NodePort (For Minikube)**
- Exposes service via NodePort
- Gets Minikube service URL
- Good for Minikube clusters

**What you get:**
- Public URL for GitHub webhook
- Instructions for GitHub configuration
- Webhook secret retrieval command

**Prerequisites:**
- EventListener must be installed (run setup-ci.sh first)
- For ngrok option: ngrok installed and authenticated

---

### cleanup.sh

**Resource Cleanup Script**

Interactive script to clean up Tekton resources.

```bash
./cleanup.sh
```

**Options:**

**1. Clean up old runs only (Recommended)**
- Deletes failed PipelineRuns
- Optionally deletes completed PipelineRuns
- Removes orphaned pods
- Keeps pipeline and task definitions

**2. Clean up all Tekton resources**
- Removes all PipelineRuns and TaskRuns
- Removes all Pipelines and Tasks
- Removes all Triggers
- Keeps Tekton installation

**3. Uninstall Tekton completely**
- Removes all resources
- Uninstalls Tekton Pipelines
- Uninstalls Tekton Triggers
- Uninstalls Tekton Dashboard
- Complete removal

**Safety:**
- Requires confirmation for destructive operations
- Shows what will be deleted
- Displays final status

**Use cases:**
- Free up cluster resources
- Clean up failed runs
- Reset to fresh state
- Complete uninstall

## 🔧 Common Workflows

### First Time Setup

```bash
# 1. Complete setup
./setup-ci.sh

# 2. Test the pipeline
./test-pipeline.sh

# 3. Open dashboard
./start-dashboard.sh  # In terminal 1

# 4. Set up webhooks
./expose-eventlistener.sh  # In terminal 2
```

### Daily Development

```bash
# View pipeline runs
./start-dashboard.sh

# Test changes
./test-pipeline.sh

# Clean up old runs
./cleanup.sh  # Option 1
```

### Troubleshooting

```bash
# Check current status
kubectl get pipelines
kubectl get tasks
kubectl get pipelineruns

# View logs
kubectl get pods
kubectl logs -f <pod-name>

# Reset and try again
./cleanup.sh  # Option 2
./setup-ci.sh
./test-pipeline.sh
```

## 📚 Additional Resources

- **Main README:** `README.md` - Complete project documentation
- **Setup Guide:** `tekton/SETUP.md` - Manual setup instructions
- **Triggers Guide:** `tekton/TRIGGERS-SETUP.md` - Webhook configuration details

## 🐛 Troubleshooting

### "kubectl: command not found"

Install kubectl:
```bash
# macOS
brew install kubectl

# Linux
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

### "Cannot connect to Kubernetes cluster"

Start your cluster:
```bash
# Minikube
minikube start

# Kind
kind create cluster

# Docker Desktop
# Enable Kubernetes in Docker Desktop settings
```

### Scripts fail with permission errors

Make scripts executable:
```bash
chmod +x *.sh
```

### Pipeline runs fail immediately

Check Tekton installation:
```bash
kubectl get pods -n tekton-pipelines
```

All pods should show "Running" status.

### EventListener webhook returns 403/401

Verify webhook secret matches:
```bash
# Get secret from cluster
kubectl get secret github-webhook-secret -o jsonpath='{.data.secretToken}' | base64 -d

# Compare with GitHub webhook configuration
```

## 💡 Tips

1. **Keep terminal open:** Port-forward scripts need to keep running
2. **Use tmux/screen:** Manage multiple terminals easily
3. **Check logs:** Dashboard is great for debugging
4. **Clean regularly:** Run cleanup.sh to free resources
5. **Save secrets:** Note webhook secret token for GitHub

## 🤝 Contributing

Found a bug or have an improvement? The scripts are designed to be modified for your needs!

## 📄 License

MIT License - Use freely!
