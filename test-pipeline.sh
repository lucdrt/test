#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_step() {
    echo -e "${BLUE}===> $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

# Configuration
REPO_URL="${1:-https://github.com/lucdrt/test}"
REVISION="${2:-claude/create-tekton-example-011CUj17h1L3c5kTu1NmYRpk}"
IMAGE_NAME="${3:-ttl.sh/tekton-test-$(date +%s)}"

echo "=========================================="
print_step "Testing Tekton Pipeline"
echo "=========================================="
echo ""
echo "Repository: $REPO_URL"
echo "Revision: $REVISION"
echo "Image: $IMAGE_NAME"
echo ""

# Create pipeline run
print_step "Creating PipelineRun..."

cat <<EOF | kubectl create -f -
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: test-run-
spec:
  pipelineRef:
    name: ci-cd-pipeline
  params:
    - name: repo-url
      value: "$REPO_URL"
    - name: revision
      value: "$REVISION"
    - name: image-name
      value: "$IMAGE_NAME"
    - name: image-tag
      value: "1h"
    - name: deployment-namespace
      value: "default"
    - name: test-command
      value: "npm test"
  workspaces:
    - name: shared-data
      volumeClaimTemplate:
        spec:
          accessModes:
            - ReadWriteOnce
          resources:
            requests:
              storage: 500Mi
EOF

print_success "PipelineRun created"

# Wait a moment for pipeline to start
sleep 3

# Get the pipeline run name
PIPELINE_RUN=$(kubectl get pipelineruns --sort-by=.metadata.creationTimestamp -o name | tail -1 | cut -d'/' -f2)

echo ""
print_step "Pipeline Run Name: $PIPELINE_RUN"
echo ""

print_step "Watching PipelineRun status..."
echo "Press Ctrl+C to stop watching (pipeline will continue running)"
echo ""

# Watch the pipeline run
kubectl get pipelineruns -w &
WATCH_PID=$!

# Wait for pipeline to start
sleep 5

# Show pods
echo ""
print_step "Pipeline Pods:"
kubectl get pods | grep "$PIPELINE_RUN" || echo "No pods yet..."

# Option to follow logs
echo ""
read -p "Do you want to follow logs? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    kill $WATCH_PID 2>/dev/null || true

    print_step "Following logs (Ctrl+C to exit)..."
    sleep 2

    # Get the first pod
    POD_NAME=$(kubectl get pods --sort-by=.metadata.creationTimestamp | grep "$PIPELINE_RUN" | tail -1 | awk '{print $1}')

    if [ -n "$POD_NAME" ]; then
        kubectl logs -f "$POD_NAME" || true
    else
        print_warning "No pods found yet. Run this to view logs later:"
        echo "  kubectl logs -f \$(kubectl get pods --sort-by=.metadata.creationTimestamp -o name | grep $PIPELINE_RUN | tail -1)"
    fi
else
    kill $WATCH_PID 2>/dev/null || true
fi

echo ""
print_step "Useful Commands:"
echo "  # Watch pipeline runs"
echo "  kubectl get pipelineruns -w"
echo ""
echo "  # Describe this pipeline run"
echo "  kubectl describe pipelinerun $PIPELINE_RUN"
echo ""
echo "  # View logs"
echo "  kubectl logs -f \$(kubectl get pods --sort-by=.metadata.creationTimestamp -o name | grep $PIPELINE_RUN | tail -1)"
echo ""
echo "  # View in dashboard"
echo "  kubectl port-forward -n tekton-pipelines svc/tekton-dashboard 9097:9097"
echo "  Open: http://localhost:9097"
echo ""

print_success "Test pipeline script completed!"
