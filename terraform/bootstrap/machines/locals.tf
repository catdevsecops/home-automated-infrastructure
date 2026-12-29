locals {
  schematic_id       = data.terraform_remote_state.cluster.outputs.schematic_id
  schematic_id_amd64 = data.terraform_remote_state.cluster.outputs.amd64_schematic_id

  machinename_workers_patch = { for w, ip in var.worker_nodes : w => yamlencode({
    apiVersion = "v1alpha1"
    kind       = "HostnameConfig"
    hostname   = w
    auto       = "off"
    })
  }

  machinename_workers_kubelet_patch = { for w, v in var.worker_nodes : w =>
    yamlencode({
      machine = merge({
        kubelet = {
          extraMounts = [
            {
              destination = "/var/lib/dind"
              source : "/var/mnt/dind"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/traefik"
              source : "/var/mnt/traefik"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/hermes-data"
              source : "/var/mnt/hermes-data"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/prometheus-data"
              source : "/var/mnt/prometheus-data"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/home-assistant-data"
              source : "/var/mnt/home-assistant-data"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/xiaozhi-mysql-data"
              source : "/var/mnt/xiaozhi-mysql-data"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/xiaozhi-server-data"
              source : "/var/mnt/xiaozhi-server-data"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/xiaozhi-server-model"
              source : "/var/mnt/xiaozhi-server-model"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
            {
              destination = "/var/lib/xiaozhi-web-uploadfile"
              source : "/var/mnt/xiaozhi-web-uploadfile"
              type    = "bind"
              options = ["bind", "rw", "rshared"]
            },
          ]
          extraArgs = {
            rotate-server-certificates = true
            address : "0.0.0.0"
            node-ip : v.ip
          }
        }
        }, v.machine_type == "arm64" ? {
        nodeTaints = {
          worker = "light:NoSchedule"
        }
      } : {})
    })
  }

  machinename_controlplane_patch = { for cp, ip in var.controlplane_nodes : cp =>
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "HostnameConfig"
      hostname   = cp
      auto       = "off"
    })
  }

  machinename_controlplane_kubelet_patch = { for cp, ip in var.controlplane_nodes : cp =>
    yamlencode({
      cluster = {
        controllerManager = { extraArgs = { "bind-address" = "0.0.0.0"
          }
        }
        scheduler = { extraArgs = { "bind-address" = "0.0.0.0"
          }
        }
      }
      machine = {
        certSANs = [
          "10.10.15.9",
          "10.10.15.10",
          "10.10.15.11",
          "athos.lan.skynet",
          "porthos.lan.skynet",
          "aramis.lan.skynet",
          "127.0.0.1",
          "skynet.cavaleiro.in",
          "skynet.internal.cavaleiro.in"
        ]
        kubelet = {
          extraArgs = {
            rotate-server-certificates = true
            address : "0.0.0.0"
            node-ip : ip
          }
        }
      }
    })
  }
  general_patch_base = {
    cluster = {
      proxy = { extraArgs = { "metrics-bind-address" = "0.0.0.0:10249" } }
    }
    machine = {
      features = {
        kubePrism = {
          enabled = true
          port    = 7445
        }
      }
      network = {
        interfaces = [{
          dhcp = true
        }]
      }
    }
  }

  general_patch_arch = {
    "arm64" = {
      install = {
        image = "factory.talos.dev/nocloud-installer/${local.schematic_id}:${var.talos_version}",
        disk  = "/dev/mmcblk0"
      }
      interface = "eth0"
    }
    "amd64" = {
      install = {
        image = "factory.talos.dev/nocloud-installer/${local.schematic_id_amd64}:${var.talos_version}",
        disk  = "/dev/nvme0n1"
      }
      interface = "enp0s31f6"
    }
  }

  general_patch = {
    for arch, config in local.general_patch_arch :
    arch => yamlencode(merge(
      local.general_patch_base,
      {
        machine = merge(
          local.general_patch_base.machine,
          {
            install = config.install
            network = {
              interfaces = [{
                interface = config.interface
                dhcp      = true
              }]
            }
          }
        )
      }
    ))
  }

}
