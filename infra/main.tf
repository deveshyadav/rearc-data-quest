terraform {
  required_version = ">= 1.7.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# IAM Role for Lambda
resource "aws_iam_role" "ingestion_lambda_role" {
  name = "rearc-ingestion-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# Attach IAM Policies
resource "aws_iam_role_policy_attachment" "lambda_s3_access" {
  role       = aws_iam_role.ingestion_lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_role_policy_attachment" "lambda_logs_access" {
  role       = aws_iam_role.ingestion_lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchLogsFullAccess"
}

# Lambda Function
resource "aws_lambda_function" "rearc_ingestion_lambda" {
  function_name = "rearc-ingestion-lambda"
  role          = aws_iam_role.ingestion_lambda_role.arn
  handler       = "com.rearc.quest.ingestion.IngestionLambdaHandler::handleRequest"
  runtime       = "java21"
  memory_size   = 512
  timeout       = 60

  filename         = "${path.module}/lambda/rearc-ingestion-lambda.jar"
  source_code_hash = filebase64sha256("${path.module}/lambda/rearc-ingestion-lambda.jar")

  environment {
    variables = {
      S3_BUCKET_NAME  = var.s3_bucket_name
      BLS_SOURCE_URL  = "https://download.bls.gov/pub/time.series/pr/pr.data.0.Current"
      DATAUSA_API_URL = "https://datausa.io/api/data?drilldowns=Nation&measures=Population"
      USER_AGENT      = "YourName your.email@example.com"
      AWS_REGION      = var.aws_region
    }
  }
}

# EventBridge Scheduler (runs daily)
resource "aws_cloudwatch_event_rule" "daily_ingestion_trigger" {
  name                = "daily-ingestion-schedule"
  schedule_expression = "rate(1 day)"
}

resource "aws_cloudwatch_event_target" "invoke_lambda" {
  rule      = aws_cloudwatch_event_rule.daily_ingestion_trigger.name
  target_id = "rearc-ingestion-lambda"
  arn       = aws_lambda_function.rearc_ingestion_lambda.arn
}

# Permission so EventBridge can invoke Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.rearc_ingestion_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_ingestion_trigger.arn
}
