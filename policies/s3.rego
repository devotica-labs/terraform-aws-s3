# OPA policy for terraform-aws-s3
# Enforces fintech-grade S3 security defaults. All rules are DENY except the
# force_destroy advisory (WARN). Evaluate against `terraform show -json` output:
#   conftest test plan.json --policy policies --namespace s3
#
# Moved from .opa/s3.rego in v1.3.0 (package main -> s3, rego.v1 syntax).
# Rules target the standalone S3 resources (aws_s3_bucket_versioning,
# aws_s3_bucket_public_access_block, ...) — in AWS provider v4+ the inline
# versioning / encryption / public-access attributes on aws_s3_bucket are not
# where the module configures them.

package s3

import rego.v1

required_tags := {"ManagedBy", "Module"}

# KMS-backed algorithms: SSE-KMS and dual-layer DSSE-KMS.
kms_algorithms := {"aws:kms", "aws:kms:dsse"}

resources_of(type) := [rc |
	some rc in input.resource_changes
	rc.mode == "managed"
	rc.type == type
	rc.change.after != null
]

s3_buckets := resources_of("aws_s3_bucket")

public_access_blocks := resources_of("aws_s3_bucket_public_access_block")

encryption_configs := resources_of("aws_s3_bucket_server_side_encryption_configuration")

versioning_configs := resources_of("aws_s3_bucket_versioning")

# ---------------------------------------------------------------------------
# Rule 1: Mandatory tags on S3 bucket
# ---------------------------------------------------------------------------
deny contains msg if {
	some bucket in s3_buckets
	some tag in required_tags
	not object.get(object.get(bucket.change.after, "tags", {}), tag, null)
	msg := sprintf("DENY: %v — missing required tag: %v.", [bucket.address, tag])
}

# ---------------------------------------------------------------------------
# Rule 2: Public access must be fully blocked (all four settings).
# A missing attribute is treated as not blocked.
# ---------------------------------------------------------------------------
public_access_settings := ["block_public_acls", "block_public_policy", "ignore_public_acls", "restrict_public_buckets"]

deny contains msg if {
	some pab in public_access_blocks
	some setting in public_access_settings
	object.get(pab.change.after, setting, false) != true
	msg := sprintf("DENY: %v — %v must be true (OPA 02_no_public_s3)", [pab.address, setting])
}

# ---------------------------------------------------------------------------
# Rule 3: SSE-KMS encryption required — no SSE-S3 (AES256) in fintech
# ---------------------------------------------------------------------------
deny contains msg if {
	some enc in encryption_configs
	some rule in object.get(enc.change.after, "rule", [])
	some sse_default in object.get(rule, "apply_server_side_encryption_by_default", [])
	not object.get(sse_default, "sse_algorithm", null) in kms_algorithms
	msg := sprintf("DENY: %v — SSE algorithm must be aws:kms, not AES256 (OPA 03_encryption_required)", [enc.address])
}

deny contains msg if {
	some enc in encryption_configs
	count([d |
		some rule in object.get(enc.change.after, "rule", [])
		some d in object.get(rule, "apply_server_side_encryption_by_default", [])
	]) == 0
	msg := sprintf("DENY: %v — no default encryption rule configured (OPA 03_encryption_required)", [enc.address])
}

# ---------------------------------------------------------------------------
# Rule 4: Versioning must be enabled
# ---------------------------------------------------------------------------
deny contains msg if {
	some ver in versioning_configs
	status := object.get(object.get(object.get(ver.change.after, "versioning_configuration", []), 0, {}), "status", null)
	status != "Enabled"
	msg := sprintf("DENY: %v — versioning must be enabled.", [ver.address])
}

# ---------------------------------------------------------------------------
# Advisory: force_destroy must never be true in prod — warn loudly
# ---------------------------------------------------------------------------
warn contains msg if {
	some bucket in s3_buckets
	object.get(bucket.change.after, "force_destroy", false) == true
	msg := sprintf(
		"WARN: %v — force_destroy = true. This will delete all objects when the bucket is destroyed. NEVER use in prod.",
		[bucket.address],
	)
}
