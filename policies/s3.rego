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

# Matches the validation on var.tags in variables.tf.
allowed_environments := {"dev", "stage", "prod"}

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

# A value only known at apply is left out of change.after and marked true in
# change.after_unknown, either at the attribute itself or at a parent (a nested
# block can be unknown as a whole). `path` is an attribute path such as
# ["versioning_configuration", 0, "status"]. A missing or null attribute that is
# NOT marked unknown is genuinely unset.
unknown(rc, path) if {
	some i in numbers.range(1, count(path))
	object.get(object.get(rc.change, "after_unknown", {}), array.slice(path, 0, i), false) == true
}

# Any unknown tag value makes the whole tags map unknown in plan JSON; a single tag
# can also be marked unknown on its own.
tag_unknown(rc, tag) if unknown(rc, ["tags", tag])

# AWS provider 6.x can report boolean flags as strings in plan JSON. Accept both forms.
flag_true(after, attr) if object.get(after, attr, null) in {true, "true"}

# A tag counts as set only when it is a non-empty string. `not object.get(..., null)`
# would never fire: null is a value in Rego, not false.
tag_set(after, tag) if {
	value := object.get(object.get(after, "tags", {}), tag, null)
	is_string(value)
	value != ""
}

# ---------------------------------------------------------------------------
# Rule 1: Mandatory tags on S3 bucket. ManagedBy and Module are module
# constants, so a tag that is only known at apply counts as set.
# ---------------------------------------------------------------------------
deny contains msg if {
	some bucket in s3_buckets
	some tag in required_tags
	not tag_set(bucket.change.after, tag)
	not tag_unknown(bucket, tag)
	msg := sprintf("DENY: %v — missing required tag: %v.", [bucket.address, tag])
}

# ---------------------------------------------------------------------------
# Rule 2: Public access must be fully blocked (all four settings), true or
# "true". A missing attribute is treated as not blocked. The module hardcodes all
# four to true, so a value only known at apply is not denied.
# ---------------------------------------------------------------------------
public_access_settings := ["block_public_acls", "block_public_policy", "ignore_public_acls", "restrict_public_buckets"]

deny contains msg if {
	some pab in public_access_blocks
	some setting in public_access_settings
	not flag_true(pab.change.after, setting)
	not unknown(pab, [setting])
	msg := sprintf("DENY: %v — %v must be true (OPA 02_no_public_s3)", [pab.address, setting])
}

# ---------------------------------------------------------------------------
# Rule 3: SSE-KMS encryption required — no SSE-S3 (AES256) in fintech. The module
# hardcodes sse_algorithm = "aws:kms" and the default-encryption block, so values
# only known at apply are not denied.
# ---------------------------------------------------------------------------
deny contains msg if {
	some enc in encryption_configs
	some i, rule in object.get(enc.change.after, "rule", [])
	some j, sse_default in object.get(rule, "apply_server_side_encryption_by_default", [])
	not object.get(sse_default, "sse_algorithm", null) in kms_algorithms
	not unknown(enc, ["rule", i, "apply_server_side_encryption_by_default", j, "sse_algorithm"])
	msg := sprintf("DENY: %v — SSE algorithm must be aws:kms, not AES256 (OPA 03_encryption_required)", [enc.address])
}

deny contains msg if {
	some enc in encryption_configs
	not unknown(enc, ["rule"])
	count([d |
		some rule in object.get(enc.change.after, "rule", [])
		some d in object.get(rule, "apply_server_side_encryption_by_default", [])
	]) == 0
	msg := sprintf("DENY: %v — no default encryption rule configured (OPA 03_encryption_required)", [enc.address])
}

# ---------------------------------------------------------------------------
# Rule 4: Versioning must be enabled. Callers may set versioning_enabled = false
# and nothing in the module enforces it at apply, so an unknown status is still
# denied. The status is read with a path: object.get on the versioning_configuration
# array itself is a type error in OPA 1.x, which left this rule undefined.
# ---------------------------------------------------------------------------
deny contains msg if {
	some ver in versioning_configs
	status := object.get(ver.change.after, ["versioning_configuration", 0, "status"], null)
	status != "Enabled"
	msg := sprintf("DENY: %v — versioning must be enabled.", [ver.address])
}

# ---------------------------------------------------------------------------
# Advisory: force_destroy must never be true in prod — warn loudly. true or
# "true"; a value only known at apply also warns (nothing enforces false).
# ---------------------------------------------------------------------------
warn contains msg if {
	some bucket in s3_buckets
	force_destroy_possible(bucket)
	msg := sprintf(
		"WARN: %v — force_destroy = true. This will delete all objects when the bucket is destroyed. NEVER use in prod.",
		[bucket.address],
	)
}

force_destroy_possible(bucket) if flag_true(bucket.change.after, "force_destroy")

force_destroy_possible(bucket) if unknown(bucket, ["force_destroy"])

# ---------------------------------------------------------------------------
# Rule 5: Environment tag must be dev, stage or prod. The var.tags validation
# checks the value at apply, so an unknown value is not denied.
# ---------------------------------------------------------------------------
deny contains msg if {
	some bucket in s3_buckets
	not object.get(object.get(bucket.change.after, "tags", {}), "Environment", null) in allowed_environments
	not tag_unknown(bucket, "Environment")
	msg := sprintf("DENY: %v — tag Environment must be one of dev, stage, prod.", [bucket.address])
}
