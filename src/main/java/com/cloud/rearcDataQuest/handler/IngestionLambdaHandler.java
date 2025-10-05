package com.cloud.rearcDataQuest.handler;

import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;

import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;

public class IngestionLambdaHandler {

    // Lambda entry point
    public String handleRequest(Object input) throws Exception {
        String bucket = System.getenv("S3_BUCKET_NAME");
        String blsUrl = System.getenv("BLS_SOURCE_URL");
        String datausaUrl = System.getenv("DATAUSA_API_URL");
        String userAgent = System.getenv("USER_AGENT");
        String regionName = System.getenv("AWS_REGION");

        Region region = Region.of(regionName);
        S3Client s3 = S3Client.builder().region(region).build();

        uploadBlsCsvToS3(s3, bucket, blsUrl, userAgent);
        uploadPopulationJsonToS3(s3, bucket, datausaUrl);

        s3.close();
        return "Ingestion completed successfully";
    }

    private void uploadBlsCsvToS3(S3Client s3, String bucket, String blsUrl, String userAgent) throws IOException {
        System.out.println("Downloading BLS CSV: " + blsUrl);

        HttpURLConnection conn = (HttpURLConnection) new URL(blsUrl).openConnection();
        conn.setRequestProperty("User-Agent", userAgent);
        conn.connect();

        if (conn.getResponseCode() != 200) {
            throw new IOException("Failed to fetch BLS data: " + conn.getResponseCode());
        }

        try (InputStream in = conn.getInputStream()) {
            String key = "bls/pr.data.0.Current.csv";
            s3.putObject(
                    PutObjectRequest.builder()
                            .bucket(bucket)
                            .key(key)
                            .contentType("text/csv")
                            .build(),
                    RequestBody.fromInputStream(in, conn.getContentLengthLong())
            );
            System.out.println("Uploaded BLS file to S3 at: " + key);
        }
        conn.disconnect();
    }

    private void uploadPopulationJsonToS3(S3Client s3, String bucket, String apiUrl) throws IOException {
        System.out.println("Fetching population data from API: " + apiUrl);
        HttpURLConnection conn = (HttpURLConnection) new URL(apiUrl).openConnection();
        conn.setRequestProperty("Accept", "application/json");
        conn.connect();

        if (conn.getResponseCode() != 200) {
            throw new IOException("Failed to fetch population data: " + conn.getResponseCode());
        }

        try (InputStream in = conn.getInputStream()) {
            String date = LocalDate.now().format(DateTimeFormatter.ISO_DATE);
            String key = "population/population_" + date + ".json";
            s3.putObject(
                    PutObjectRequest.builder()
                            .bucket(bucket)
                            .key(key)
                            .contentType("application/json")
                            .build(),
                    RequestBody.fromInputStream(in, conn.getContentLengthLong())
            );
            System.out.println("Uploaded population file to S3 at: " + key);
        }
        conn.disconnect();
    }
}

