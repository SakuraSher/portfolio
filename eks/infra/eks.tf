module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = "${var.vpcname}cluster"
  kubernetes_version = "1.35"
  upgrade_policy ={
    support_type = "STANDARD"
  }
  addons = {
    coredns = {}
    # eks-pod-identity-agent = {
    #   before_compute = true
    # }
    kube-proxy = {}
    vpc-cni = {
      before_compute = true
    }
  }

  # Optional you need this to be able to access the cluster say from your local machine or from a bastion host
  endpoint_public_access = true

  # Optional: Adds the current caller identity as an administrator via cluster access entry
  enable_cluster_creator_admin_permissions = true

  vpc_id                   = module.network.vpc_id
  subnet_ids               = module.network.private_subnet_ids
  control_plane_subnet_ids = module.network.private_subnet_ids

  # EKS Managed Node Group(s)
  eks_managed_node_groups = {
    nodegroup = {
      # Starting on 1.30, AL2023 is the default AMI type for EKS managed node groups
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.medium"]

      min_size     = 1
      max_size     = 2
      desired_size = 1
    }
  }

  tags = {
    Environment = var.environment
    Terraform   = "true"
  }
  
}