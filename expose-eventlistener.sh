#!/bin/bash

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

echo "=========================================="
print_step "EventListener Exposure Script"
echo "=========================================="
echo ""

# Check if EventListener exists
if ! kubectl get svc el-github-listener > /dev/null 2>&1; then
    print_warning "EventListener service not found!"
    echo "Please run ./setup-ci.sh first to install the EventListener"
    exit 1
fi

echo "How would you like to expose the EventListener?"
echo ""
echo "  1. Port Forward + ngrok (recommended for local development)"
echo "  2. Port Forward only (localhost only)"
echo "  3. NodePort (for Minikube)"
echo "  4. Cancel"
echo ""

read -p "Select option (1-4): " -n 1 -r
echo ""

case $REPLY in
    1)
        print_step "Option 1: Port Forward + ngrok"
        echo ""

        # Check if ngrok is installed
        if ! command -v ngrok > /dev/null 2>&1; then
            print_warning "ngrok is not installed"
            echo ""
            echo "To install ngrok:"
            echo "  1. Go to https://ngrok.com/download"
            echo "  2. Download and install ngrok"
            echo "  3. Run: ngrok authtoken <your-token>"
            echo ""
            read -p "Press Enter to continue with port-forward only, or Ctrl+C to cancel..."
        fi

        print_step "Starting port-forward on port 8080..."
        kubectl port-forward svc/el-github-listener 8080:8080 &
        PF_PID=$!
        sleep 2

        print_success "Port-forward started (PID: $PF_PID)"

        if command -v ngrok > /dev/null 2>&1; then
            echo ""
            print_step "Starting ngrok..."
            echo ""
            print_success "EventListener is being exposed via ngrok"
            echo ""
            print_warning "Copy the HTTPS URL from ngrok output below"
            echo "Use this URL for your GitHub webhook configuration"
            echo ""
            echo "Press Ctrl+C to stop"
            echo ""

            ngrok http 8080
        else
            echo ""
            print_warning "To expose publicly, run in another terminal:"
            echo "  ngrok http 8080"
            echo ""
            echo "Press Ctrl+C to stop port-forward"
            wait $PF_PID
        fi
        ;;

    2)
        print_step "Option 2: Port Forward Only"
        echo ""
        print_success "EventListener will be available at: http://localhost:8080"
        echo ""
        print_warning "This is only accessible from your local machine"
        echo "For GitHub webhooks, you'll need to use ngrok or expose it another way"
        echo ""
        echo "Press Ctrl+C to stop"
        echo ""

        kubectl port-forward svc/el-github-listener 8080:8080
        ;;

    3)
        print_step "Option 3: NodePort"

        # Check if using Minikube
        if ! command -v minikube > /dev/null 2>&1; then
            print_warning "minikube command not found"
            print_warning "This option works best with Minikube"
            echo ""
            read -p "Continue anyway? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                exit 0
            fi
        fi

        echo ""
        print_step "Patching service to use NodePort..."
        kubectl patch svc el-github-listener -p '{"spec":{"type":"NodePort"}}'

        sleep 2

        if command -v minikube > /dev/null 2>&1 && minikube status > /dev/null 2>&1; then
            EVENTLISTENER_URL=$(minikube service el-github-listener --url)
            echo ""
            print_success "EventListener URL: $EVENTLISTENER_URL"
            echo ""
            echo "Use this URL for your GitHub webhook configuration"
        else
            NODE_PORT=$(kubectl get svc el-github-listener -o jsonpath='{.spec.ports[0].nodePort}')
            NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

            echo ""
            print_success "Service exposed on NodePort: $NODE_PORT"
            echo "Node IP: $NODE_IP"
            echo ""
            echo "EventListener URL: http://$NODE_IP:$NODE_PORT"
        fi
        ;;

    *)
        print_warning "Cancelled"
        exit 0
        ;;
esac

echo ""
print_step "GitHub Webhook Configuration:"
echo "  1. Go to https://github.com/lucdrt/test/settings/hooks"
echo "  2. Click 'Add webhook'"
echo "  3. Set Payload URL to your EventListener URL"
echo "  4. Set Content type to 'application/json'"
echo "  5. Set Secret to your webhook secret token"
echo "  6. Select 'Just the push event'"
echo "  7. Click 'Add webhook'"
echo ""

print_step "To get your webhook secret token:"
echo "  kubectl get secret github-webhook-secret -o jsonpath='{.data.secretToken}' | base64 -d"
echo ""
