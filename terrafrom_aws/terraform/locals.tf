data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_caller_identity" "current" {}

data "aws_eks_cluster" "main" {
  name = aws_eks_cluster.main.name
}

data "aws_eks_cluster_auth" "main" {
  name = aws_eks_cluster.main.name
}

# Local values
locals {
  common_tags = {
    Environment = var.environment
    Project     = "microservices"
    ManagedBy   = "terraform"
    Owner       = "devops-team"
    CostCenter  = "engineering"
  }

  # Use first 2 AZs (can be made dynamic with var.az_count)
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Dynamic subnet configuration using for_each
  public_subnets = {
    for idx, az in local.azs :
    "public-${idx + 1}" => {
      cidr_block        = cidrsubnet(var.vpc_cidr, 8, idx + 1)
      availability_zone = az
      type              = "public"
      public            = true
    }
  }

  private_subnets = {
    for idx, az in local.azs :
    "private-${idx + 1}" => {
      cidr_block        = cidrsubnet(var.vpc_cidr, 8, idx + 10)
      availability_zone = az
      type              = "private"
      public            = false
    }
  }

  # Combine all subnets for unified management
  all_subnets = merge(local.public_subnets, local.private_subnets)

  # ECR repository name
  ecr_repository_name = "microservices-app"
}
