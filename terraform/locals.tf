locals {
  workload = "shopkart"
  suffix   = "${local.workload}-${var.environment}-cin" # e.g. shopkart-dev-cin

  tags = {
    env      = var.environment
    owner    = "veeresh"
    workload = local.workload
    managed  = "terraform"
  }
}