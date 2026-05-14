variable "proxmox_api_url" {
  type    = string
  default = "https://192.168.1.10:8006/api2/json"
}

variable "proxmox_node" {
  type    = string
  default = "pve1"
}

variable "vm_name" {
  type    = string
  default = "Rocky10"
}

variable "storage_pool" {
  type    = string
  default = "local"
}

variable "ssh_username" {
  type    = string
  default = "packer"
}

variable "ssh_password" {
  type      = string
  sensitive = true
  default   = "packer"
}

