variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "s3_bucket_name" {
  description = "S3 bucket to store data"
  type        = string
  default     = "rearc-quest-data-yourname"
}
