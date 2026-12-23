output "s3_gateway_endpoint_id" {
  value = contains(keys(aws_vpc_endpoint.gateway), "s3") ? aws_vpc_endpoint.gateway["s3"].id : null
}

output "gateway_endpoint_ids" {
  value = { for k, v in aws_vpc_endpoint.gateway : k => v.id }
}

output "interface_endpoint_ids" {
  value = { for k, v in aws_vpc_endpoint.interface : k => v.id }
}
