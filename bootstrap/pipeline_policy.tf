# What the pipeline can do outside IAM. Built from the calls CloudTrail recorded
# during real Deploy, Rollback and Destroy runs.
locals {
  region  = "eu-west-2"
  account = data.aws_caller_identity.current.account_id
}

resource "aws_iam_role_policy" "app_services" {
  # checkov:skip=CKV_AWS_290:VPC resources have no names to limit by, so they are limited by region
  # checkov:skip=CKV_AWS_355:describe and create calls here can't be limited to one resource
  # checkov:skip=CKV_AWS_289:security group and route changes are part of building the VPC
  name = "app-services"
  role = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "StateBucket"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.s3.arn
      },
      {
        Sid      = "StateFile"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.s3.arn}/infra/*"
      },
      {
        Sid      = "StateLock"
        Effect   = "Allow"
        Action   = "s3:DeleteObject"
        Resource = "${aws_s3_bucket.s3.arn}/infra/terraform.tfstate.tflock"
      },
      {
        Sid    = "Images"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeImages",
          "ecr:DescribeRepositories",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:ListTagsForResource",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = aws_ecr_repository.main.arn
      },
      {
        Sid    = "ContainerService"
        Effect = "Allow"
        Action = [
          "ecs:ContinueServiceDeployment",
          "ecs:CreateService",
          "ecs:DeleteCluster",
          "ecs:DeleteService",
          "ecs:DescribeClusters",
          "ecs:DescribeServiceDeployments",
          "ecs:DescribeServiceRevisions",
          "ecs:DescribeServices",
          "ecs:ListServiceDeployments",
          "ecs:ListTagsForResource",
          "ecs:RegisterTaskDefinition",
          "ecs:TagResource",
          "ecs:UntagResource",
          "ecs:UpdateCluster",
          "ecs:UpdateService"
        ]
        Resource = "arn:aws:ecs:${local.region}:${local.account}:*/${var.project_name}-*"
      },
      {
        Sid    = "LoadBalancer"
        Effect = "Allow"
        Action = [
          "elasticloadbalancing:AddTags",
          "elasticloadbalancing:Create*",
          "elasticloadbalancing:Delete*",
          "elasticloadbalancing:Modify*",
          "elasticloadbalancing:RemoveTags",
          "elasticloadbalancing:SetSecurityGroups",
          "elasticloadbalancing:SetSubnets"
        ]
        Resource = [
          "arn:aws:elasticloadbalancing:${local.region}:${local.account}:*/app/${var.project_name}-*",
          "arn:aws:elasticloadbalancing:${local.region}:${local.account}:targetgroup/${var.project_name}-*"
        ]
      },
      {
        Sid    = "LogsAndAlarm"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DeleteLogGroup",
          "logs:ListTagsForResource",
          "logs:PutRetentionPolicy",
          "logs:TagResource",
          "logs:UntagResource",
          "cloudwatch:DeleteAlarms",
          "cloudwatch:ListTagsForResource",
          "cloudwatch:PutMetricAlarm",
          "cloudwatch:TagResource",
          "cloudwatch:UntagResource"
        ]
        Resource = [
          "arn:aws:logs:${local.region}:${local.account}:log-group:/ecs/${var.project_name}*",
          "arn:aws:cloudwatch:${local.region}:${local.account}:alarm:${var.project_name}-*"
        ]
      },
      {
        Sid      = "ReadAlertTopic"
        Effect   = "Allow"
        Action   = ["sns:GetTopicAttributes", "sns:ListTagsForResource"]
        Resource = aws_sns_topic.alerts.arn
      },
      {
        Sid    = "AppDnsZone"
        Effect = "Allow"
        Action = [
          "route53:ChangeResourceRecordSets",
          "route53:GetHostedZone",
          "route53:ListResourceRecordSets",
          "route53:ListTagsForResource"
        ]
        Resource = aws_route53_zone.app.arn
      },
      {
        Sid      = "DnsLookups"
        Effect   = "Allow"
        Action   = ["route53:GetChange", "route53:ListHostedZones", "route53:ListHostedZonesByName"]
        Resource = "*"
      },
      {
        Sid    = "NetworkAndLookupsInOneRegion"
        Effect = "Allow"
        Action = [
          "ec2:AllocateAddress",
          "ec2:AssociateRouteTable",
          "ec2:AttachInternetGateway",
          "ec2:AuthorizeSecurityGroup*",
          "ec2:CreateInternetGateway",
          "ec2:CreateNatGateway",
          "ec2:CreateRoute",
          "ec2:CreateRouteTable",
          "ec2:CreateSecurityGroup",
          "ec2:CreateSubnet",
          "ec2:CreateTags",
          "ec2:CreateVpc",
          "ec2:DeleteInternetGateway",
          "ec2:DeleteNatGateway",
          "ec2:DeleteRoute",
          "ec2:DeleteRouteTable",
          "ec2:DeleteSecurityGroup",
          "ec2:DeleteSubnet",
          "ec2:DeleteTags",
          "ec2:DeleteVpc",
          "ec2:Describe*",
          "ec2:DetachInternetGateway",
          "ec2:DisassociateAddress",
          "ec2:DisassociateRouteTable",
          "ec2:GetSecurityGroupsForVpc",
          "ec2:ModifySecurityGroupRules",
          "ec2:ModifySubnetAttribute",
          "ec2:ModifyVpcAttribute",
          "ec2:ReleaseAddress",
          "ec2:ReplaceRoute",
          "ec2:RevokeSecurityGroup*",
          "ec2:UpdateSecurityGroupRuleDescriptions*",
          "ec2:ValidateSecurityGroupQuotasForInterface",
          "acm:AddTagsToCertificate",
          "acm:DeleteCertificate",
          "acm:DescribeCertificate",
          "acm:ListTagsForCertificate",
          "acm:RequestCertificate",
          "cloudwatch:DescribeAlarms",
          "ecr:GetAuthorizationToken",
          "ecs:CreateCluster",
          "ecs:DeregisterTaskDefinition",
          "ecs:DescribeTaskDefinition",
          "elasticloadbalancing:Describe*",
          "logs:DescribeLogGroups",
          "sns:ListTopics"
        ]
        Resource  = "*"
        Condition = { StringEquals = { "aws:RequestedRegion" = local.region } }
      }
    ]
  })
}
