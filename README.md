# Linux Network Infrastructure Lab

![Linux Network Infrastructure & Monitoring](assets/banner.png)

A start-up's core network services built from scratch on Ubuntu VMs: dual-stack DHCP, master/slave BIND9 DNS, a firewalled Apache web server, automated backups, an IPsec site-to-site VPN, NFS file sharing, and a Scapy ARP-spoofing attack against the same network.

Team course project, TELE 5330 Data Networking, Northeastern University (Fall 2024).

## What I built

| Service | Implementation | Proof it worked |
|---|---|---|
| **DHCP (IPv4 + IPv6)** | ISC DHCP server with a v4 scope and stateful DHCPv6 (`fd00::/64`), custom renew/rebind timers | Full DORA exchange; DHCPv6 lease `fd00::50` bound active |
| **DNS (master + slave)** | BIND9 master with forward, IPv4 reverse and IPv6 reverse zones; A + AAAA records; zone transfers and NOTIFY to a slave | Slave answered `dig` authoritatively (`aa` flag) after the transfer |
| **Web server + firewall** | Apache, UFW (web open, SSH rate-limited, default deny), Fail2Ban | `curl` served the site; final UFW rule set captured |
| **Backup** | Cron-scheduled tar archive of the web root, shipped to a separate backup server; vsftpd for retrieval | Backed-up site (10,918 bytes) pulled back from the backup server over FTP |
| **IPsec VPN** | strongSwan IKEv2 tunnel between two Linux hosts, PSK auth | SA `ESTABLISHED`; ESP child SA `INSTALLED` with AES-CBC-128 / HMAC-SHA2-256 |
| **NFS** | NFS export mounted on a client | File written on the client read back on the server |
| **ARP spoofing (MITM)** | Python + Scapy ARP poisoning, with ARP-table restore on exit | Victim's gateway entry rewritten to the attacker's MAC |

Full command output for each row is in [docs/evidence.md](docs/evidence.md).

## Topology

```
                     ┌──────────────┐
   lease (v4/v6) ◄───┤  DHCP VM     │ 10.0.2.3 / fd00::5
                     └──────────────┘
 ┌─────────────┐     ┌──────────────┐  zone transfer  ┌──────────────┐
 │  Client VM  │────►│ Master DNS   ├────────────────►│  Slave DNS   │
 │             │     │ 10.0.2.7     │     NOTIFY      │  10.0.2.8    │
 └──────┬──────┘     │ fd00::1      │                 │  fd00::2     │
        │            └──────────────┘                 └──────────────┘
        │ HTTP       ┌──────────────┐   cron backup   ┌──────────────┐
        └───────────►│ UFW + Apache ├────────────────►│ Backup VM    │
                     │ 10.0.2.9     │                 │ 10.0.2.10    │
                     └──────────────┘                 │ (vsftpd)     │
                                                      └──────────────┘
   Gateway 10.0.2.1 · IPv4 10.0.2.0/24 · IPv6 fd00::/64
```

| Role | IPv4 | IPv6 |
|---|---|---|
| DHCP server | 10.0.2.3 | fd00::5 |
| Master DNS | 10.0.2.7 | fd00::1 |
| Slave DNS | 10.0.2.8 | fd00::2 |
| Web server | 10.0.2.9 | fd00::3 |
| Backup server | 10.0.2.10 | — |
| Gateway | 10.0.2.1 | — |

## Repository layout

- [`lab/`](lab/): the configs from the running lab, transcribed from its screenshots.
  - `dhcp/dhcpd.conf`, `dhcp/dhcpd6.conf`: the IPv4 scope and the DHCPv6 scope with lease timers.
  - `dns/named.conf.local`, `dns/db.startupdns.com`: the master's zones, transfer/NOTIFY rules and dual-stack records.
  - `firewall/ufw-rules.sh`: the web server's final UFW rule set.
- [`scripts/`](scripts/): reusable versions of the setup, generalized to `example.com` / `192.168.1.0/24`.
  - `dns_config.sh`: BIND9 forward and reverse zones.
  - `vpn_setup.sh` + `config/vpn.conf`: strongSwan IKEv2 (the PSK is read from the environment, never hardcoded).
  - `backup_script.sh`: tar archive, SCP transfer, and an idempotent cron install.
  - `python_mitm_attack.py`: the Scapy ARP-spoofing exercise.
- [`docs/evidence.md`](docs/evidence.md): command output proving each service.
- `logs/`, `outputs/`: sample diagnostic output.

## Run the scripts

The scripts target Ubuntu and write system configuration, so use disposable lab VMs and adapt the addresses, subnets, paths and credentials first.

```bash
git clone https://github.com/Jeevanandh32/Adhoc-Network-Infrastructure-using-Linux.git
cd Adhoc-Network-Infrastructure-using-Linux

for f in scripts/*.sh; do bash -n "$f"; done   # syntax check, changes nothing
bash scripts/backup_script.sh              # one backup run
bash scripts/backup_script.sh --install-cron   # daily 02:00 schedule, no duplicate entries
```

`backup_script.sh` accepts `BACKUP_SOURCE_DIR`, `BACKUP_OUTPUT_DIR`, `BACKUP_REMOTE_SERVER`, `BACKUP_REMOTE_DIR` and `BACKUP_LOG_FILE`. Cron doesn't inherit your shell's exports, so set them in the cron environment for scheduled runs. An archive or transfer failure stops the script before it logs success.

Verify with `named-checkconf`, `named-checkzone` and `dig` for DNS, `ipsec statusall` for the VPN, `dhcpd -t` and the lease files for DHCP, and `crontab -l` for the backup schedule.

## What I'd do differently

- **Move the DHCP pool off the static addresses.** The v4 range (10.0.2.2–30) overlaps the servers' static IPs; a pool such as .100–.200 removes the risk of a conflict.
- **Test the VPN across two subnets.** Both peers sat on 10.0.2.0/24, so the tunnel proves IKEv2/ESP negotiation but not routing between sites.
- **Encrypt the backup path end to end.** Retrieval used plain FTP; SFTP or rsync over SSH would protect the archive in transit.

The lab VMs have since been retired; the configs and output above come from the running lab.
