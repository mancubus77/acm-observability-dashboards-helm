# ACM Grafana Dashboards

Helm chart for deploying Grafana dashboards to ACM Observability.

## Quick Start

```bash
# Render templates
make render

# Install
make install

# Package and push to registry
make package
make push OCI_REGISTRY=oci://your-registry.com/charts OCI_REGISTRY_PASSWORD=xxx
```

## Adding Dashboards

1. Create directory: `dashboards/your-dashboard-name/`
2. Add JSON files to the directory
3. Update `helm-chart/values.yaml`:
```yaml
dashboards:
  your-dashboard-name:
    enabled: true
    dashboard_name: "Your Dashboard Name"
```
4. Run `make sync-dashboards && make install`

## Commands

- `make help` - Show all available commands
- `make render` - Preview what will be deployed
- `make install` - Deploy to cluster
- `make upgrade` - Update existing deployment
- `make package` - Create chart archive
- `make clean` - Remove generated files

See [helm-chart/README.md](helm-chart/README.md) for detailed documentation.
