#!/bin/bash
set -e

ENVIRONMENT=${1:-dev}

echo "Estimating infrastructure costs for $ENVIRONMENT..."

if [ -z "$INFRACOST_API_KEY" ]; then
    echo "❌ INFRACOST_API_KEY not set"
    echo "Get a free API key at: https://dashboard.infracost.io"
    echo "Then set: export INFRACOST_API_KEY=your-key"
    exit 1
fi

mkdir -p reports

if ! command -v infracost &> /dev/null; then
    echo "❌ Infracost not found"
    echo "Install with: brew install infracost"
    exit 1
fi

echo "Running Infracost breakdown for $ENVIRONMENT..."
infracost breakdown \
    --path terraform/envs/$ENVIRONMENT/ \
    --format json \
    -o reports/infracost-$ENVIRONMENT.json

infracost breakdown \
    --path terraform/envs/$ENVIRONMENT/ \
    --format table

echo ""
echo "✓ Cost estimation complete"
echo "Report saved to reports/infracost-$ENVIRONMENT.json"
