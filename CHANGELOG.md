# Changelog

Managed by [release-please](https://github.com/googleapis/release-please).
Do not edit manually — use Conventional Commits in PR titles.

## [1.3.0](https://github.com/devotica-labs/terraform-aws-s3/compare/v1.2.1...v1.3.0) (2026-12-07)


### Features

* **s3:** enterprise-grade security hardening v1.3.0 ([867956f](https://github.com/devotica-labs/terraform-aws-s3/commit/867956f889371136e61424d4e5a4bf029808f193))

## [1.3.0] - 2026-12-07

> Numbered 1.3.0 rather than 1.1.0: 1.1.0 and 1.2.x are already released.

### Added (Kumar Abhinav review — Priority Fix)
- **BucketOwnerEnforced**: New aws_s3_bucket_ownership_controls resource
  disables ACLs by default. Control via object_ownership variable
  (BucketOwnerEnforced / BucketOwnerPreferred / ObjectWriter).
  check "acls_disabled" fires when ACLs are enabled.
- **TLS 1.2 floor**: DenyWeakTLS statement added to the managed bucket
  policy using s3:TlsVersion NumericLessThan 1.2 (PCI-DSS 4.2.1). The existing
  DenyNonTLS (aws:SecureTransport) statement is kept.
- **OPA policy**: policies/s3.rego enforces versioning, encryption, the full
  public access block, and tags, with tests in policies/s3_test.rego.
  Rules evaluate the standalone resources the module creates
  (aws_s3_bucket_versioning, aws_s3_bucket_public_access_block,
  aws_s3_bucket_server_side_encryption_configuration), not the inline
  aws_s3_bucket attributes, which this module does not set.
- Moved .opa/s3.rego → policies/s3.rego (consistent with other modules) and
  migrated it to rego.v1 syntax with `package s3` (was `package main`; run
  conftest with `--namespace s3`). New rules: versioning enabled,
  ignore_public_acls, restrict_public_buckets, and a missing default
  encryption rule. DSSE-KMS (`aws:kms:dsse`) is accepted alongside
  `aws:kms`. All attribute access uses object.get, so absent attributes are
  denied instead of silently passing. The force_destroy `warn` rule is kept.
  The old policy had no ManagedBy = "terraform" value check to update. The
  policy is not wired into CI; the shared conftest job loads only the central
  policy pack.

### Changed
- Deleted provider.tf (modules must not declare providers). Any CI job that
  ran `terraform plan` at the module root relied on it and must plan
  examples/complete instead, which keeps its own provider block.
- Provider version updated to >= 6.44, < 7.0.
- Terraform version updated to >= 1.11.0. CI raised to 1.11.4, and so are the
  architecture-diagram and integration workflows (they pinned 1.9.5, which
  would no longer satisfy the module). Examples aligned to the same
  constraints.
- Tag values fixed: ManagedBy = "devotica-terraform" and
  Module = "terraform-aws-s3" (was "terraform" / "devotica-labs/s3/aws").
  The merge already placed module tags last, so var.tags still cannot
  override them.

### Tests
- Added mock provider source file (tests/mocks/aws.tfmock.hcl), with mocks for
  every resource type in main.tf.
- Added tests: ownership_controls_created_by_default,
  module_tags_cannot_be_overridden, acls_disabled_check_fires_on_object_writer,
  object_ownership_override_applied, object_ownership_rejects_invalid_value,
  bucket_policy_enforces_tls_1_2.

## [1.2.1](https://github.com/devotica-labs/terraform-aws-s3/compare/v1.2.0...v1.2.1) (2026-06-24)


### Bug Fixes

* replace dead CycloneDX SBOM action with anchore/sbom-action ([1c46af6](https://github.com/devotica-labs/terraform-aws-s3/commit/1c46af6750d62e07d1c91b416fb36494bc8b684d))

## [1.2.0](https://github.com/devotica-labs/terraform-aws-s3/compare/v1.1.0...v1.2.0) (2026-06-24)


### Features

* align examples and locals to terraform-aws-vpc standard ([649d464](https://github.com/devotica-labs/terraform-aws-s3/commit/649d464bea634322016fc2c35f4c851291c526eb))

## [1.1.0](https://github.com/devotica-labs/terraform-aws-s3/compare/v1.0.0...v1.1.0) (2026-06-06)


### Features

* align all files to terraform-aws-vpc standard ([51461d0](https://github.com/devotica-labs/terraform-aws-s3/commit/51461d09cb1330a1e687dbad82d4ec710c47da97))
* align all files to terraform-aws-vpc standard ([eddf134](https://github.com/devotica-labs/terraform-aws-s3/commit/eddf13455998c3b15fe3c3d28633bbdb29433b58))
* align examples and locals to terraform-aws-vpc standard ([#6](https://github.com/devotica-labs/terraform-aws-s3/issues/6)) ([c716c46](https://github.com/devotica-labs/terraform-aws-s3/commit/c716c465a86dab0524fca4f55dd4309ccf846b83))
* align examples and locals to terraform-aws-vpc standard ([#7](https://github.com/devotica-labs/terraform-aws-s3/issues/7)) ([41f588e](https://github.com/devotica-labs/terraform-aws-s3/commit/41f588e19f94a7bd06d2a57d868b9e046c8bcaca))


### Bug Fixes

* add lifecycle abort rule (CKV_AWS_300), optional event notifications (CKV2_AWS_62) ([df8aa0c](https://github.com/devotica-labs/terraform-aws-s3/commit/df8aa0c9b4ac5ccdb0890f7a25fa0c8b4ecf2765))
* align ci.yml to vpc module standard ([7c944e4](https://github.com/devotica-labs/terraform-aws-s3/commit/7c944e49a55e497b3bb90ff682f7457d9afb5fec))
* align examples and locals to vpc module standard ([0014228](https://github.com/devotica-labs/terraform-aws-s3/commit/001422806e4596b43246c80bb9f70f36d56cddf5))
* correct module name in examples outputs — s3_bucket not s3 ([86874bf](https://github.com/devotica-labs/terraform-aws-s3/commit/86874bfafe49f3fb47d5d1892d935d228df10cf5))
* remove duplicate versions.tf, fix fmt in outputs and integration test ([e106bfc](https://github.com/devotica-labs/terraform-aws-s3/commit/e106bfc9609047145e00ad724d54ccc12bdb1761))
* rename pre-commit file, fix release.yml, add .tflint.hcl ([5aba501](https://github.com/devotica-labs/terraform-aws-s3/commit/5aba50171a6248dc2f1cab6ff0d42fd2057d3314))
* s3 render script, proper multi-line outputs fmt ([b0e07a4](https://github.com/devotica-labs/terraform-aws-s3/commit/b0e07a433b6859c6441ed6d00bf022383a8348b3))

## [Unreleased]
