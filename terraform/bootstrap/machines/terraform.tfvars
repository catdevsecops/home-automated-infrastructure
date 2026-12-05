cluster_name       = "skynet"
cluster_endpoint   = "https://skynet.cavaleiro.in:6443"
controlplane_nodes = { "athos" : "10.10.15.9", "porthos" : "10.10.15.10", "aramis" : "10.10.15.11" }
worker_nodes = {
  "dartagnan" : { ip : "10.10.15.12", machine_type : "arm64" },
  "ana" : { ip : "10.10.15.13", machine_type : "amd64" }
}
