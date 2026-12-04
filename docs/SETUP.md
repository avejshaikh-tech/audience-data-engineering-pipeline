# Setup, deployment and cleanup

## 1. Create the AWS infrastructure (from your computer)
You need Terraform, the AWS CLI and a configured AWS profile. This creates billable resources.

```powershell
$r = Invoke-RestMethod https://api.github.com/repos/avejshaikh-tech/audience-data-engineering-pipeline
cd infra
terraform init
terraform plan -var="github_owner_id=$($r.owner.id)" -var="github_repo_id=$($r.id)" -out="tfplan"
terraform apply "tfplan"
```

If apply reports that the OIDC provider already exists, plan again with `-var="create_oidc_provider=false"`.
Terraform state is stored locally in `infra/`. Keep it private and do not delete it.

## 2. Configure GitHub
1. Settings > Environments > New environment: `production`.
2. Add yourself as a required reviewer, and limit deployment branches to `main`.
3. In that environment add these **variables** from the Terraform outputs:
   `AWS_ROLE_ARN`, `AWS_REGION`, `ECR_REPOSITORY_URL`, `INSTANCE_ID`, `LOG_GROUP`.
4. Settings > Rules: require a pull request and passing checks for `main`.

## 3. Deploy
Actions > Deploy to AWS > Run workflow (branch `main`), then approve the `production` job.
Wait a few minutes after creating the server before the first deployment.

## 4. Verify
- The workflow log ends with `Deployment succeeded`.
- CloudWatch log group `/audience-pipeline/pipeline` contains the run output.

## 5. Local monitoring (optional)
Set `DB_PASSWORD` and `GRAFANA_PASSWORD` in `.env`, then:
```
docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d --build
```
Grafana: http://localhost:3000 (user `admin`). Prometheus alerts: http://localhost:9090/alerts.
Alerts are shown in Prometheus; no notifications are sent (Alertmanager is not included).

## 6. Clean up (stops charges for these resources)
```powershell
cd infra
terraform plan -destroy -var="github_owner_id=$($r.owner.id)" -var="github_repo_id=$($r.id)" -out="destroyplan"
terraform apply "destroyplan"
```
This deletes the server, its database and the images.
