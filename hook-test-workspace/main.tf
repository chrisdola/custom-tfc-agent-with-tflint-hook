terraform {
  required_version = ">= 1.10.0"
  cloud {

    ## Replace with your organization name
    organization = "chrisl"

    workspaces {
      ## Replace with your workspace name
      name = "hooks-test"
    }
  }
  required_providers {
    external = {
      source  = "hashicorp/external"
      version = "2.3.5"
    }
  }
}

data "external" "env" {
  program = ["bash", "${path.module}/get-env.sh"]
}

output "env" {
  value = data.external.env.result
}


