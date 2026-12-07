module "network" {
  source = "git::https://github.com/SakuraSher/networkmodule.git//infra/module/networking?ref=3b58724a0dc9336deced3ddcfabdb6bcf60a74b7"
  ##source = "SakuraSher/networkmodule.git//infra/module/networking"
  ##version ="1.01"

  vpcname = var.vpcname
  default_tags = {
    Environment = var.environment
    Project     = var.project
  }
  env                     = var.environment
  cidr_block              = "10.0.0.0/16"
  neednatgateway          = true
  need_single_nat_gateway = true
  enable_dns_hostname     = true
  enable_dns_support      = true
}