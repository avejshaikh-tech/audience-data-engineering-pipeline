# Runbook

Connect to the server: EC2 console > select the instance > Connect > Session Manager. No SSH port is open.

| Problem | Check | Action |
|---|---|---|
| CI failed | Open the red step in Actions | Fix on a branch and open a pull request |
| Deploy cannot assume role | Environment name, variables, OIDC trust subject | Correct the setting and rerun |
| SSM command not accepted | Instance running and listed in Systems Manager | Wait after boot, then rerun |
| Pipeline step failed | CloudWatch logs and workflow output | Fix the cause, or roll back |
| Database not ready | `sudo docker logs audience-db` | Check disk space, restart the container |
| `high-cpu` or `HighCpu` alert | `top`, `sudo docker stats --no-stream` | Find the process, restart the container |
| `high-memory` or `LowMemory` alert | `free -h`, `sudo docker stats --no-stream` | Restart the heavy container or use a larger instance |
| `pipeline-errors` alert | CloudWatch log group `/audience-pipeline/pipeline` | Fix the cause and redeploy |
| `ExporterDown` alert | `sudo docker ps -a`, `sudo docker logs node-exporter` | `sudo docker start node-exporter` |
| No alert email | SNS subscription confirmed, `sudo docker logs alertmanager` | Confirm the subscription, then retest |
| Containers unhealthy after a reboot | `sudo docker ps -a` | Run **Server maintenance** with `restart-services` |
| Patch run stopped on disk space | `df -h` | Free space, then run `patch` again |
| Patch done, reboot needed | `/var/log/audience-maintenance.log` | Run `patch` again with **Allow a reboot** ticked |
| `disk-full`, `DiskAlmostFull` or disk filling up | `df -h`, `sudo docker system df` | Remove unused images: `sudo docker image prune -a` |

## Rollback
Run **Deploy to AWS** with `rollback_sha` set to an earlier commit that was deployed successfully.
This rolls back the application image only. It does not undo database changes.

## Maintenance (Ansible)
Actions > **Server maintenance (Ansible)** > choose a task > approve the `production` job.

| Task | Use it to |
|---|---|
| `baseline` | Prepare a new server (run once after the first deploy) and install the weekly patch timer |
| `patch` | Apply OS updates now; tick **Allow a reboot** if the server may restart |
| `restart-services` | Restart the database and monitoring containers and wait until healthy |
| `refresh-data` | Back up the database, reload it with the deployed image and check row counts |
| `all` | `baseline`, then `patch`, then `restart-services` |

Every run adds a line to `/var/log/audience-maintenance.log` on the server.
Check the weekly timer with `systemctl list-timers audience-patch.timer`.

## Backup
`refresh-data` writes a backup to `/opt/audience/backups` before reloading and keeps the newest 7.
For a one-off backup, copy `scripts/backup_db.sh` to the server and run it with `sudo bash backup_db.sh`.
Backups stay on the same server, so copy them elsewhere for a real backup.
