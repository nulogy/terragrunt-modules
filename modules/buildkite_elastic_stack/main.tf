resource "aws_security_group" "stack_security_group" {
  name_prefix = "${var.stack_name}-SecurityGroup-"

  vpc_id = var.vpc_id

  # Allow SSH connections from the VPN
  ingress {
    cidr_blocks = ["10.0.0.0/8"]
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
  }

  # Outbound connections are open
  egress {
    cidr_blocks = ["0.0.0.0/0"]
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
  }

  tags = {
    Name           = "${var.stack_name} security group"
    resource_group = var.stack_name
  }
}

resource "aws_ssm_parameter" "agent_token" {
  name        = "/${var.stack_name}/${var.buildkite_queue}/agent-token"
  description = "Buildkite agent token"
  type        = "SecureString"
  key_id      = var.kms_key
  value       = var.buildkite_agent_token
}

resource "aws_cloudformation_stack" "stack" {
  name         = "${var.stack_name}-${var.buildkite_queue}"
  template_url = var.stack_template_url
  capabilities = ["CAPABILITY_IAM", "CAPABILITY_NAMED_IAM", "CAPABILITY_AUTO_EXPAND"]

  # See: https://buildkite.com/docs/agent/v3/elastic-ci-aws/parameters#main
  parameters = {
    AgentsPerInstance                       = var.agents_per_instance
    AssociatePublicIpAddress                = var.associate_public_ip_address
    BootstrapScriptUrl                      = var.bootstrap_script_url
    BuildkiteAgentEnableGitMirrors          = var.buildkite_agent_enable_git_mirrors
    BuildkiteAgentTags                      = var.buildkite_agent_tags
    BuildkiteAgentTokenParameterStorePath   = aws_ssm_parameter.agent_token.name
    BuildkiteAgentTokenParameterStoreKMSKey = var.kms_key
    BuildkiteAgentTimestampLines            = strcontains(var.stack_template_url, "v7.") ? null : "true"
    BuildkitePurgeBuildsOnDiskFull          = var.buildkite_purge_builds_on_disk_full
    BuildkiteQueue                          = var.buildkite_queue
    BuildkiteTerminateInstanceOnDiskFull    = var.buildkite_terminate_instance_on_disk_full
    DockerBuilderPruneEnabled               = var.docker_builder_prune_enabled
    ECRAccessPolicy                         = "poweruser"
    EnableDockerUserNamespaceRemap          = "false"
    EnablePreExitDiskCleanup                = var.enable_pre_exit_disk_cleanup
    IMDSv2Tokens                            = "required"
    InstanceTypes                           = var.instance_type
    InstanceRoleName                        = var.instance_role_name
    KeyName                                 = var.key_name
    ManagedPolicyARNs                       = var.managed_policy_arn
    MaxSize                                 = var.max_size
    MinSize                                 = var.min_size
    OnDemandPercentage                      = var.on_demand_percentage
    RootVolumeSize                          = var.root_volume_size
    SecretsBucket                           = var.secrets_bucket
    SecurityGroupIds                        = aws_security_group.stack_security_group.id
    ScaleInIdlePeriod                       = var.scale_in_idle_period
    ScaleOutFactor                          = var.scale_out_factor
    Subnets                                 = join(",", var.subnet_ids)
    VpcId                                   = var.vpc_id
  }
}
