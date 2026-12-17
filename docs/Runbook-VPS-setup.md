# Setup VPS

```bash
ssh -p 2207 ubuntu@141.95.126.70
passwd # change intial password sinbce it was shared to many people
sudo apt update && sudo apt full-upgrade -y # run updates from apt packet manager
ssh-copy-id -p 2207 ubuntu@141.95.126.70 # copy existing shh key to remote hsot
sudo vim /etc/ssh/sshd_config # edit password authentifiaction to rm connection trought password (now it is done via my ssh key)
sudo apt install fail2ban # install fail2ban package
sudo vim /etc/fail2ban/jail.local # Override defaultfail2ban config ( thi one is provided by the guide)
### Cofnig ###
[sshd]
enabled = true
maxretry = 5
findtime = 10m
bantime = 1h
### End of conf ###
sudo systemctl restart fail2ban # Restart service to run with new conf
sudo fail2ban-client status sshd # Check if it the service is up and running 
### Expected output ### 
Status for the jail: sshd
|- Filter
|  |- Currently failed:	0
|  |- Total failed:	0
|  `- Journal matches:	_SYSTEMD_UNIT=sshd.service + _COMM=sshd
`- Actions
   |- Currently banned:	0
   |- Total banned:	0
   `- Banned IP list:
```
