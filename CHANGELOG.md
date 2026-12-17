# Changelog

Managed by [release-please](https://github.com/googleapis/release-please).
Do not edit manually — use Conventional Commits in PR titles.

## [2.0.0](https://github.com/devotica-labs/terraform-aws-s3/compare/v1.2.1...v2.0.0) (2026-12-17)


### ⚠ BREAKING CHANGES

* tags must include Environment set to dev, stage or prod.
* tags must include Environment set to "dev", "stage" or "prod" ("production" becomes "prod", "example" becomes "dev"); a missing or other Environment tag fails plan.

### Features

* require the Environment tag; accept KMS ARNs in any partition ([46c83bd](https://github.com/devotica-labs/terraform-aws-s3/commit/46c83bd11bf5a60bd52657eb7d65a20fce66e815))
* **s3:** enterprise-grade security hardening v1.3.0 ([867956f](https://github.com/devotica-labs/terraform-aws-s3/commit/867956f889371136e61424d4e5a4bf029808f193))


### Bug Fixes

* make the S3 policy correct on real plan JSON; add the Environment rule ([2522c67](https://github.com/devotica-labs/terraform-aws-s3/commit/2522c677a83aa9be290a5d812789d112984ecabf))
* **s3:** remove real account ID and key ARN from integration test ([29131e8](https://github.com/devotica-labs/terraform-aws-s3/commit/29131e81e135fc0f271c768f6fd07aae94cfe122))
* **s3:** remove real account ID and key ARN from integration test ([5eba9e4](https://github.com/devotica-labs/terraform-aws-s3/commit/5eba9e4a0fdab670405cb9e50ab2d74491efaa13))


### Miscellaneous Chores

* release as 2.0.0 ([03fe6fd](https://github.com/devotica-labs/terraform-aws-s3/commit/03fe6fde7f1021e17353a0cdb963b1264857d88b))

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
