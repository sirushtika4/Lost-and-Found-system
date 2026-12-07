variable "location" {
  type    = string
  default = "centralindia"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2ats_v2"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for VM access"
}

variable "ssh_allowed_ips" {
  type        = list(string)
  description = "Public IP addresses allowed to SSH into the VM"
}

variable "resource_location" {
  type    = string
  default = "indiasouthcentral"
}

variable "subscription_id" {
  type        = string
  description = "Azure subscription ID"
}
