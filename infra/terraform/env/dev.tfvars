environment                = "dev"
subscription_id            = "4ed72a3c-863f-4e21-8ef2-db84fa1a5a78"
hub_subscription_id        = "942ebdd1-6ef0-4903-a547-52e119968a57"
management_subscription_id = "b0f889c1-4ed3-40ec-9f75-0f4c79eaadf2"
spoke_address_space        = "10.1.0.0/16"
firewall_private_ip        = "10.0.0.4"
allowed_ip_ranges          = ["49.37.252.19/32"]
kv_admin_object_ids = [
  "d429fad9-8a2a-41b6-a65c-519896fcd292",
  "82e160d5-2222-4689-be2e-c10d3ba2cb8c",
]
cluster_admin_object_ids = [
  "d429fad9-8a2a-41b6-a65c-519896fcd292", # same 2 IDs as kv_admin_object_ids
  "82e160d5-2222-4689-be2e-c10d3ba2cb8c",
]
cluster_writer_object_ids = ["299a3918-856e-45c7-b136-7dc9128aa5dc"]