# Makefile for ACM Grafana Dashboards Helm Chart

# Variables
CHART_NAME := acm-grafana-dashboards
RELEASE_NAME := grafana-dashboards
NAMESPACE := open-cluster-management-observability
CHART_PATH := ./helm-chart
CHART_VERSION := $(shell grep '^version:' $(CHART_PATH)/Chart.yaml | awk '{print $$2}')

# OCI Registry settings (customize these)
OCI_REGISTRY ?= oci://registry.example.com/helm-charts
OCI_REGISTRY_USER ?= $(USER)
OCI_REGISTRY_PASSWORD ?=

# Help target
.PHONY: help
help: ## Show this help message
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@awk 'BEGIN {FS = ":.*##"; printf "\033[36m\033[0m"} /^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Development

.PHONY: lint
lint: ## Lint the Helm chart
	@echo "Linting Helm chart..."
	helm lint $(CHART_PATH)

.PHONY: template
template: render ## Alias for render

.PHONY: render
render: ## Render Helm templates (dry-run without install)
	@echo "Rendering Helm chart templates..."
	helm template $(RELEASE_NAME) $(CHART_PATH) \
		--namespace $(NAMESPACE) \
		--debug

.PHONY: dry-run
dry-run: ## Perform a dry-run installation
	@echo "Performing dry-run installation..."
	helm install $(RELEASE_NAME) $(CHART_PATH) \
		--namespace $(NAMESPACE) \
		--dry-run \
		--debug

##@ Installation

.PHONY: install
install: ## Install the Helm chart
	@echo "Installing Helm chart..."
	helm install $(RELEASE_NAME) $(CHART_PATH) \
		--namespace $(NAMESPACE) \
		--create-namespace

.PHONY: upgrade
upgrade: ## Upgrade the Helm release
	@echo "Upgrading Helm chart..."
	helm upgrade $(RELEASE_NAME) $(CHART_PATH) \
		--namespace $(NAMESPACE) \
		--install

.PHONY: uninstall
uninstall: ## Uninstall the Helm release
	@echo "Uninstalling Helm chart..."
	helm uninstall $(RELEASE_NAME) \
		--namespace $(NAMESPACE)

.PHONY: status
status: ## Show the status of the Helm release
	@echo "Checking release status..."
	helm status $(RELEASE_NAME) \
		--namespace $(NAMESPACE)

##@ Packaging & Registry

.PHONY: package
package: ## Package the Helm chart
	@echo "Packaging Helm chart..."
	helm package $(CHART_PATH) \
		--destination ./dist
	@echo "Chart packaged: dist/$(CHART_NAME)-$(CHART_VERSION).tgz"

.PHONY: push
push: package ## Package and push to OCI registry
	@echo "Pushing Helm chart to OCI registry..."
	@if [ -z "$(OCI_REGISTRY_PASSWORD)" ]; then \
		echo "Error: OCI_REGISTRY_PASSWORD is not set"; \
		echo "Usage: make push OCI_REGISTRY_PASSWORD=your-password"; \
		exit 1; \
	fi
	@echo "$(OCI_REGISTRY_PASSWORD)" | helm registry login $(shell echo $(OCI_REGISTRY) | sed 's|oci://||' | cut -d'/' -f1) \
		--username $(OCI_REGISTRY_USER) \
		--password-stdin
	helm push dist/$(CHART_NAME)-$(CHART_VERSION).tgz $(OCI_REGISTRY)
	@echo "Chart pushed to: $(OCI_REGISTRY)/$(CHART_NAME):$(CHART_VERSION)"

.PHONY: push-with-login
push-with-login: ## Push to OCI registry with interactive login
	@echo "Packaging Helm chart..."
	@helm package $(CHART_PATH) --destination ./dist
	@echo "Logging in to OCI registry..."
	@helm registry login $(shell echo $(OCI_REGISTRY) | sed 's|oci://||' | cut -d'/' -f1) \
		--username $(OCI_REGISTRY_USER)
	@echo "Pushing chart..."
	@helm push dist/$(CHART_NAME)-$(CHART_VERSION).tgz $(OCI_REGISTRY)
	@echo "Chart pushed to: $(OCI_REGISTRY)/$(CHART_NAME):$(CHART_VERSION)"

##@ Validation

.PHONY: validate
validate: lint template ## Run all validation checks
	@echo "All validations passed!"

.PHONY: test
test: validate ## Run tests (alias for validate)

##@ Utilities

.PHONY: clean
clean: ## Clean generated files
	@echo "Cleaning up..."
	rm -rf dist/
	@echo "Cleaned!"

.PHONY: sync-dashboards
sync-dashboards: ## Sync dashboards from root to helm-chart
	@echo "Syncing dashboards..."
	rsync -av --delete ./dashboards/ $(CHART_PATH)/dashboards/
	@echo "Dashboards synced!"

.PHONY: show-configmaps
show-configmaps: ## Show what ConfigMaps would be created
	@echo "ConfigMaps that would be created:"
	@helm template $(RELEASE_NAME) $(CHART_PATH) \
		--namespace $(NAMESPACE) \
		| grep -E "^(kind: ConfigMap|  name:)" \
		| paste - -

.PHONY: version
version: ## Show chart version
	@echo "Chart Version: $(CHART_VERSION)"

.PHONY: info
info: ## Show chart information
	@echo "Chart Name:    $(CHART_NAME)"
	@echo "Release Name:  $(RELEASE_NAME)"
	@echo "Namespace:     $(NAMESPACE)"
	@echo "Chart Version: $(CHART_VERSION)"
	@echo "Chart Path:    $(CHART_PATH)"
	@echo "OCI Registry:  $(OCI_REGISTRY)"

##@ Quick Start

.PHONY: all
all: validate install ## Validate and install the chart

.DEFAULT_GOAL := help

