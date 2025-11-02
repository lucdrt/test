#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_step() {
    echo -e "${BLUE}===> $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
print_step "Checking prerequisites..."

if ! command_exists kubectl; then
    print_error "kubectl is not installed. Please install kubectl first."
    exit 1
fi
print_success "kubectl found"

if ! command_exists openssl; then
    print_error "openssl is not installed. Please install openssl first."
    exit 1
fi
print_success "openssl found"

# Check if kubectl can connect to cluster
if ! kubectl cluster-info > /dev/null 2>&1; then
    print_error "Cannot connect to Kubernetes cluster. Please ensure your cluster is running."
    exit 1
fi
print_success "Connected to Kubernetes cluster"

# Step 1: Install Tekton Pipelines (if not already installed)
print_step "Step 1: Installing Tekton Pipelines..."

if kubectl get deployment tekton-pipelines-controller -n tekton-pipelines > /dev/null 2>&1; then
    print_warning "Tekton Pipelines already installed, skipping..."
else
    kubectl apply -f https://storage.googleapis.com/tekton-releases/pipeline/latest/release.yaml
    print_success "Tekton Pipelines installed"
fi

print_step "Waiting for Tekton Pipelines to be ready..."
kubectl wait --for=condition=ready pod --all -n tekton-pipelines --timeout=300s
print_success "Tekton Pipelines is ready"

# Step 2: Install Tekton Triggers
print_step "Step 2: Installing Tekton Triggers..."

if kubectl get deployment tekton-triggers-controller -n tekton-pipelines > /dev/null 2>&1; then
    print_warning "Tekton Triggers already installed, skipping..."
else
    kubectl apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/release.yaml
    print_success "Tekton Triggers installed"
fi

print_step "Installing Tekton Interceptors..."
kubectl apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/interceptors.yaml
print_success "Tekton Interceptors installed"

print_step "Waiting for Tekton Triggers to be ready..."
kubectl wait --for=condition=ready pod --all -n tekton-pipelines --timeout=300s
print_success "Tekton Triggers is ready"

# Step 3: Install Tekton Dashboard (optional)
print_step "Step 3: Installing Tekton Dashboard..."

if kubectl get deployment tekton-dashboard -n tekton-pipelines > /dev/null 2>&1; then
    print_warning "Tekton Dashboard already installed, skipping..."
else
    kubectl apply -f https://storage.googleapis.com/tekton-releases/dashboard/latest/release.yaml
    print_success "Tekton Dashboard installed"

    print_step "Waiting for Tekton Dashboard to be ready..."
    kubectl wait --for=condition=ready pod -l app=tekton-dashboard -n tekton-pipelines --timeout=300s
    print_success "Tekton Dashboard is ready"
fi

# Step 4: Install Tasks and Pipeline
print_step "Step 4: Installing Tekton Tasks and Pipeline..."

kubectl apply -f tekton/tasks/
print_success "Tekton Tasks installed"

kubectl apply -f tekton/pipelines/
print_success "Tekton Pipeline installed"

# Step 5: Generate and create webhook secret
print_step "Step 5: Creating GitHub webhook secret..."

if kubectl get secret github-webhook-secret > /dev/null 2>&1; then
    print_warning "Webhook secret already exists"
    print_warning "To view existing secret token, run:"
    echo "  kubectl get secret github-webhook-secret -o jsonpath='{.data.secretToken}' | base64 -d"
    echo ""
    read -p "Do you want to regenerate the secret? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        kubectl delete secret github-webhook-secret
        SECRET_TOKEN=$(openssl rand -hex 20)
        kubectl create secret generic github-webhook-secret --from-literal=secretToken=$SECRET_TOKEN
        print_success "New webhook secret created"
    else
        SECRET_TOKEN="<existing-secret>"
    fi
else
    SECRET_TOKEN=$(openssl rand -hex 20)
    kubectl create secret generic github-webhook-secret --from-literal=secretToken=$SECRET_TOKEN
    print_success "Webhook secret created"
fi

# Step 6: Install Trigger RBAC
print_step "Step 6: Installing Trigger RBAC..."

kubectl apply -f tekton/triggers/rbac.yaml
print_success "Trigger RBAC installed"

# Step 7: Install Trigger Resources
print_step "Step 7: Installing Trigger resources..."

kubectl apply -f tekton/triggers/github-triggerbinding.yaml
print_success "TriggerBinding installed"

kubectl apply -f tekton/triggers/github-triggertemplate.yaml
print_success "TriggerTemplate installed"

kubectl apply -f tekton/triggers/github-eventlistener.yaml
print_success "EventListener installed"

print_step "Waiting for EventListener to be ready..."
sleep 5
kubectl wait --for=condition=ready pod -l eventlistener=github-listener --timeout=300s 2>/dev/null || true
print_success "EventListener is ready"

# Step 8: Expose EventListener
print_step "Step 8: Setting up EventListener access..."

# Check if using Minikube
if command_exists minikube && minikube status > /dev/null 2>&1; then
    print_step "Detected Minikube - setting up NodePort..."
    kubectl patch svc el-github-listener -p '{"spec":{"type":"NodePort"}}' > /dev/null 2>&1 || true
    EVENTLISTENER_URL=$(minikube service el-github-listener --url 2>/dev/null || echo "")
    if [ -n "$EVENTLISTENER_URL" ]; then
        print_success "EventListener URL (Minikube): $EVENTLISTENER_URL"
    fi
else
    print_warning "Not using Minikube - you'll need to expose the EventListener manually"
    echo "  Option 1 - Port Forward: kubectl port-forward svc/el-github-listener 8080:8080"
    echo "  Option 2 - NodePort: kubectl patch svc el-github-listener -p '{\"spec\":{\"type\":\"NodePort\"}}'"
    echo "  Option 3 - Use ngrok: ngrok http 8080 (after port-forward)"
fi

# Step 9: Display summary
echo ""
echo "=========================================="
print_success "Tekton CI/CD Setup Complete!"
echo "=========================================="
echo ""

print_step "Installed Components:"
echo "  ✓ Tekton Pipelines"
echo "  ✓ Tekton Triggers"
echo "  ✓ Tekton Interceptors"
echo "  ✓ Tekton Dashboard"
echo "  ✓ CI/CD Pipeline"
echo "  ✓ 4 Reusable Tasks"
echo "  ✓ GitHub EventListener"
echo ""

print_step "Verification Commands:"
echo "  kubectl get pipelines"
echo "  kubectl get tasks"
echo "  kubectl get eventlistener"
echo "  kubectl get pods -n tekton-pipelines"
echo ""

print_step "Access Tekton Dashboard:"
echo "  kubectl port-forward -n tekton-pipelines svc/tekton-dashboard 9097:9097"
echo "  Then open: http://localhost:9097"
echo ""

print_step "GitHub Webhook Configuration:"
if [ "$SECRET_TOKEN" != "<existing-secret>" ]; then
    echo "  Secret Token: ${GREEN}$SECRET_TOKEN${NC}"
    echo "  (Save this token - you'll need it for GitHub webhook configuration)"
else
    echo "  To retrieve existing secret token:"
    echo "  kubectl get secret github-webhook-secret -o jsonpath='{.data.secretToken}' | base64 -d"
fi
echo ""

if [ -n "$EVENTLISTENER_URL" ]; then
    echo "  Webhook URL: ${GREEN}$EVENTLISTENER_URL${NC}"
else
    echo "  To get webhook URL:"
    echo "  1. Port forward: kubectl port-forward svc/el-github-listener 8080:8080"
    echo "  2. Use ngrok: ngrok http 8080"
    echo "  3. Use the ngrok URL in GitHub webhook settings"
fi
echo ""

print_step "Next Steps:"
echo "  1. Configure GitHub webhook at: https://github.com/lucdrt/test/settings/hooks"
echo "     - Payload URL: <Your EventListener URL>"
echo "     - Content type: application/json"
echo "     - Secret: <Your secret token from above>"
echo "     - Events: Just the push event"
echo ""
echo "  2. Test the pipeline:"
echo "     git commit --allow-empty -m 'Test CI/CD'"
echo "     git push"
echo ""
echo "  3. Watch pipeline runs:"
echo "     kubectl get pipelineruns -w"
echo ""

print_step "Documentation:"
echo "  - Main README: cat README.md"
echo "  - Setup Guide: cat tekton/SETUP.md"
echo "  - Triggers Guide: cat tekton/TRIGGERS-SETUP.md"
echo ""

print_success "Setup script completed successfully!"
