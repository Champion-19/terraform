terraform {
  backend "s3" {
    bucket       = "terraform-state-bucket-demo19-469117052106-us-east-1-an"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}
