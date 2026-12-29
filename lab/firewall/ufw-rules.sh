#!/bin/bash
# UFW rules on the web server VM (10.0.2.9): the final rule set shown in the lab's
# `sudo ufw status` screenshot. Web traffic is open, SSH is rate-limited, everything
# else inbound is denied by UFW's default policy. Fail2Ban also ran on this VM.
set -euo pipefail

sudo ufw default deny incoming
sudo ufw default allow outgoing

sudo ufw allow 80/tcp          # HTTP
sudo ufw allow 443/tcp         # HTTPS
sudo ufw allow 'Apache Full'   # Apache application profile (80 + 443)
sudo ufw limit 22/tcp          # SSH: drop sources that open 6+ connections in 30 s
sudo ufw allow 2202/tcp        # NAT port forwarding between VMs on different physical hosts

sudo ufw --force enable
sudo ufw status verbose
