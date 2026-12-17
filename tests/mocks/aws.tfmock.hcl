# Mock values for the aws provider in unit tests.

mock_resource "aws_s3_bucket" {
  defaults = {
    id                          = "mock-bucket"
    arn                         = "arn:aws:s3:::mock-bucket"
    bucket_domain_name          = "mock-bucket.s3.amazonaws.com"
    bucket_regional_domain_name = "mock-bucket.s3.xx-example-1.amazonaws.com"
    region                      = "xx-example-1"
  }
}
mock_resource "aws_s3_bucket_versioning" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_server_side_encryption_configuration" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_public_access_block" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_ownership_controls" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_policy" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_lifecycle_configuration" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_logging" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_cors_configuration" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_intelligent_tiering_configuration" {
  defaults = { id = "mock-bucket:mock-bucket-tiering" }
}
mock_resource "aws_s3_bucket_object_lock_configuration" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_replication_configuration" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_s3_bucket_notification" {
  defaults = { id = "mock-bucket" }
}
mock_resource "aws_iam_role" {
  defaults = {
    id  = "mock-bucket-s3-replication"
    arn = "arn:aws:iam::111122223333:role/mock-bucket-s3-replication"
  }
}
mock_resource "aws_iam_role_policy" {
  defaults = { id = "mock-bucket-s3-replication:mock-bucket-s3-replication" }
}
mock_data "aws_iam_policy_document" {
  defaults = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
  }
}
