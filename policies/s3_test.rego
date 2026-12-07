package s3

import rego.v1

bucket_addr := "module.s3.aws_s3_bucket.this"

pab_addr := "module.s3.aws_s3_bucket_public_access_block.this"

enc_addr := "module.s3.aws_s3_bucket_server_side_encryption_configuration.this"

ver_addr := "module.s3.aws_s3_bucket_versioning.this"

good_bucket := {
	"bucket": "devotica-prod-documents",
	"force_destroy": false,
	"tags": {"ManagedBy": "devotica-terraform", "Module": "terraform-aws-s3"},
}

good_pab := {
	"block_public_acls": true,
	"block_public_policy": true,
	"ignore_public_acls": true,
	"restrict_public_buckets": true,
}

good_enc := {"rule": [{
	"bucket_key_enabled": true,
	"apply_server_side_encryption_by_default": [{"sse_algorithm": "aws:kms", "kms_master_key_id": "arn:aws:kms:ap-south-1:111122223333:key/mock"}],
}]}

good_ver := {"versioning_configuration": [{"status": "Enabled", "mfa_delete": "Disabled"}]}

rc(address, type, after) := {"address": address, "type": type, "mode": "managed", "change": {"after": after}}

# Full module plan; each argument is merged over the compliant values.
plan(bucket, pab, enc, ver) := {"resource_changes": [
	rc(bucket_addr, "aws_s3_bucket", object.union(good_bucket, bucket)),
	rc(pab_addr, "aws_s3_bucket_public_access_block", object.union(good_pab, pab)),
	rc(enc_addr, "aws_s3_bucket_server_side_encryption_configuration", object.union(good_enc, enc)),
	rc(ver_addr, "aws_s3_bucket_versioning", object.union(good_ver, ver)),
]}

compliant := plan({}, {}, {}, {})

test_compliant_plan_passes if {
	count(deny) == 0 with input as compliant
	count(warn) == 0 with input as compliant
}

test_deleted_resources_ignored if {
	count(deny) == 0 with input as {"resource_changes": [{"address": bucket_addr, "type": "aws_s3_bucket", "mode": "managed", "change": {"after": null}}]}
}

# Rule 1 — required tags
test_missing_managed_by_denied if {
	deny == {sprintf("DENY: %v — missing required tag: ManagedBy.", [bucket_addr])} with input as plan({"tags": {"Module": "terraform-aws-s3"}}, {}, {}, {})
}

test_missing_module_denied if {
	deny == {sprintf("DENY: %v — missing required tag: Module.", [bucket_addr])} with input as plan({"tags": {"ManagedBy": "devotica-terraform"}}, {}, {}, {})
}

test_tags_attribute_absent_denied if {
	count(deny) == 2 with input as {"resource_changes": [rc(bucket_addr, "aws_s3_bucket", object.remove(good_bucket, ["tags"]))]}
}

# Rule 2 — public access block, one test per setting
test_block_public_acls_false_denied if {
	deny == {sprintf("DENY: %v — block_public_acls must be true (OPA 02_no_public_s3)", [pab_addr])} with input as plan({}, {"block_public_acls": false}, {}, {})
}

test_block_public_policy_false_denied if {
	deny == {sprintf("DENY: %v — block_public_policy must be true (OPA 02_no_public_s3)", [pab_addr])} with input as plan({}, {"block_public_policy": false}, {}, {})
}

test_ignore_public_acls_false_denied if {
	deny == {sprintf("DENY: %v — ignore_public_acls must be true (OPA 02_no_public_s3)", [pab_addr])} with input as plan({}, {"ignore_public_acls": false}, {}, {})
}

test_restrict_public_buckets_false_denied if {
	deny == {sprintf("DENY: %v — restrict_public_buckets must be true (OPA 02_no_public_s3)", [pab_addr])} with input as plan({}, {"restrict_public_buckets": false}, {}, {})
}

test_public_access_setting_absent_denied if {
	count(deny) == 1 with input as {"resource_changes": [rc(pab_addr, "aws_s3_bucket_public_access_block", object.remove(good_pab, ["restrict_public_buckets"]))]}
}

# Rule 3 — SSE-KMS
test_sse_s3_denied if {
	enc := {"rule": [{"apply_server_side_encryption_by_default": [{"sse_algorithm": "AES256"}]}]}
	deny == {sprintf("DENY: %v — SSE algorithm must be aws:kms, not AES256 (OPA 03_encryption_required)", [enc_addr])} with input as plan({}, {}, enc, {})
}

test_dsse_kms_allowed if {
	enc := {"rule": [{"apply_server_side_encryption_by_default": [{"sse_algorithm": "aws:kms:dsse"}]}]}
	count(deny) == 0 with input as plan({}, {}, enc, {})
}

test_no_default_encryption_rule_denied if {
	deny == {sprintf("DENY: %v — no default encryption rule configured (OPA 03_encryption_required)", [enc_addr])} with input as plan({}, {}, {"rule": []}, {})
}

# Rule 4 — versioning
test_versioning_suspended_denied if {
	deny == {sprintf("DENY: %v — versioning must be enabled.", [ver_addr])} with input as plan({}, {}, {}, {"versioning_configuration": [{"status": "Suspended"}]})
}

test_versioning_block_absent_denied if {
	count(deny) == 1 with input as {"resource_changes": [rc(ver_addr, "aws_s3_bucket_versioning", {})]}
}

# Advisory — force_destroy
test_force_destroy_warns if {
	warn == {sprintf("WARN: %v — force_destroy = true. This will delete all objects when the bucket is destroyed. NEVER use in prod.", [bucket_addr])} with input as plan({"force_destroy": true}, {}, {}, {})
	count(deny) == 0 with input as plan({"force_destroy": true}, {}, {}, {})
}
