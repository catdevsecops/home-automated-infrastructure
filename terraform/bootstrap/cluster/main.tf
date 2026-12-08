#####
# for arm64 machines (raspberry pi)
####

data "talos_image_factory_extensions_versions" "this" {
  # get the latest talos version
  talos_version = var.talos_version
  filters = {
    names = [
      "ecr-credential-provider",
    ]
  }
}

data "talos_image_factory_overlays_versions" "this" {
  # get the latest talos version
  talos_version = var.talos_version
  filters = {
    name = "rpi_generic"
  }
}

resource "talos_image_factory_schematic" "this" {
  schematic = yamlencode(
    {
      overlay = {
        image = data.talos_image_factory_overlays_versions.this.overlays_info[0].image
        name  = data.talos_image_factory_overlays_versions.this.overlays_info[0].name
      }

      customization = {
        systemExtensions = {
          officialExtensions = [for ext in data.talos_image_factory_extensions_versions.this.extensions_info : ext.name]
        }
      }
    }
  )
}

data "talos_image_factory_urls" "this" {
  talos_version = var.talos_version
  schematic_id  = talos_image_factory_schematic.this.id
  architecture  = "arm64"
  sbc           = "rpi_generic"
}


#####
# for x86 machines (mini servers pc generic)
####

data "talos_image_factory_extensions_versions" "amd64" {
  # get the latest talos version
  talos_version = var.talos_version
  filters = {
    names = [
      "ecr-credential-provider",
      "i915",
      "intel-ucode",
      "realtek-firmware"
    ]
  }
}

resource "talos_image_factory_schematic" "amd64" {
  schematic = yamlencode({
    customization = {
      systemExtensions = {
        officialExtensions = data.talos_image_factory_extensions_versions.amd64.extensions_info[*].name
      }
    }
  })
}

data "talos_image_factory_urls" "amd64" {
  talos_version = var.talos_version
  schematic_id  = talos_image_factory_schematic.amd64.id
  architecture  = "amd64"
  platform      = "metal"
}
