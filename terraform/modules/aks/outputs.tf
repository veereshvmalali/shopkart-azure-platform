output "cluster_name" { value = azurerm_kubernetes_cluster.aks.name }
output "cluster_id" { value = azurerm_kubernetes_cluster.aks.id }
output "oidc_issuer_url" { value = azurerm_kubernetes_cluster.aks.oidc_issuer_url }
output "kubelet_object_id" { value = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id }
output "agic_object_id" {
  value = azurerm_kubernetes_cluster.aks.ingress_application_gateway[0].ingress_application_gateway_identity[0].object_id
}