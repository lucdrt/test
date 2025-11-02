#!/bin/bash

# Colors for output
RED='\033[0;31m'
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

echo "=========================================="
print_step "Tekton Cleanup Script"
echo "=========================================="
echo ""

print_warning "This script will clean up Tekton resources."
echo ""
echo "Options:"
echo "  1. Clean up old PipelineRuns and TaskRuns only (recommended)"
echo "  2. Clean up all Tekton resources (tasks, pipelines, triggers)"
echo "  3. Uninstall Tekton completely"
echo "  4. Cancel"
echo ""

read -p "Select option (1-4): " -n 1 -r
echo ""

case $REPLY in
    1)
        print_step "Cleaning up old PipelineRuns and TaskRuns..."

        # Delete failed runs
        FAILED_COUNT=$(kubectl get pipelineruns --field-selector=status.conditions[0].status=False -o name 2>/dev/null | wc -l)
        if [ "$FAILED_COUNT" -gt 0 ]; then
            echo "Found $FAILED_COUNT failed pipeline runs"
            kubectl delete pipelineruns --field-selector=status.conditions[0].status=False
            print_success "Deleted failed pipeline runs"
        else
            print_warning "No failed pipeline runs found"
        fi

        # Delete completed runs
        COMPLETED_COUNT=$(kubectl get pipelineruns --field-selector=status.conditions[0].status=True -o name 2>/dev/null | wc -l)
        if [ "$COMPLETED_COUNT" -gt 0 ]; then
            echo "Found $COMPLETED_COUNT completed pipeline runs"
            read -p "Delete completed runs? (y/N): " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                kubectl delete pipelineruns --field-selector=status.conditions[0].status=True
                print_success "Deleted completed pipeline runs"
            fi
        else
            print_warning "No completed pipeline runs found"
        fi

        # Delete orphaned pods
        print_step "Cleaning up orphaned pods..."
        kubectl delete pods --field-selector=status.phase=Succeeded 2>/dev/null || true
        kubectl delete pods --field-selector=status.phase=Failed 2>/dev/null || true
        print_success "Cleanup completed"
        ;;

    2)
        print_step "Cleaning up all Tekton resources..."

        print_warning "This will delete:"
        echo "  - All PipelineRuns"
        echo "  - All TaskRuns"
        echo "  - All Pipelines"
        echo "  - All Tasks"
        echo "  - All Triggers"
        echo ""
        read -p "Are you sure? (y/N): " -n 1 -r
        echo

        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kubectl delete pipelineruns --all
            kubectl delete taskruns --all
            kubectl delete eventlistener --all
            kubectl delete triggerbindings --all
            kubectl delete triggertemplates --all
            kubectl delete pipelines --all
            kubectl delete tasks --all
            print_success "All Tekton resources deleted"
        else
            print_warning "Cancelled"
        fi
        ;;

    3)
        print_step "Uninstalling Tekton..."

        print_warning "This will completely remove Tekton from your cluster!"
        echo ""
        read -p "Are you ABSOLUTELY sure? (yes/N): " -r
        echo

        if [[ $REPLY == "yes" ]]; then
            # Delete all resources first
            kubectl delete pipelineruns --all 2>/dev/null || true
            kubectl delete taskruns --all 2>/dev/null || true
            kubectl delete eventlistener --all 2>/dev/null || true
            kubectl delete triggerbindings --all 2>/dev/null || true
            kubectl delete triggertemplates --all 2>/dev/null || true
            kubectl delete pipelines --all 2>/dev/null || true
            kubectl delete tasks --all 2>/dev/null || true

            # Uninstall Tekton components
            kubectl delete -f https://storage.googleapis.com/tekton-releases/dashboard/latest/release.yaml 2>/dev/null || true
            kubectl delete -f https://storage.googleapis.com/tekton-releases/triggers/latest/interceptors.yaml 2>/dev/null || true
            kubectl delete -f https://storage.googleapis.com/tekton-releases/triggers/latest/release.yaml 2>/dev/null || true
            kubectl delete -f https://storage.googleapis.com/tekton-releases/pipeline/latest/release.yaml 2>/dev/null || true

            # Delete secrets
            kubectl delete secret github-webhook-secret 2>/dev/null || true

            print_success "Tekton uninstalled"
        else
            print_warning "Cancelled"
        fi
        ;;

    *)
        print_warning "Cancelled"
        exit 0
        ;;
esac

echo ""
print_step "Current Status:"
echo ""
echo "PipelineRuns:"
kubectl get pipelineruns 2>/dev/null || echo "  None"
echo ""
echo "TaskRuns:"
kubectl get taskruns 2>/dev/null || echo "  None"
echo ""
echo "Pipelines:"
kubectl get pipelines 2>/dev/null || echo "  None"
echo ""
echo "Tasks:"
kubectl get tasks 2>/dev/null || echo "  None"
echo ""

print_success "Cleanup script completed!"
