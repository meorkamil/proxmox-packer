locals {
  build_date = formatdate("YYYYMMDD", timestamp())
  vm_name    = "${var.vm_name}-${local.build_date}"
}

