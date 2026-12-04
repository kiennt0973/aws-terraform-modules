mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock-role"
    }
  }

  mock_resource "aws_eks_cluster" {
    defaults = {
      identity = [{
        oidc = [{
          issuer = "https://oidc.eks.us-east-1.amazonaws.com/id/TEST"
        }]
      }]
    }
  }
}

variables {
  cluster_name = "test-eks"
  subnet_ids   = ["subnet-00000000000000001", "subnet-00000000000000002"]
}

run "managed_node_group_and_no_fargate_by_default" {
  command = plan

  assert {
    condition = (
      length(aws_eks_node_group.this) == 1 &&
      length(aws_eks_fargate_profile.this) == 0 &&
      length(aws_iam_role.fargate) == 0
    )
    error_message = "Defaults must keep the managed node group and create no Fargate resources."
  }
}

run "fargate_only_with_coredns_profile" {
  command = plan

  variables {
    enable_managed_node_group = false
    fargate_profiles = {
      kube-dns = {
        namespace = "kube-system"
        labels    = { "k8s-app" = "kube-dns" }
      }
    }
    addons = {
      coredns = {
        configuration_values = "{\"computeType\":\"Fargate\"}"
      }
    }
  }

  assert {
    condition = (
      length(aws_eks_node_group.this) == 0 &&
      output.node_group_arn == null &&
      keys(aws_eks_fargate_profile.this) == ["kube-dns"] &&
      one([for s in aws_eks_fargate_profile.this["kube-dns"].selector : s.namespace]) == "kube-system" &&
      one([for s in aws_eks_fargate_profile.this["kube-dns"].selector : s.labels])["k8s-app"] == "kube-dns"
    )
    error_message = "Fargate-only mode must drop the node group and create the requested Fargate profile."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.fargate[0].assume_role_policy).Statement[0].Principal.Service == "eks-fargate-pods.amazonaws.com" &&
      aws_eks_addon.after_compute["coredns"].configuration_values == "{\"computeType\":\"Fargate\"}"
    )
    error_message = "The Fargate pod execution role must trust eks-fargate-pods and CoreDNS must be configured for Fargate."
  }
}

run "additional_control_plane_security_group" {
  command = plan

  variables {
    security_group_ids = ["sg-0123456789abcdef0"]
  }

  assert {
    condition     = toset(aws_eks_cluster.this.vpc_config[0].security_group_ids) == toset(["sg-0123456789abcdef0"])
    error_message = "The EKS control-plane interfaces must include the supplied security group."
  }
}
