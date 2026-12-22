# Cost Optimizer Lambda Function

Python Lambda function for automated cost optimization of non-production resources.

## Features

- Scans EC2, EBS, Elastic IPs, and snapshots
- Tags-based resource selection
- Dry-run mode by default (safety first)
- Structured JSON logging
- CloudWatch integration

## Configuration

Set environment variables:
- `DRY_RUN=true` (default) - Report only, no changes
- `ENVIRONMENT=dev,staging` - Target environments
- `AUTO_STOP=true` - Enable EC2 stop/start
- `SNAPSHOT_RETENTION_DAYS=30` - Keep snapshots

## Usage

```python
import json
from app import CostOptimizer

def lambda_handler(event, context):
    optimizer = CostOptimizer(event)
    report = optimizer.run()
    return {
        'statusCode': 200,
        'body': json.dumps(report)
    }
```

## Testing

```bash
cd lambda/cost-optimizer
python -m pytest tests/ -v
```
