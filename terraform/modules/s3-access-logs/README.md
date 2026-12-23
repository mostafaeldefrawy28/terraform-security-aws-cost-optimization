# S3 access logs module

Creates a private, versioned SSE-S3 destination for S3 server access logs. Supply a map from directory prefixes to authorized source bucket names. Each delivery policy statement permits only the S3 logging service, the source account, the named source bucket and the corresponding destination prefix.

The `bucket_id` output waits for the delivery policy and public access block. Logs expire after 365 days; noncurrent versions expire after 30 days. See the [triage record](../../../docs/checkov-triage.md) for the terminal-bucket exceptions.
