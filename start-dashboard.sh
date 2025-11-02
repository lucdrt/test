#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_step() {
    echo -e "${BLUE}===> $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_step "Starting Tekton Dashboard..."

# Check if dashboard is installed
if ! kubectl get deployment tekton-dashboard -n tekton-pipelines > /dev/null 2>&1; then
    print_step "Tekton Dashboard not found. Installing..."
    kubectl apply -f https://storage.googleapis.com/tekton-releases/dashboard/latest/release.yaml
    kubectl wait --for=condition=ready pod -l app=tekton-dashboard -n tekton-pipelines --timeout=300s
    print_success "Dashboard installed"
fi

print_step "Port-forwarding to localhost:9097..."
echo ""
print_success "Dashboard will be available at: http://localhost:9097"
echo ""
echo "Press Ctrl+C to stop"
echo ""

# Port forward
kubectl port-forward -n tekton-pipelines svc/tekton-dashboard 9097:9097
