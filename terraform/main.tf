# ==============================================================
# Jerney EKS Cluster - Auto Mode
# ==============================================================

data "aws_availability_zones" "available" {
  # Pin AZs by zone ID (stable across accounts, unlike AZ names which are
  # account-mapped) - CKV_AWS_394. Defaults are us-east-1 zone IDs that
  # support EKS; override var.availability_zone_ids when changing region.
  filter {
    name   = "zone-id"
    values = var.availability_zone_ids
  }

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 3)
}

# ---- VPC ----
module "vpc" {
  #checkov:skip=CKV_TF_1:Official terraform-aws-modules registry module, version-pinned (~> 5.0); commit-hash pinning applies to git sources, not registry modules
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  private_subnets = [for k, v in local.azs : cidrsubnet(var.vpc_cidr, 4, k)]
  public_subnets  = [for k, v in local.azs : cidrsubnet(var.vpc_cidr, 8, k + 48)]

  enable_nat_gateway = true
  single_nat_gateway = true # Cost-saving for dev; use one per AZ for prod

  # Tags required for EKS Auto Mode to discover subnets
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}

# ---- EKS Cluster (Auto Mode) ----
module "eks" {
  #checkov:skip=CKV_TF_1:Official terraform-aws-modules registry module, version-pinned (~> 20.31); commit-hash pinning applies to git sources, not registry modules
  #checkov:skip=CKV_AWS_39:Public EKS endpoint intentional for dev kubectl access; private endpoint also enabled, restrict public_access_cidrs for prod
  #checkov:skip=CKV_AWS_58:Secrets envelope encryption enabled via cluster_encryption_config below; check cannot see through the module input
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.31"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Auto Mode — EKS manages node groups, kube-proxy, CoreDNS, etc.
  cluster_compute_config = {
    enabled    = true
    node_pools = ["general-purpose", "system"]
  }

  # Networking
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Security: enable private endpoint, public for initial kubectl access
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true

  # Auth mode required for Auto Mode
  authentication_mode = "API"

  # Security: envelope encryption for secrets at rest
  cluster_encryption_config = {
    resources = ["secrets"]
  }

  # Security: enable logging
  cluster_enabled_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  # Allow current caller (your IAM user/role) to manage the cluster
  enable_cluster_creator_admin_permissions = true
}
