#!/bin/bash

echo "Running Lambda cost optimizer locally..."

cd lambda/cost-optimizer

if [ ! -f "config.json" ]; then
    cp config.example.json config.json
    echo "Created config.json - edit with your settings"
fi

export DRY_RUN=true
export ENVIRONMENT=dev

# Mock Lambda invocation
python3 -c "
import json
from app import lambda_handler

event = json.load(open('config.json'))
result = lambda_handler(event, None)
print(json.dumps(json.loads(result['body']), indent=2))
"
