# Integration-test fixture: a throwaway KMS key for the bucket under test, so the
# test never references an existing account, key or bucket. Created by the first
# run in tests/integration.tftest.hcl and destroyed after the test (the key is
# scheduled for deletion after the 7-day minimum window).

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.44, < 7.0"
    }
  }
}

resource "aws_kms_key" "this" {
  #checkov:skip=CKV2_AWS_64:Ephemeral integration-test key; the AWS default key policy (account root) is intended and the key is deleted after the test.
  description             = "terraform-aws-s3 integration test key (ephemeral)"
  enable_key_rotation     = true
  deletion_window_in_days = 7

  tags = {
    Environment = "dev"
    Ephemeral   = "true"
  }
}

output "key_arn" {
  description = "ARN of the ephemeral test key."
  value       = aws_kms_key.this.arn
}

# Bucket names are global: derive a unique one from the new key ID instead of
# hardcoding a name.
output "bucket_name" {
  description = "Unique bucket name for this test run."
  value       = "integ-s3-${substr(aws_kms_key.this.key_id, 0, 8)}"
}
