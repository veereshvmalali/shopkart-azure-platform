# ShopKart Orders – Azure Landing Zone + Private AKS Platform

Enterprise-style Azure platform running a microservices shop on a **private AKS cluster**,
built with a governed landing zone, hub-spoke networking, Terraform and Azure Pipelines.

![Architecture](docs/images/architecture.png)

## Tech stack

- **Azure:** Management Groups, Azure Policy, RBAC, Azure Firewall, Hub-Spoke VNets, Private Endpoints, Private DNS, AKS, ACR, Key Vault, Cosmos DB, Service Bus, Application Gateway WAF, Log Analytics, Defender for Cloud
- **IaC:** Terraform (modules, remote state)
- **CI/CD:** Azure DevOps Pipelines, Managed DevOps Pools, approval gates
- **Kubernetes:** Kustomize, HPA, PDBs, workload identity, Key Vault CSI driver, AGIC
- **Monitoring:** Prometheus, Grafana, Alertmanager

## Repository structure

```
infra/    Terraform modules + infra pipeline
app/      Application source, Kubernetes manifests, app pipeline, monitoring
docs/     Architecture diagram and screenshots
```

## Screenshots

**Customer shop**
![Shop](docs/images/01-shop-home.png)
![Cart](docs/images/02-shop-cart.png)
![Order submitted](docs/images/03-order-submitted.png)

**Admin portal (private access)**
![Admin orders](docs/images/04-admin-orders.png)
![Order pending](docs/images/05-admin-order-pending.png)
![Order completed](docs/images/06-admin-order-completed.png)
![Admin products](docs/images/07-admin-products.png)
![Product added](docs/images/10-admin-product-added.png)
![New product in shop](docs/images/11-shop-new-product.png)

**Monitoring**
![Grafana dashboard](docs/images/09-grafana-namespace-dashboard.png)
![Alert rule](docs/images/08-grafana-alert-rule.png)

## Credits

Application code based on [Azure-Samples/aks-store-demo](https://github.com/Azure-Samples/aks-store-demo) (MIT License – see `app/LICENSE.md`).
Platform, infrastructure, Kubernetes manifests, pipelines and monitoring built by Veeresh M V.
