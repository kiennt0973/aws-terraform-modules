mock_provider "aws" {}

variables {
  vpc_id             = "vpc-00000000000000001"
  region             = "us-east-1"
  route_table_ids    = ["rtb-00000000000000001"]
  subnet_ids         = ["subnet-00000000000000001"]
  security_group_ids = ["sg-00000000000000001"]
}

run "no_services_by_default" {
  command = plan

  assert {
    condition     = length(aws_vpc_endpoint.gateway) == 0 && length(aws_vpc_endpoint.interface) == 0 && output.s3_gateway_endpoint_id == null
    error_message = "No endpoints should be created unless services are selected."
  }
}

run "selected_services" {
  command = plan

  variables {
    gateway_services   = ["s3", "dynamodb"]
    interface_services = ["elasticfilesystem"]
  }

  assert {
    condition = (
      length(aws_vpc_endpoint.gateway) == 2 &&
      aws_vpc_endpoint.gateway["s3"].service_name == "com.amazonaws.us-east-1.s3" &&
      aws_vpc_endpoint.gateway["dynamodb"].service_name == "com.amazonaws.us-east-1.dynamodb" &&
      length(aws_vpc_endpoint.interface) == 1 &&
      aws_vpc_endpoint.interface["elasticfilesystem"].service_name == "com.amazonaws.us-east-1.elasticfilesystem"
    )
    error_message = "Only the selected gateway and interface services should be created."
  }
}

run "without_s3" {
  command = plan

  variables {
    gateway_services = ["dynamodb"]
  }

  assert {
    condition     = length(aws_vpc_endpoint.gateway) == 1 && output.s3_gateway_endpoint_id == null
    error_message = "Selecting another gateway service must not create an S3 endpoint."
  }
}
