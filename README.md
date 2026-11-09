# Linux Network Infrastructure Lab

![Linux Network Infrastructure & Monitoring](assets/banner.png)

Ubuntu lab examples for BIND9 DNS, a strongSwan IPsec/IKEv2 VPN, Bash backup automation, and network diagnostics. The repository contains configuration examples, scripts, and sample output.

## Committed implementation

| Component | Evidence |
|---|---|
| IPv4 DNS forward and reverse zone examples | `scripts/dns_config.sh`, `config/named.conf`, and zone files in `config/` |
| strongSwan IPsec/IKEv2 configuration | `scripts/vpn_setup.sh` and `config/vpn.conf` |
| Archive creation, SCP transfer, and cron scheduling example | `scripts/backup_script.sh` |
| Lab ARP-spoofing exercise | `scripts/python_mitm_attack.py` |
| Connectivity, VPN, and intrusion examples | `logs/` and `outputs/` |

The committed DNS scripts configure primary IPv4 zones. The original lab also ran a secondary BIND9 DNS server, an ISC DHCP server, Fail2Ban for SSH, and NAT port forwarding between VMs on different physical hosts; those lab VMs have since been retired, so their configurations are not committed here. Additional lab work should be accompanied by its configuration and validation output before being described as reproducible from this repository.

## Get the files

```bash
git clone https://github.com/Jeevanandh32/Adhoc-Network-Infrastructure-using-Linux.git
cd Adhoc-Network-Infrastructure-using-Linux
```

The scripts target Ubuntu. Review and adapt the addresses, subnets, paths, and VPN credentials for a disposable lab VM before deployment: the DNS and VPN scripts write system configuration. Backup scheduling is an explicit, separate operation.

Check shell syntax without changing system configuration:

```bash
bash -n scripts/dns_config.sh
bash -n scripts/vpn_setup.sh
bash -n scripts/backup_script.sh
```

## Backup execution and scheduling

After configuring the source, destination, SSH access, and filesystem permissions, run a backup:

```bash
bash scripts/backup_script.sh
```

Install the daily 02:00 schedule separately, under the account that will run the backup:

```bash
bash scripts/backup_script.sh --install-cron
```

Installing the same schedule again preserves existing cron jobs and does not add a duplicate entry. A normal backup run does not edit the crontab. Archive or transfer failures stop the script before it writes a success log.

The script accepts `BACKUP_SOURCE_DIR`, `BACKUP_OUTPUT_DIR`, `BACKUP_REMOTE_SERVER`, `BACKUP_REMOTE_DIR`, and `BACKUP_LOG_FILE` environment overrides. Cron does not inherit your interactive shell's exports; configure the script's defaults or provide those variables in the cron environment for scheduled runs.

## Validate an adapted lab configuration

After deploying reviewed configuration, inspect DNS configuration and resolution with `named-checkconf`, `named-checkzone`, and `dig`; inspect VPN state with `ipsec statusall`; and check backup output, remote transfers, and `crontab -l` separately.

## Repository layout

- `scripts/`: DNS, VPN, backup, and Python lab examples.
- `config/`: BIND9 zone files and strongSwan configuration.
- `logs/`: saved example diagnostic output.
- `outputs/`: example connectivity results.

## Evidence and remaining work

- The saved logs are examples, not a measured incident-resolution dataset. No resolution percentage or backup-volume benchmark is claimed.
- The DNS examples use `1.168.192.in-addr.arpa` for `192.168.1.0/24`; adapt both the zone name and records when changing the subnet.
- A complete rebuild-and-verify record is not included. Add reproducible configuration and command output for any additional services or performance claims.
