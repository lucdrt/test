# Setting Up Continuous Integration with Tekton Triggers

This guide shows you how to automatically trigger pipelines when you push code to GitHub.

## Architecture

```
GitHub Push → Webhook → EventListener → TriggerBinding → TriggerTemplate → PipelineRun
```

## Prerequisites

1. Tekton Pipelines installed
2. Tekton Triggers installed
3. A publicly accessible Kubernetes cluster (or use ngrok for local testing)

## Step 1: Install Tekton Triggers

```bash
# Install Tekton Triggers
kubectl apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/release.yaml

# Install Interceptors
kubectl apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/interceptors.yaml

# Verify installation
kubectl get pods -n tekton-pipelines | grep trigger
```

## Step 2: Create a Webhook Secret

Generate a random token for webhook security:

```bash
# Generate a random secret token
SECRET_TOKEN=$(openssl rand -hex 20)
echo "Your secret token: $SECRET_TOKEN"

# Create the secret
kubectl create secret generic github-webhook-secret \
  --from-literal=secretToken=$SECRET_TOKEN
```

Save this token - you'll need it when configuring the GitHub webhook!

## Step 3: Install RBAC and Trigger Resources

```bash
# Install RBAC (ServiceAccount, Roles, RoleBindings)
kubectl apply -f tekton/triggers/rbac.yaml

# Install TriggerBinding
kubectl apply -f tekton/triggers/github-triggerbinding.yaml

# Install TriggerTemplate
kubectl apply -f tekton/triggers/github-triggertemplate.yaml

# Install EventListener
kubectl apply -f tekton/triggers/github-eventlistener.yaml
```

## Step 4: Verify Resources

```bash
# Check if EventListener is running
kubectl get eventlistener

# Check the EventListener pod
kubectl get pods -l eventlistener=github-listener

# Check the service
kubectl get svc -l eventlistener=github-listener
```

## Step 5: Expose the EventListener

### Option A: Using NodePort (for Minikube)

```bash
# Patch the service to use NodePort
kubectl patch svc el-github-listener -p '{"spec":{"type":"NodePort"}}'

# Get the URL
minikube service el-github-listener --url
```

### Option B: Using ngrok (for local development)

```bash
# Port forward the EventListener
kubectl port-forward svc/el-github-listener 8080:8080 &

# In another terminal, expose with ngrok
ngrok http 8080

# Note the ngrok URL (e.g., https://abc123.ngrok.io)
```

### Option C: Using LoadBalancer (for cloud clusters)

```bash
# Patch the service to use LoadBalancer
kubectl patch svc el-github-listener -p '{"spec":{"type":"LoadBalancer"}}'

# Get the external IP
kubectl get svc el-github-listener
```

## Step 6: Configure GitHub Webhook

1. Go to your GitHub repository: https://github.com/YOUR_ORG/YOUR_REPO
2. Click **Settings** → **Webhooks** → **Add webhook**
3. Configure:
   - **Payload URL**: `http://YOUR_EVENTLISTENER_URL` (from Step 5)
   - **Content type**: `application/json`
   - **Secret**: Paste the secret token from Step 2
   - **Which events**: Select "Just the push event"
   - **Active**: Check this box
4. Click **Add webhook**

## Step 7: Test the Webhook

```bash
# Make a change and push to your repository
echo "test" >> README.md
git add README.md
git commit -m "Test webhook trigger"
git push

# Watch for pipeline runs to be created automatically
kubectl get pipelineruns -w
```

You should see a new PipelineRun appear with name `github-triggered-run-xxxxx`!

## Monitoring

### View EventListener Logs

```bash
# See incoming webhook requests
kubectl logs -l eventlistener=github-listener -f
```

### View Recent PipelineRuns

```bash
# List all pipeline runs
kubectl get pipelineruns --sort-by=.metadata.creationTimestamp

# View in the dashboard
# http://localhost:9097
```

### Debug Webhook Issues

```bash
# Check EventListener service
kubectl describe svc el-github-listener

# Check EventListener pod logs
kubectl logs -l eventlistener=github-listener

# Check recent events
kubectl get events --sort-by='.lastTimestamp' | tail -20
```

## Testing Locally with curl

You can test the EventListener without GitHub:

```bash
# Port forward the EventListener
kubectl port-forward svc/el-github-listener 8080:8080

# Send a test webhook payload
curl -X POST http://localhost:8080 \
  -H 'Content-Type: application/json' \
  -H 'X-GitHub-Event: push' \
  -H "X-Hub-Signature: sha1=$(echo -n '{"repository":{"clone_url":"https://github.com/lucdrt/test"},"after":"main","ref":"refs/heads/main","repository":{"name":"test"}}' | openssl sha1 -hmac 'your-secret-token-here' | cut -d' ' -f2)" \
  -d '{
    "repository": {
      "clone_url": "https://github.com/lucdrt/test",
      "name": "test"
    },
    "after": "main",
    "ref": "refs/heads/main"
  }'
```

## Customizing Triggers

### Trigger on Specific Branches

Edit `github-eventlistener.yaml` to add a CEL filter:

```yaml
interceptors:
  - ref:
      name: "github"
    params:
      - name: "secretRef"
        value:
          secretName: github-webhook-secret
          secretKey: secretToken
      - name: "eventTypes"
        value: ["push"]
  - ref:
      name: "cel"
    params:
      - name: "filter"
        value: "body.ref == 'refs/heads/main'"
```

### Trigger on Pull Requests

Add a new trigger in `github-eventlistener.yaml`:

```yaml
- name: github-pr-trigger
  interceptors:
    - ref:
        name: "github"
      params:
        - name: "secretRef"
          value:
            secretName: github-webhook-secret
            secretKey: secretToken
        - name: "eventTypes"
          value: ["pull_request"]
  bindings:
    - ref: github-pr-binding
  template:
    ref: github-pipeline-template
```

## Troubleshooting

### Webhook Shows Error in GitHub

Check EventListener logs:
```bash
kubectl logs -l eventlistener=github-listener -f
```

### No PipelineRun Created

1. Check if webhook secret matches
2. Verify EventListener is running
3. Check EventListener logs for errors
4. Ensure RBAC permissions are correct

### PipelineRun Created but Fails

This is a pipeline issue, not a trigger issue. Check:
```bash
kubectl describe pipelinerun <name>
```

## Security Best Practices

1. **Always use webhook secrets** - Prevents unauthorized triggers
2. **Use TLS/HTTPS** - Encrypt webhook payloads in transit
3. **Restrict EventListener access** - Use NetworkPolicies
4. **Validate payloads** - Use CEL interceptors to filter malicious requests
5. **Review ServiceAccount permissions** - Use least privilege principle

## Resources

- [Tekton Triggers Documentation](https://tekton.dev/docs/triggers/)
- [GitHub Webhooks Guide](https://docs.github.com/en/webhooks)
- [Tekton Triggers Examples](https://github.com/tektoncd/triggers/tree/main/examples)
