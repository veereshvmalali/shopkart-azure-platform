variable "environment" {
  description = "dev or prod"
  type        = string
}

variable "location" {
  type    = string
  default = "centralindia"
}

variable "subscription_id" {
  description = "App landing zone subscription (dev or prod)"
  type        = string
}

variable "hub_subscription_id" {
  type = string
}

variable "management_subscription_id" {
  type = string
}

variable "spoke_address_space" {
  description = "Spoke VNet range, e.g. 10.1.0.0/16 for dev"
  type        = string
}

variable "firewall_private_ip" {
  type = string
}

variable "allowed_ip_ranges" {
  description = "Public IPs allowed to reach Key Vault (your laptop)"
  type        = list(string)
}

variable "kv_admin_object_ids" {
  description = "Platform admins group + pipeline identity"
  type        = list(string)
}

variable "cluster_admin_object_ids" {
  description = "Full admin inside AKS (platform admins group + pipeline identity)"
  type        = list(string)
}

variable "cluster_writer_object_ids" {
  description = "Can deploy apps inside AKS (app developers group)"
  type        = list(string)
}