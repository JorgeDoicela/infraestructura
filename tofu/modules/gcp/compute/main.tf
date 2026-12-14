terraform {
  required_version = ">= 1.12.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 7.0.0"
    }
  }
}

locals {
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

resource "google_compute_address" "this" {
  name   = "${var.server_name}-ip"
  region = var.region
}

resource "google_compute_instance" "this" {
  name                = var.server_name
  machine_type        = var.machine_type
  zone                = var.zone
  deletion_protection = var.enable_delete_protection
  tags                = var.network_tags

  boot_disk {
    initialize_params {
      image = var.image
      size  = var.boot_disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = var.subnetwork_id

    access_config {
      nat_ip = google_compute_address.this.address
    }
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  metadata = {
    enable-oslogin           = "FALSE"
    block-project-ssh-keys   = "TRUE"
    disable-legacy-endpoints = "TRUE"
    serial-port-enable       = "FALSE"
    ssh-keys                 = "${var.deploy_user}:${var.ssh_public_key}"
    user-data                = local.cloud_init
  }

  labels = merge(var.labels, {
    environment = var.environment
    managed_by  = "opentofu"
  })

  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image]
  }
}
