# Tekton Setup Guide

This guide will help you set up Tekton from scratch on your Kubernetes cluster.

## Step 1: Install Tekton Pipelines

```bash
# Install the latest release
kubectl apply --filename https://storage.googleapis.com/tekton-releases/pipeline/latest/release.yaml

# Wait for Tekton to be ready
kubectl wait --for=condition=ready pod --all -n tekton-pipelines --timeout=300s

# Verify installation
kubectl get pods -n tekton-pipelines
```

Expected output:
```
NAME                                          READY   STATUS    RESTARTS   AGE
tekton-pipelines-controller-xxxxx             1/1     Running   0          1m
tekton-pipelines-webhook-xxxxx                1/1     Running   0          1m
```

## Step 2: Install Tekton CLI (Optional but Recommended)

### macOS
```bash
brew install tektoncd-cli
```

### Linux
```bash
# AMD64
curl -LO https://github.com/tektoncd/cli/releases/download/v0.32.0/tkn_0.32.0_Linux_x86_64.tar.gz
sudo tar xvzf tkn_0.32.0_Linux_x86_64.tar.gz -C /usr/local/bin/ tkn

# ARM64
curl -LO https://github.com/tektoncd/cli/releases/download/v0.32.0/tkn_0.32.0_Linux_aarch64.tar.gz
sudo tar xvzf tkn_0.32.0_Linux_aarch64.tar.gz -C /usr/local/bin/ tkn
```

### Windows
```powershell
choco install tektoncd-cli
```

Verify installation:
```bash
tkn version
```

## Step 3: Install Tekton Dashboard (Optional)

```bash
# Install dashboard
kubectl apply --filename https://storage.googleapis.com/tekton-releases/dashboard/latest/release.yaml

# Wait for dashboard to be ready
kubectl wait --for=condition=ready pod -l app=tekton-dashboard -n tekton-pipelines --timeout=300s

# Access the dashboard
kubectl port-forward -n tekton-pipelines service/tekton-dashboard 9097:9097
```

Open http://localhost:9097 in your browser.

## Step 4: Install Tekton Triggers (Optional)

Triggers allow you to automatically run pipelines based on events (like Git webhooks).

```bash
# Install Tekton Triggers
kubectl apply --filename https://storage.googleapis.com/tekton-releases/triggers/latest/release.yaml

# Install Interceptors
kubectl apply --filename https://storage.googleapis.com/tekton-releases/triggers/latest/interceptors.yaml

# Verify installation
kubectl get pods -n tekton-pipelines | grep trigger
```

## Step 5: Configure RBAC (Optional)

Create a service account with necessary permissions:

```bash
# Create service account
kubectl create serviceaccount tekton-bot

# Create role binding
kubectl create rolebinding tekton-bot-admin \
  --clusterrole=admin \
  --serviceaccount=default:tekton-bot

# For cluster-wide access
kubectl create clusterrolebinding tekton-bot-cluster-admin \
  --clusterrole=cluster-admin \
  --serviceaccount=default:tekton-bot
```

## Step 6: Install Tasks and Pipelines from This Repository

```bash
# Install tasks
kubectl apply -f tekton/tasks/

# Install pipelines
kubectl apply -f tekton/pipelines/

# Verify
tkn task list
tkn pipeline list
```

## Step 7: Run Your First Pipeline

```bash
# Create a simple pipeline run
kubectl create -f tekton/runs/simple-pipelinerun.yaml

# Watch the logs
tkn pipelinerun logs --last -f
```

## Troubleshooting

### Tekton Pods Not Running

```bash
# Check events
kubectl get events -n tekton-pipelines --sort-by='.lastTimestamp'

# Check pod logs
kubectl logs -n tekton-pipelines -l app=tekton-pipelines-controller
```

### Storage Issues

If you're using a local cluster (minikube, kind), ensure you have a default StorageClass:

```bash
# Check storage classes
kubectl get storageclass

# For minikube
minikube addons enable default-storageclass
minikube addons enable storage-provisioner

# For kind, create a local-path-provisioner
kubectl apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/master/deploy/local-path-storage.yaml
```

### Permission Denied Errors

Add the service account to your PipelineRun:

```yaml
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: my-pipeline-run-
spec:
  serviceAccountName: tekton-bot
  pipelineRef:
    name: ci-cd-pipeline
  # ... rest of spec
```

## Next Steps

1. Customize the tasks and pipelines for your needs
2. Set up Git webhooks with Tekton Triggers
3. Integrate with your CI/CD workflow
4. Explore the [Tekton Hub](https://hub.tekton.dev/) for more tasks and pipelines

## Useful Commands

```bash
# List all Tekton resources
tkn task list
tkn pipeline list
tkn pipelinerun list
tkn taskrun list

# Delete old completed runs
tkn pipelinerun delete --keep 5

# Cancel a running pipeline
tkn pipelinerun cancel <pipelinerun-name>

# Export a task or pipeline
kubectl get task git-clone -o yaml > my-git-clone-task.yaml
```

## References

- [Tekton Documentation](https://tekton.dev/docs/)
- [Tekton Installation Guide](https://tekton.dev/docs/installation/)
- [Tekton CLI Documentation](https://tekton.dev/docs/cli/)
- [Tekton Hub](https://hub.tekton.dev/)
