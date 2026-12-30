import pytest
import json
from unittest.mock import MagicMock, call, patch
from app import CostOptimizer


@pytest.fixture
def mock_event():
    return {
        'dry_run': True,
        'environment': 'dev',
        'mode': 'report-only'
    }


@pytest.fixture
def optimizer(mock_event):
    return CostOptimizer(mock_event)


def test_optimizer_initialization(optimizer):
    """Test CostOptimizer initialization"""
    assert optimizer.dry_run is True
    assert optimizer.environment == 'dev'
    assert optimizer.mode == 'report-only'


@patch('app.ec2_client')
def test_scan_ec2_instances(mock_ec2, optimizer):
    """Test EC2 instance scanning"""
    mock_ec2.describe_instances.return_value = {
        'Reservations': [
            {
                'Instances': [
                    {
                        'InstanceId': 'i-123456',
                        'InstanceType': 't3.micro',
                        'State': {'Name': 'running'},
                        'Tags': [
                            {'Key': 'AutoStop', 'Value': 'true'},
                            {'Key': 'Environment', 'Value': 'dev'}
                        ]
                    }
                ]
            }
        ]
    }

    summary = optimizer._scan_ec2_instances()
    assert summary['count'] == 1
    assert summary['auto_stop_eligible'] == 1


@patch('app.ec2_client')
def test_report_counts_all_pages_and_only_eligible_running_instances(mock_ec2, optimizer):
    tags = [{'Key': 'Environment', 'Value': 'dev'}, {'Key': 'AutoStop', 'Value': 'true'}]
    mock_ec2.describe_instances.side_effect = [
        {'Reservations': [{'Instances': [
            {'InstanceId': 'i-untagged', 'State': {'Name': 'running'}},
            {'InstanceId': 'i-stopped', 'State': {'Name': 'stopped'}, 'Tags': tags},
        ]}], 'NextToken': 'page-2'},
        {'Reservations': [{'Instances': [
            {'InstanceId': 'i-eligible', 'InstanceType': 't3.micro',
             'State': {'Name': 'running'}, 'Tags': tags},
        ]}]},
    ]
    mock_ec2.describe_volumes.return_value = {'Volumes': []}
    mock_ec2.describe_addresses.return_value = {'Addresses': []}
    mock_ec2.describe_snapshots.return_value = {'Snapshots': []}

    report = optimizer.run()['summary']
    assert report['ec2_instances_scanned'] == 3
    assert report['ec2_auto_stop_eligible'] == 1
    assert mock_ec2.describe_instances.call_args_list == [call(), call(NextToken='page-2')]
    mock_ec2.stop_instances.assert_not_called()
    mock_ec2.start_instances.assert_not_called()


@patch('app.ec2_client')
def test_scan_ebs_volumes(mock_ec2, optimizer):
    """Test EBS volume scanning"""
    mock_ec2.describe_volumes.return_value = {
        'Volumes': [
            {
                'VolumeId': 'vol-123456',
                'Size': 100,
                'CreateTime': __import__('datetime').datetime.now()
            }
        ]
    }

    summary = optimizer._scan_ebs_volumes()
    assert summary['unattached_count'] > 0
    assert summary['total_size_gb'] > 0


@patch('app.ec2_client')
def test_scan_elastic_ips(mock_ec2, optimizer):
    """Test Elastic IP scanning"""
    mock_ec2.describe_addresses.return_value = {
        'Addresses': [
            {
                'AllocationId': 'eipalloc-123456',
                'PublicIp': '203.0.113.1'
            }
        ]
    }

    summary = optimizer._scan_elastic_ips()
    assert summary['unused_count'] > 0


def test_report_generation(optimizer):
    """Test comprehensive report generation"""
    with patch('app.ec2_client') as mock_ec2:
        mock_ec2.describe_instances.return_value = {'Reservations': []}
        mock_ec2.describe_volumes.return_value = {'Volumes': []}
        mock_ec2.describe_addresses.return_value = {'Addresses': []}
        mock_ec2.describe_snapshots.return_value = {'Snapshots': []}

        report = optimizer._report_all()
        assert 'ec2_instances_scanned' in report
        assert 'unattached_ebs_volumes' in report
        assert 'unused_elastic_ips' in report


def test_lambda_handler_success(mock_event):
    """Test Lambda handler success"""
    with patch('app.CostOptimizer') as mock_optimizer_class:
        mock_optimizer = MagicMock()
        mock_optimizer.run.return_value = {'status': 'success'}
        mock_optimizer_class.return_value = mock_optimizer

        from app import lambda_handler
        response = lambda_handler(mock_event, None)

        assert response['statusCode'] == 200
        assert 'body' in response


def test_lambda_handler_error(mock_event):
    """Test Lambda handler error handling"""
    with patch('app.CostOptimizer') as mock_optimizer_class:
        mock_optimizer_class.side_effect = Exception('Test error')

        from app import lambda_handler
        response = lambda_handler(mock_event, None)

        assert response['statusCode'] == 500
        assert 'error' in response['body']


@pytest.mark.parametrize("environment,mode,state,expected", [
    ("dev", "stop-nonprod-ec2", "running", ["i-eligible"]),
    ("dev", "start-nonprod-ec2", "stopped", ["i-eligible"]),
    ("prod", "stop-nonprod-ec2", "running", []),
    ("prod", "start-nonprod-ec2", "stopped", []),
])
@patch("app.ec2_client")
def test_ec2_actions_require_nonprod_environment_and_opt_in(mock_ec2, environment, mode, state, expected):
    instances = []
    for name, env, opt_in in [
        ("eligible", "dev", "true"),
        ("other", "staging", "true"),
        ("prod", "prod", "true"),
        ("opt-out", "dev", "false"),
    ]:
        instances.append({
            "InstanceId": f"i-{name}",
            "InstanceType": "t3.micro",
            "State": {"Name": state},
            "Tags": [
                {"Key": "Environment", "Value": env},
                {"Key": "AutoStop", "Value": opt_in},
            ],
        })
    mock_ec2.describe_instances.return_value = {"Reservations": [{"Instances": instances}]}

    optimizer = CostOptimizer({"environment": environment, "mode": mode, "dry_run": False})
    result = optimizer.run()["summary"]
    assert result["instance_ids"] == expected
    action = mock_ec2.stop_instances if state == "running" else mock_ec2.start_instances
    assert [call.kwargs["InstanceIds"][0] for call in action.call_args_list] == expected
