# output "bucket_name" {
#   value = module.s3.bucket_name
# }

# output "bucket_arn" {
#   value = module.s3.bucket_arn
# }

output "server_instance_id" {
  value = module.server.instance_id
}

output "server_private_ip" {
  value = module.server.private_ip
}

output "server_public_ip" {
  value = module.server.public_ip
}
