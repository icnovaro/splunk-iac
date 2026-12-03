module "em_api" {
  source = "../../modules/em_api"

  environment = "dev"
  index_name  = "em_api_dev"
}
