variable "suffix" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "vnet_id" { type = string }
variable "aks_subnet_id" { type = string }
variable "route_table_id" { type = string }
variable "aks_dns_zone_id" { type = string }
variable "acr_id" { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "cluster_admin_object_ids" { type = list(string) }
variable "cluster_writer_object_ids" { type = list(string) }
variable "tags" { type = map(string) }

variable "node_vm_size" {
  type    = string
  default = "Standard_D2ds_v5"
}

variable "appgw_id" {
  type    = string
  default = null
}