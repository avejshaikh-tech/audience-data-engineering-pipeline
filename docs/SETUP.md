# Setup, deployment and cleanup

## 1. Create the AWS infrastructure (from your computer)
You need Terraform, the AWS CLI and a configured AWS profile. This creates billable resources.

```powershell
$r = Invoke-RestMethod https://api.github.com/repos/avejshaikh-tech/audience-data-engineering-pipeline
cd infra
terraform init
terraform plan -var="github_owner_id=$($r.owner.id)" -var="github_repo_id=$($r.id)" -var="alert_email=YOUR_EMAIL" -out="tfplan"
terraform apply "tfplan"
```

After apply, open the AWS email **Subscription Confirmation** and click the link. No alerts arrive until you do.

If apply reports that the OIDC provider already exists, plan again with `-var="create_oidc_provider=false"`.
Terraform state is stored locally in `infra/`. Keep it private and do not delete it.

## 2. Configure GitHub
1. Settings > Environments > New environment: `production`.
2. Add yourself as a required reviewer, and limit deployment branches to `main`.
3. In that environment add these **variables** from the Terraform outputs:
   `AWS_ROLE_ARN`, `AWS_REGION`, `ECR_REPOSITORY_URL`, `INSTANCE_ID`, `LOG_GROUP`, `SNS_TOPIC_ARN`.
4. Settings > Rules: require a pull request and passing checks for `main`.

## 3. Deploy
Actions > Deploy to AWS > Run workflow (branch `main`), then approve the `production` job.
Wait a few minutes after creating the server before the first deployment.

## 4. Verify
- The workflow log ends with `Deployment succeeded`.
- CloudWatch log group `/audience-pipeline/pipeline` contains the run output.

### Server baseline (once, after the first deploy)
Actions > Server maintenance (Ansible) > Run workflow, task `baseline`, then approve the job.
This also installs the weekly patch timer (Monday 03:00 IST).

## 5. Monitoring on AWS
Each deployment also starts node-exporter, Prometheus, Alertmanager and Grafana on the server.
No inbound port is opened. Reach them with SSM port forwarding (needs the AWS CLI and the Session Manager plugin):
```powershell
$id = terraform -chdir=infra output -raw INSTANCE_ID
aws ssm start-session --target $id --document-name AWS-StartPortForwardingSession --parameters "portNumber=3000,localPortNumber=3000"
```
Open http://localhost:3000 (user `admin`). Use port 9090 for Prometheus and 9093 for Alertmanager.

Get the Grafana password from the server (EC2 console > Connect > Session Manager):
```
sudo cat /opt/audience/grafana.env
```

### Test the alerts
CloudWatch to SNS email (from your computer):
```powershell
aws cloudwatch set-alarm-state --alarm-name audience-pipeline-high-cpu --state-value ALARM --state-reason "test" --region ap-south-1
```
Prometheus to Alertmanager to SNS email (on the server), then wait about 2 minutes:
```
sudo docker stop node-exporter
sudo docker start node-exporter
```
Run the second command only after the alert email arrives.

## Local monitoring (optional)
Set `DB_PASSWORD` and `GRAFANA_PASSWORD` in `.env`, then:
```
docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d --build
```
Grafana: http://localhost:3000 (user `admin`). Locally, alerts are not sent anywhere and the CloudWatch dashboard has no data.

## 6. Clean up (stops charges for these resources)
```powershell
cd infra
terraform plan -destroy -var="github_owner_id=$($r.owner.id)" -var="github_repo_id=$($r.id)" -out="destroyplan"
terraform apply "destroyplan"
```
This deletes the server, its database and the images.
