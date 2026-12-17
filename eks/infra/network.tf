module "network" {
  source = "git::https://github.com/SakuraSher/networkmodule.git//infra/module/networking?ref=feb98a353bb3a7b193534dcf08b97d39c590b5dd"
  ##source = "SakuraSher/networkmodule.git//infra/module/networking"
  ##version ="1.01"

  vpcname = var.vpcname
  default_tags = {
    Environment = var.environment
    Project     = var.project
    Name = var.vpcname
  }
  env                     = var.environment
  cidr_block              = "10.0.0.0/16"
  neednatgateway          = true
  need_single_nat_gateway = true
  enable_dns_hostname     = true
  enable_dns_support      = true
  
}