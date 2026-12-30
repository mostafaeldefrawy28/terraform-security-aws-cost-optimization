import json
import boto3
import os
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Any
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

AWS_REGION = os.environ.get('AWS_REGION') or os.environ.get('AWS_DEFAULT_REGION') or 'us-east-1'

ec2_client = boto3.client('ec2', region_name=AWS_REGION)
cloudwatch_client = boto3.client('cloudwatch', region_name=AWS_REGION)


class CostOptimizer:
    """AWS Cost Optimization Lambda Function"""

    def __init__(self, event: Dict[str, Any]):
        self.event = event
        self.dry_run = event.get('dry_run', os.environ.get('DRY_RUN', 'true').lower() == 'true')
        self.environment = event.get('environment', os.environ.get('ENVIRONMENT', 'dev'))
        self.mode = event.get('mode', 'report-only')
        self.timestamp = datetime.now(timezone.utc).isoformat()

    def run(self) -> Dict[str, Any]:
        """Execute cost optimization workflow"""
        logger.info(f"Cost Optimizer started - Environment: {self.environment}, DRY_RUN: {self.dry_run}")

        report = {
            'timestamp': self.timestamp,
            'environment': self.environment,
            'dry_run': self.dry_run,
            'mode': self.mode,
            'summary': {},
            'findings': []
        }

        # Execute based on mode
        if self.mode == 'report-only':
            report['summary'] = self._report_all()
        elif self.mode == 'stop-nonprod-ec2':
            report['summary'] = self._optimize_ec2_stop()
        elif self.mode == 'start-nonprod-ec2':
            report['summary'] = self._optimize_ec2_start()
        elif self.mode == 'detect-ebs':
            report['summary'] = self._detect_unattached_ebs()
        elif self.mode == 'detect-eip':
            report['summary'] = self._detect_unused_eip()
        elif self.mode == 'detect-snapshots':
            report['summary'] = self._detect_old_snapshots()
        else:
            report['summary'] = self._report_all()

        logger.info(f"Report: {json.dumps(report, default=str)}")
        return report

    def _report_all(self) -> Dict[str, Any]:
        """Generate comprehensive cost optimization report"""
        logger.info("Generating comprehensive report")

        ec2_summary = self._scan_ec2_instances()
        ebs_summary = self._scan_ebs_volumes()
        eip_summary = self._scan_elastic_ips()
        snapshot_summary = self._scan_snapshots()

        return {
            'ec2_instances_scanned': ec2_summary['count'],
            'ec2_auto_stop_eligible': ec2_summary['auto_stop_eligible'],
            'unattached_ebs_volumes': ebs_summary['unattached_count'],
            'ebs_volume_size_gb': ebs_summary['total_size_gb'],
            'unused_elastic_ips': eip_summary['unused_count'],
            'eip_potential_savings': f"${eip_summary['unused_count'] * 3.60:.2f}/month",
            'old_snapshots': snapshot_summary['old_count'],
            'snapshot_potential_savings': f"${snapshot_summary['old_count'] * 0.05:.2f}/month",
            'total_potential_monthly_savings': self._calculate_total_savings(
                ec2_summary, ebs_summary, eip_summary, snapshot_summary
            )
        }

    def _scan_ec2_instances(self) -> Dict[str, Any]:
        """Scan EC2 instances for cost optimization"""
        logger.info("Scanning EC2 instances")

        scanned = 0
        instances = []
        response = ec2_client.describe_instances()
        while True:
            for reservation in response['Reservations']:
                for instance in reservation['Instances']:
                    scanned += 1
                    tags = {tag['Key']: tag['Value'] for tag in instance.get('Tags', [])}
                    if self._eligible_for_ec2_action(tags) and instance['State']['Name'] == 'running':
                        instances.append({
                            'instance_id': instance['InstanceId'],
                            'instance_type': instance['InstanceType'],
                            'tags': tags,
                            'state': instance['State']['Name']
                        })
            token = response.get('NextToken')
            if not token:
                break
            response = ec2_client.describe_instances(NextToken=token)

        return {
            'count': scanned,
            'auto_stop_eligible': len(instances),
            'instances': instances
        }

    def _eligible_for_ec2_action(self, tags: Dict[str, str]) -> bool:
        return (
            self.environment != 'prod'
            and tags.get('Environment') == self.environment
            and tags.get('AutoStop') == 'true'
        )

    def _optimize_ec2_stop(self) -> Dict[str, Any]:
        """Stop EC2 instances with AutoStop tag"""
        logger.info("Optimizing EC2 instances (stop)")

        ec2_summary = self._scan_ec2_instances()
        stopped = []

        for instance in ec2_summary['instances']:
            instance_id = instance['instance_id']

            if not self.dry_run:
                try:
                    ec2_client.stop_instances(InstanceIds=[instance_id])
                    stopped.append(instance_id)
                    logger.info(f"Stopped instance: {instance_id}")
                except Exception as e:
                    logger.error(f"Failed to stop {instance_id}: {str(e)}")
            else:
                stopped.append(instance_id)
                logger.info(f"(DRY-RUN) Would stop instance: {instance_id}")

        return {
            'action': 'ec2-stop',
            'instances_stopped': len(stopped),
            'instance_ids': stopped,
            'dry_run': self.dry_run
        }

    def _optimize_ec2_start(self) -> Dict[str, Any]:
        """Start stopped EC2 instances explicitly tagged for this non-production environment."""
        logger.info("Optimizing EC2 instances (start)")

        response = ec2_client.describe_instances(
            Filters=[
                {'Name': 'instance-state-name', 'Values': ['stopped']},
                {'Name': 'tag:Environment', 'Values': [self.environment]},
                {'Name': 'tag:AutoStop', 'Values': ['true']}
            ]
        )
        started = []

        for reservation in response['Reservations']:
            for instance in reservation['Instances']:
                tags = {tag['Key']: tag['Value'] for tag in instance.get('Tags', [])}
                if not self._eligible_for_ec2_action(tags):
                    continue
                instance_id = instance['InstanceId']

                if not self.dry_run:
                    try:
                        ec2_client.start_instances(InstanceIds=[instance_id])
                        started.append(instance_id)
                        logger.info(f"Started instance: {instance_id}")
                    except Exception as e:
                        logger.error(f"Failed to start {instance_id}: {str(e)}")
                else:
                    started.append(instance_id)

        return {
            'action': 'ec2-start',
            'instances_started': len(started),
            'instance_ids': started,
            'dry_run': self.dry_run
        }

    def _scan_ebs_volumes(self) -> Dict[str, Any]:
        """Scan for unattached EBS volumes"""
        logger.info("Scanning EBS volumes")

        response = ec2_client.describe_volumes(
            Filters=[{'Name': 'status', 'Values': ['available']}]
        )

        unattached = []
        total_size = 0

        for volume in response['Volumes']:
            unattached.append({
                'volume_id': volume['VolumeId'],
                'size_gb': volume['Size'],
                'create_time': volume['CreateTime'].isoformat()
            })
            total_size += volume['Size']

        return {
            'unattached_count': len(unattached),
            'total_size_gb': total_size,
            'volumes': unattached
        }

    def _scan_elastic_ips(self) -> Dict[str, Any]:
        """Scan for unused Elastic IPs"""
        logger.info("Scanning Elastic IPs")

        response = ec2_client.describe_addresses()

        unused = []
        for address in response['Addresses']:
            if 'InstanceId' not in address or not address['InstanceId']:
                unused.append({
                    'allocation_id': address['AllocationId'],
                    'public_ip': address['PublicIp'],
                    'associated': False
                })

        return {
            'unused_count': len(unused),
            'addresses': unused
        }

    def _scan_snapshots(self) -> Dict[str, Any]:
        """Scan for old snapshots"""
        logger.info("Scanning snapshots")

        retention_days = int(os.environ.get('SNAPSHOT_RETENTION_DAYS', '30'))
        now = datetime.now(timezone.utc)
        cutoff_date = now - timedelta(days=retention_days)

        response = ec2_client.describe_snapshots(OwnerIds=['self'])

        old_snapshots = []
        for snapshot in response['Snapshots']:
            snapshot_date = snapshot['StartTime']
            if snapshot_date.tzinfo is None:
                snapshot_date = snapshot_date.replace(tzinfo=timezone.utc)
            if snapshot_date < cutoff_date:
                old_snapshots.append({
                    'snapshot_id': snapshot['SnapshotId'],
                    'volume_size_gb': snapshot['VolumeSize'],
                    'start_time': snapshot['StartTime'].isoformat(),
                    'age_days': (now - snapshot_date).days
                })

        return {
            'old_count': len(old_snapshots),
            'retention_days': retention_days,
            'snapshots': old_snapshots
        }

    def _detect_unattached_ebs(self) -> Dict[str, Any]:
        """Detect unattached EBS volumes"""
        logger.info("Detecting unattached EBS volumes")
        return self._scan_ebs_volumes()

    def _detect_unused_eip(self) -> Dict[str, Any]:
        """Detect unused Elastic IPs"""
        logger.info("Detecting unused Elastic IPs")
        return self._scan_elastic_ips()

    def _detect_old_snapshots(self) -> Dict[str, Any]:
        """Detect old snapshots"""
        logger.info("Detecting old snapshots")
        return self._scan_snapshots()

    def _calculate_total_savings(self, ec2_summary, ebs_summary, eip_summary, snapshot_summary) -> str:
        """Calculate potential monthly savings"""
        ec2_savings = ec2_summary['auto_stop_eligible'] * 15  # ~$15/month per t3.micro stopped
        ebs_savings = ebs_summary['unattached_count'] * 0.10  # $0.10 per GB-month
        eip_savings = eip_summary['unused_count'] * 3.60  # $3.60 per unused EIP
        snapshot_savings = snapshot_summary['old_count'] * 0.05  # $0.05 per snapshot

        total = ec2_savings + ebs_savings + eip_savings + snapshot_savings
        return f"${total:.2f}/month"


def lambda_handler(event, context):
    """AWS Lambda handler"""
    try:
        optimizer = CostOptimizer(event)
        report = optimizer.run()

        return {
            'statusCode': 200,
            'body': json.dumps(report, default=str)
        }
    except Exception as e:
        logger.error(f"Error: {str(e)}", exc_info=True)
        return {
            'statusCode': 500,
            'body': json.dumps({'error': str(e)})
        }
