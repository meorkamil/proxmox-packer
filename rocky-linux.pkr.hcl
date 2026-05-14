packer {
  required_plugins {
    proxmox = {
      version = ">= 1.2.0"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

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

locals {
  build_date = formatdate("YYYYMMDD", timestamp())
  vm_name    = "${var.vm_name}-${local.build_date}"
}

source "proxmox-iso" "rocky-linux" {

  insecure_skip_tls_verify = true
  node                     = var.proxmox_node

  vm_name              = local.vm_name
  template_description = "Rocky Linux 10 Template - Built on ${local.build_date}"
  tags                 = "rocky;linux;template"
  onboot               = false
  scsi_controller      = "virtio-scsi-single"
  cpu_type             = "host"
  qemu_agent           = true

  cores   = 2
  sockets = 1
  memory  = 2048
  os      = "l26"
  bios    = "seabios"

  network_adapters {
    model    = "virtio"
    bridge   = "vmbr0"
    firewall = false
  }

  disks {
    disk_size    = "20G"
    format       = "raw"
    storage_pool = "local-lvm"
    type         = "virtio"
    discard      = true
  }

  boot_iso {
    iso_file     = "local:iso/Rocky-10.1-x86_64-minimal.iso"
    iso_checksum = "sha256:5aafc2c86e606428cd7c5802b0d28c220f34c181a57eefff2cc6f65214714499"
    type         = "ide"
    unmount      = true
  }

  additional_iso_files {
    cd_label         = "OEMDRV"
    cd_files         = ["./setup.ks"]
    unmount          = true
    iso_storage_pool = var.storage_pool
  }

  boot_wait = "5s"
  boot_command = [
    "<up><wait>",
    "e",
    "<down><down><down><left>",
    " inst.text inst.ks=cdrom:/setup.ks <f10>"
  ]

  communicator           = "ssh"
  ssh_username           = var.ssh_username
  ssh_password           = var.ssh_password
  ssh_timeout            = "10m"
  ssh_handshake_attempts = 50
  ssh_pty                = true
}

# ============================================================
# Build
# ============================================================

build {
  name    = "rocky-linux-10"
  sources = ["source.proxmox-iso.rocky-linux"]

  provisioner "shell" {
    inline = [
      "sudo dnf update -y",
      "sudo dnf clean all",
    ]
  }

  provisioner "shell" {
    inline = [
      "sudo sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config",
      "sudo systemctl disable --now firewalld",
      "sudo dnf install -y qemu-guest-agent",
      "sudo systemctl enable qemu-guest-agent",
    ]
  }

  provisioner "shell" {
    inline = [
      "sudo rm -f /etc/ssh/ssh_host_*",
      "sudo truncate -s 0 /etc/machine-id",
      "sudo rm -f /var/lib/dbus/machine-id",
      "sudo ln -s /etc/machine-id /var/lib/dbus/machine-id",
      "sudo sync",
    ]
  }
}
