output "disk_image_url" {
  value = data.talos_image_factory_urls.this.urls.disk_image
}

output "schematic_id" {
  value = talos_image_factory_schematic.this.id
}


output "amd64_disk_image_url" {
  value = data.talos_image_factory_urls.amd64.urls.disk_image
}

output "amd64_schematic_id" {
  value = talos_image_factory_schematic.amd64.id
}
