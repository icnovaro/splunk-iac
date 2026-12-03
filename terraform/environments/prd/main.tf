module "em_api" {
  source = "../../modules/em_api"

  environment = "prd"
  index_name  = "em_api_prd"
}
