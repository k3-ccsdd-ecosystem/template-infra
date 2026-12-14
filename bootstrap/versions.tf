terraform {
  # S3 backend の use_lockfile（S3 のロックファイルによるロック）を使う。版は構成規約（CLAUDE.md）と同じ
  required_version = ">= 1.14, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.name_prefix
      ManagedBy = "terraform"
      Stack     = "bootstrap"
    }
  }
}
