terraform {
  required_version = ">= 1.12.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 7.0.0"
    }
  }
}

data "oci_identity_availability_domains" "this" {
  compartment_id = var.compartment_ocid
}

data "oci_core_images" "ubuntu" {
  count                    = var.custom_image_ocid == "" ? 1 : 0
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = var.ubuntu_version
  shape                    = var.shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"

  # Excluye variantes Minimal para asegurar python3 y utilidades base listas para Ansible
  filter {
    name   = "display_name"
    values = ["^Canonical-Ubuntu-[0-9.]+-(aarch64-)?20[0-9]{2}\\."]
    regex  = true
  }
}

locals {
  resolved_image_id = var.custom_image_ocid != "" ? var.custom_image_ocid : data.oci_core_images.ubuntu[0].images[0].id

  cloud_init = <<-EOT
    #cloud-config
    users:
      - name: ${var.deploy_user}
        groups: [sudo]
        shell: /bin/bash
        sudo: ALL=(ALL) NOPASSWD:ALL
        lock_passwd: true
        ssh_authorized_keys:
          - ${var.ssh_public_key}
    package_update: false
    package_upgrade: false
  EOT
}

resource "oci_core_instance" "this" {
  compartment_id      = var.compartment_ocid
  availability_domain = var.availability_domain != "" ? var.availability_domain : data.oci_identity_availability_domains.this.availability_domains[0].name
  display_name        = var.server_name
  shape               = var.shape

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_in_gbs
  }

  source_details {
    source_type             = "image"
    source_id               = local.resolved_image_id
    boot_volume_size_in_gbs = var.boot_volume_size_gb
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    assign_public_ip = true
    hostname_label   = replace(var.server_name, "_", "-")
    nsg_ids          = var.nsg_ids
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data           = base64encode(local.cloud_init)
  }

  instance_options {
    are_legacy_imds_endpoints_disabled = true
  }

  freeform_tags = merge(var.tags, {
    environment = var.environment
    managed_by  = "opentofu"
  })

  lifecycle {
    ignore_changes = [source_details[0].source_id]
  }
}
