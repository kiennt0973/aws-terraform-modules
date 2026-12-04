variable "cluster_name" {
  description = "Name of the EKS cluster and its managed node group."
  type        = string

  validation {
    condition     = length(var.cluster_name) > 0 && length(var.cluster_name) <= 49
    error_message = "cluster_name must be between 1 and 49 characters so generated IAM role and node group names fit AWS limits."
  }
}

variable "cluster_version" {
  description = "Kubernetes version for the cluster. When null, AWS selects the default supported version."
  type        = string
  default     = null
}

variable "subnet_ids" {
  description = "Private subnet IDs for the EKS control plane and managed node group. Provide subnets in at least two Availability Zones."
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "subnet_ids must contain at least two distinct subnet IDs."
  }
}

variable "security_group_ids" {
  description = "Additional security groups to attach to EKS control-plane network interfaces; EKS also creates its own cluster security group."
  type        = list(string)
  default     = []
}

variable "endpoint_private_access" {
  description = "Whether the EKS Kubernetes API server endpoint is reachable from within the VPC."
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Whether the EKS Kubernetes API server endpoint is reachable from the internet. At least one of endpoint_private_access or endpoint_public_access must be true."
  type        = bool
  default     = false

  validation {
    condition     = var.endpoint_private_access || var.endpoint_public_access
    error_message = "At least one of endpoint_private_access or endpoint_public_access must be true."
  }
}

variable "cluster_log_types" {
  description = "EKS control plane log types to send to CloudWatch Logs."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for log_type in var.cluster_log_types :
      contains(["api", "audit", "authenticator", "controllerManager", "scheduler"], log_type)
    ])
    error_message = "cluster_log_types can contain only EKS-supported control plane log types."
  }
}

variable "node_group_instance_types" {
  description = "EC2 instance types for the managed node group."
  type        = list(string)
  default     = ["t3.medium"]

  validation {
    condition     = length(var.node_group_instance_types) > 0
    error_message = "node_group_instance_types must contain at least one instance type."
  }
}

variable "enable_managed_node_group" {
  description = "Whether to create the EKS managed EC2 node group. When false, provide Fargate profiles or other compute capacity for workloads."
  type        = bool
  default     = true
}

variable "node_group_capacity_type" {
  description = "Capacity type for the managed node group."
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_group_capacity_type)
    error_message = "node_group_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "node_group_scaling_config" {
  description = "Desired, minimum, and maximum node counts for the managed node group."
  type = object({
    desired_size = number
    min_size     = number
    max_size     = number
  })
  default = {
    desired_size = 1
    min_size     = 1
    max_size     = 2
  }

  validation {
    condition = (
      var.node_group_scaling_config.min_size >= 0 &&
      var.node_group_scaling_config.min_size <= var.node_group_scaling_config.desired_size &&
      var.node_group_scaling_config.desired_size <= var.node_group_scaling_config.max_size
    )
    error_message = "node_group_scaling_config must satisfy min_size <= desired_size <= max_size."
  }
}

variable "irsa_roles" {
  description = "IAM role name => one trusted Kubernetes namespace/service account and its AWS permission policies. Service accounts are managed by the caller."
  type = map(object({
    namespace            = string
    service_account_name = string
    managed_policy_arns  = optional(list(string), [])
    inline_policies      = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for name, role in var.irsa_roles :
      can(regex("^[A-Za-z0-9_+=,.@-]{1,64}$", name)) &&
      length(role.namespace) <= 63 &&
      can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", role.namespace)) &&
      length(role.service_account_name) <= 253 &&
      alltrue([
        for label in split(".", role.service_account_name) :
        length(label) <= 63 && can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", label))
      ])
    ])
    error_message = "IRSA keys must be valid IAM role names (1-64 characters); namespace and service_account_name must be exact Kubernetes names without wildcards."
  }
}

variable "fargate_profiles" {
  description = "Fargate profile name => Kubernetes namespace and optional pod labels that select pods to run on Fargate. Uses subnet_ids, which must be private."
  type = map(object({
    namespace = string
    labels    = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for name, profile in var.fargate_profiles :
      can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,62}$", name)) && length(profile.namespace) > 0
    ])
    error_message = "Fargate profile names must be 1-63 characters of letters, digits, hyphens, or underscores, and each namespace must be set."
  }
}

variable "addons" {
  description = "Managed add-on name => optional pinned version, IRSA role name from irsa_roles, and JSON configuration_values (for example {\"computeType\":\"Fargate\"} for coredns). Every defined entry is created. Omitted versions use the EKS default compatible version."
  type = map(object({
    addon_version             = optional(string)
    service_account_role_name = optional(string)
    configuration_values      = optional(string)
  }))
  default = {}
}

variable "tags" {
  description = "Additional tags applied to EKS and IAM resources."
  type        = map(string)
  default     = {}
}
