# Runbook

Connect to the server: EC2 console > select the instance > Connect > Session Manager. No SSH port is open.

| Problem | Check | Action |
|---|---|---|
| CI failed | Open the red step in Actions | Fix on a branch and open a pull request |
| Deploy cannot assume role | Environment name, variables, OIDC trust subject | Correct the setting and rerun |
| SSM command not accepted | Instance running and listed in Systems Manager | Wait after boot, then rerun |
| Pipeline step failed | CloudWatch logs and workflow output | Fix the cause, or roll back |
| Database not ready | `sudo docker logs audience-db` | Check disk space, restart the container |
| Disk filling up | `df -h`, `sudo docker system df` | Remove unused images: `sudo docker image prune -a` |

## Rollback
Run **Deploy to AWS** with `rollback_sha` set to an earlier commit that was deployed successfully.
This rolls back the application image only. It does not undo database changes.

## Backup
Copy `scripts/backup_db.sh` to the server and run it with `sudo bash backup_db.sh`.
The file stays on the same server, so copy it elsewhere for a real backup.
