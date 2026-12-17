# Unit tests — plan only, no AWS credentials needed
# Mock provider so tests run in CI without OIDC. Mock values live in
# tests/mocks/aws.tfmock.hcl.

mock_provider "aws" {
  source = "./tests/mocks"
}

variables {
  name        = "test-bucket"
  kms_key_arn = "arn:aws:kms:xx-example-1:111122223333:key/mrk-test"
  tags        = { Environment = "dev" }
}

# Test 1: Bucket created with correct name
run "bucket_name" {
  command = plan
  assert {
    condition     = aws_s3_bucket.this.bucket == "test-bucket"
    error_message = "bucket name must match var.name"
  }
}

# Test 2: Public access fully blocked
run "public_access_blocked" {
  command = plan
  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true
    error_message = "block_public_acls must be true"
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_policy == true
    error_message = "block_public_policy must be true"
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.this.ignore_public_acls == true
    error_message = "ignore_public_acls must be true"
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.this.restrict_public_buckets == true
    error_message = "restrict_public_buckets must be true"
  }
}

# Test 3: KMS encryption configured
# Fix: rule is a set — use tolist() to index by position
run "kms_encryption" {
  command = plan
  assert {
    condition = tolist(
      aws_s3_bucket_server_side_encryption_configuration.this.rule
    )[0].apply_server_side_encryption_by_default[0].sse_algorithm == "aws:kms"
    error_message = "SSE algorithm must be aws:kms"
  }
  assert {
    condition = tolist(
      aws_s3_bucket_server_side_encryption_configuration.this.rule
    )[0].apply_server_side_encryption_by_default[0].kms_master_key_id == "arn:aws:kms:xx-example-1:111122223333:key/mrk-test"
    error_message = "KMS key ARN must match var.kms_key_arn"
  }
}

# Test 4: Bucket key enabled by default (cost saving)
run "bucket_key_enabled" {
  command = plan
  assert {
    condition = tolist(
      aws_s3_bucket_server_side_encryption_configuration.this.rule
    )[0].bucket_key_enabled == true
    error_message = "bucket_key_enabled must default to true"
  }
}

# Test 5: Versioning enabled by default
run "versioning_enabled" {
  command = plan
  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "versioning must be Enabled by default"
  }
}

# Test 6: Versioning disabled when set to false
run "versioning_disabled" {
  command = plan
  variables {
    versioning_enabled = false
  }
  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Suspended"
    error_message = "versioning must be Suspended when versioning_enabled = false"
  }
}

# Test 7: Force destroy is false by default
run "force_destroy_default_false" {
  command = plan
  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "force_destroy must default to false"
  }
}

# Test 8: No replication role when replication disabled
run "no_replication_by_default" {
  command = plan
  assert {
    condition     = length(aws_iam_role.replication) == 0
    error_message = "replication IAM role must not be created when replication_enabled = false"
  }
}

# Test 9: No logging by default
run "no_logging_by_default" {
  command = plan
  assert {
    condition     = length(aws_s3_bucket_logging.this) == 0
    error_message = "logging must not be created when logging_target_bucket is empty"
  }
}

# Test 10: Logging created when target bucket provided
run "logging_when_target_set" {
  command = plan
  variables {
    logging_target_bucket = "my-log-bucket"
  }
  assert {
    condition     = length(aws_s3_bucket_logging.this) == 1
    error_message = "logging must be created when logging_target_bucket is set"
  }
}

# Test 11: ACLs disabled by default
run "ownership_controls_created_by_default" {
  command = plan
  assert {
    condition     = aws_s3_bucket_ownership_controls.this.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "Ownership controls must default to BucketOwnerEnforced."
  }
}

# Test 12: Module tags win over caller tags
run "module_tags_cannot_be_overridden" {
  command = plan
  variables {
    tags = {
      Environment = "dev"
      ManagedBy   = "attacker"
      Module      = "attacker"
      custom      = "my-value"
    }
  }
  assert {
    condition     = aws_s3_bucket.this.tags["ManagedBy"] == "devotica-terraform"
    error_message = "ManagedBy tag must not be overridable by var.tags."
  }
  assert {
    condition     = aws_s3_bucket.this.tags["Module"] == "terraform-aws-s3"
    error_message = "Module tag must not be overridable by var.tags."
  }
  assert {
    condition     = aws_s3_bucket.this.tags["custom"] == "my-value"
    error_message = "Custom caller tags must pass through."
  }
}

# Test 13: Advisory check fires when ACLs are re-enabled
run "acls_disabled_check_fires_on_object_writer" {
  command = plan
  variables {
    object_ownership = "ObjectWriter"
  }
  expect_failures = [check.acls_disabled]
}

# Test 14: Legacy ownership value is passed through (check still warns)
run "object_ownership_override_applied" {
  command = plan
  variables {
    object_ownership = "BucketOwnerPreferred"
  }
  assert {
    condition     = aws_s3_bucket_ownership_controls.this.rule[0].object_ownership == "BucketOwnerPreferred"
    error_message = "object_ownership must be passed through to the ownership controls."
  }
  expect_failures = [check.acls_disabled]
}

# Test 15: Invalid ownership value refused
run "object_ownership_rejects_invalid_value" {
  command = plan
  variables {
    object_ownership = "BucketOwnerOnly"
  }
  expect_failures = [var.object_ownership]
}

# Test 16: Bucket policy keeps DenyNonTLS and adds the TLS 1.2 floor.
# The policy JSON comes from a mocked data source, so the statement inputs are
# asserted on the data source itself.
run "bucket_policy_enforces_tls_1_2" {
  command = plan
  assert {
    condition     = toset([for st in data.aws_iam_policy_document.tls_only.statement : st.sid]) == toset(["DenyNonTLS", "DenyWeakTLS"])
    error_message = "Bucket policy must contain both DenyNonTLS and DenyWeakTLS."
  }
  assert {
    condition = anytrue([
      for st in data.aws_iam_policy_document.tls_only.statement : st.sid == "DenyWeakTLS" && st.effect == "Deny" && anytrue([
        for c in st.condition : c.test == "NumericLessThan" && c.variable == "s3:TlsVersion" && toset(c.values) == toset(["1.2"])
      ])
    ])
    error_message = "DenyWeakTLS must deny s3:TlsVersion NumericLessThan 1.2."
  }
}

# ---------------------------------------------------------------------------
# kms_key_arn — any AWS partition
# ---------------------------------------------------------------------------
run "kms_key_arn_gov_partition_allowed" {
  command = plan
  variables {
    kms_key_arn = "arn:aws-us-gov:kms:xx-example-1:111122223333:key/mrk-test"
  }
  assert {
    condition = tolist(
      aws_s3_bucket_server_side_encryption_configuration.this.rule
    )[0].apply_server_side_encryption_by_default[0].kms_master_key_id == "arn:aws-us-gov:kms:xx-example-1:111122223333:key/mrk-test"
    error_message = "An arn:aws-us-gov:kms: key must be accepted."
  }
}

run "kms_key_arn_cn_partition_allowed" {
  command = plan
  variables {
    kms_key_arn = "arn:aws-cn:kms:xx-example-1:111122223333:key/mrk-test"
  }
  assert {
    condition = tolist(
      aws_s3_bucket_server_side_encryption_configuration.this.rule
    )[0].apply_server_side_encryption_by_default[0].kms_master_key_id == "arn:aws-cn:kms:xx-example-1:111122223333:key/mrk-test"
    error_message = "An arn:aws-cn:kms: key must be accepted."
  }
}

run "reject_kms_key_arn_other_service" {
  command = plan
  variables {
    kms_key_arn = "arn:aws:iam::111122223333:role/example-role"
  }
  expect_failures = [var.kms_key_arn]
}

run "reject_kms_key_arn_bare_key_id" {
  command = plan
  variables {
    kms_key_arn = "mrk-test"
  }
  expect_failures = [var.kms_key_arn]
}

# ---------------------------------------------------------------------------
# Environment tag — validation on var.tags
# ---------------------------------------------------------------------------
run "reject_environment_production" {
  command = plan
  variables {
    tags = { Environment = "production" }
  }
  expect_failures = [var.tags]
}

run "reject_missing_environment_tag" {
  command = plan
  variables {
    tags = { Project = "example" }
  }
  expect_failures = [var.tags]
}

run "environment_dev_allowed" {
  command = plan
  variables {
    tags = { Environment = "dev" }
  }
  assert {
    condition     = aws_s3_bucket.this.tags["Environment"] == "dev"
    error_message = "Environment = dev must be accepted and applied."
  }
}

run "environment_stage_allowed" {
  command = plan
  variables {
    tags = { Environment = "stage" }
  }
  assert {
    condition     = aws_s3_bucket.this.tags["Environment"] == "stage"
    error_message = "Environment = stage must be accepted and applied."
  }
}

run "environment_prod_allowed" {
  command = plan
  variables {
    tags = { Environment = "prod" }
  }
  assert {
    condition     = aws_s3_bucket.this.tags["Environment"] == "prod"
    error_message = "Environment = prod must be accepted and applied."
  }
}
