# Integration tests — apply + assert + destroy.
# Requires real AWS credentials. Triggered via workflow_dispatch on integration.yml.
# The region comes from the AWS_REGION environment variable.
# Run manually: AWS_REGION=<region> terraform test -filter=tests/integration.tftest.hcl
#
# No account ID, ARN or resource name is hardcoded: the "setup" run creates an
# ephemeral KMS key (tests/setup) and the bucket name is derived from it.
# Values that depend on the account are passed per run, never at file level.

provider "aws" {}

variables {
  force_destroy = true # allow cleanup after test
  tags = {
    Environment = "dev"
    Ephemeral   = "true"
  }
}

run "setup" {
  command = apply

  module {
    source = "./tests/setup"
  }
}

run "apply_and_assert" {
  command = apply

  variables {
    name        = run.setup.bucket_name
    kms_key_arn = run.setup.key_arn
  }

  assert {
    condition     = aws_s3_bucket.this.id != ""
    error_message = "S3 bucket was not created."
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true
    error_message = "Public access must be blocked."
  }
  assert {
    condition     = tolist(aws_s3_bucket_server_side_encryption_configuration.this.rule)[0].apply_server_side_encryption_by_default[0].sse_algorithm == "aws:kms"
    error_message = "Encryption must be aws:kms."
  }
  assert {
    condition     = tolist(aws_s3_bucket_server_side_encryption_configuration.this.rule)[0].apply_server_side_encryption_by_default[0].kms_master_key_id == run.setup.key_arn
    error_message = "The bucket must use the test key."
  }
  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be enabled."
  }
}
