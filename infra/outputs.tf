output "lambda_name" {
  value = aws_lambda_function.rearc_ingestion_lambda.function_name
}

output "lambda_arn" {
  value = aws_lambda_function.rearc_ingestion_lambda.arn
}
