# Lab evidence

Command output from the running lab (VirtualBox VMs on Ubuntu, 10.0.2.0/24 and fd00::/64), transcribed from the screenshots in the project report. Lines cut off in a screenshot end in `…`.

## DHCPv4: full DORA exchange

`systemctl status isc-dhcp-server` on the DHCP VM (10.0.2.3):

```
dhcp1 dhcpd[2347]: DHCPDISCOVER from 08:00:27:20:f8:0f (jeevana… via enp0…
dhcp1 dhcpd[2347]: DHCPOFFER on 10.0.2.5 to 08:00:27:20:f8:0f (…
dhcp1 dhcpd[2347]: DHCPREQUEST for 10.0.2.5 (10.0.2.3) from 08:…
dhcp1 dhcpd[2347]: DHCPACK on 10.0.2.5 to 08:00:27:20:f8:0f (je…
dhcp1 dhcpd[2347]: DHCPRELEASE of 10.0.2.5 from 08:00:27:20:f8:…
dhcp1 dhcpd[2347]: DHCPDISCOVER from 08:00:27:20:f8:0f via enp0…
dhcp1 dhcpd[2347]: DHCPOFFER on 10.0.2.5 to 08:00:27:20:f8:0f (…
dhcp1 dhcpd[2347]: DHCPREQUEST for 10.0.2.5 (10.0.2.3) from 08:…
dhcp1 dhcpd[2347]: DHCPACK on 10.0.2.5 to 08:00:27:20:f8:0f (je…
```

The client released its lease and got the same address back on the next DORA.

## DHCPv6: stateful lease from the pool

`systemctl status isc-dhcp-server6`:

```
dhcp1 dhcpd[2080]: Solicit message from fe80::a00:27ff:fe20:f80…
dhcp1 dhcpd[2080]: Picking pool address fd00::50
dhcp1 dhcpd[2080]: Advertise NA: address fd00::50 to client wit…
dhcp1 dhcpd[2080]: Request message from fe80::a00:27ff:fe20:f80…
dhcp1 dhcpd[2080]: Reply NA: address fd00::50 to client with du…
```

`/var/lib/dhcp/dhcpd6.leases`:

```
iaaddr fd00::50 {
  binding state active;
  preferred-life 604800;
  max-life 2592000;
  ends 3 2025/01/01 06:37:50;
}
```

## DNS: the slave answers authoritatively after a zone transfer

The master logged `all zones loaded`, sent NOTIFY for `startupdns.com` and both reverse zones, and received the slave's transfer request (`client … 10.0.2.8#47754: recei…`). A client then queried the **slave**:

```
$ dig @10.0.2.8 www.startupdns.com
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 31222
;; flags: qr aa rd ra; QUERY: 1, ANSWER: 1, AUTHORITY: 2, ADDITIONAL: 5

;; ANSWER SECTION:
www.startupdns.com.     604800  IN      A       10.0.2.9

;; AUTHORITY SECTION:
startupdns.com.         604800  IN      NS      ns1.startupdns.com.
startupdns.com.         604800  IN      NS      ns2.startupdns.com.

;; ADDITIONAL SECTION:
ns1.startupdns.com.     604800  IN      A       10.0.2.7
ns2.startupdns.com.     604800  IN      A       10.0.2.8
ns1.startupdns.com.     604800  IN      AAAA    fd00::1
ns2.startupdns.com.     604800  IN      AAAA    fd00::2

;; Query time: 4 msec
;; SERVER: 10.0.2.8#53(10.0.2.8)
```

The `aa` flag shows the slave is authoritative for the zone, so it holds a transferred copy rather than forwarding the query.

## IPsec: IKEv2 tunnel established between two Linux hosts

`ipsec statusall` on host A (10.0.2.5); host B (10.0.2.11) shows the matching SA:

```
Connections:
     my_vpn:  10.0.2.5...10.0.2.11  IKEv1/2
     my_vpn:   local:  [machineA] uses pre-shared key authentication
     my_vpn:   remote: [machineB] uses pre-shared key authentication
     my_vpn:   child:  10.0.2.0/24 === 10.0.2.0/24 TUNNEL
Security Associations (1 up, 0 connecting):
     my_vpn[2]: ESTABLISHED 16 seconds ago, 10.0.2.5[machineA]...10.0.2.11[machineB]
     my_vpn[2]: IKE proposal: AES_CBC_128/HMAC_SHA2_256_128/PRF_AES128_XCBC/ECP_256
     my_vpn{1}:  INSTALLED, TUNNEL, reqid 1, ESP SPIs: c1bd7d19_i c6fbda09_o
     my_vpn{1}:  AES_CBC_128/HMAC_SHA2_256_128, 0 bytes_i, 0 bytes_o, rekeying in 42 minutes
```

## Web server and firewall

`curl http://10.0.2.9` returned the Apache page (`Apache2 Ubuntu Default Page: It works`), and `systemctl status apache2` showed the service active. Final `ufw status` on the web server:

```
To                         Action      From
--                         ------      ----
80/tcp                     ALLOW       Anywhere
443/tcp                    ALLOW       Anywhere
Apache Full                ALLOW       Anywhere
22/tcp                     LIMIT       Anywhere
2202/tcp                   ALLOW       Anywhere
(and the same rules for v6)
```

## Backup: archive retrieved from the backup server over FTP

vsftpd ran on the backup VM (10.0.2.10), which held the web server's backup in `/backup/html`:

```
$ ftp 10.0.2.10
220 (vsFTPd 3.0.3)
230 Login successful.
ftp> cd html
250 Directory successfully changed.
ftp> get index.html
150 Opening BINARY mode data connection for index.html (10918 bytes).
226 Transfer complete.
10918 bytes received in 0.00 secs (5.4975 MB/s)
```

## NFS: a write on the client appears on the server

```
client$ df -h            # 10.0.2.5:/srv/nfs_share  25G  11G  13G  47% /mnt/nfs_client_share
client$ echo "Testing NFS from client" > /mnt/nfs_client_share/textfile.txt
server$ cat /srv/nfs_share/textfile.txt
Testing NFS from client
```

## ARP spoofing (Scapy): the victim's gateway entry points at the attacker

`sudo python3 mitm_arp_poison.py 10.0.2.12 10.0.2.1` (victim, gateway), then `arp -a` on the victim:

```
_gateway (10.0.2.1) at 08:00:27:e2:aa:e2 [ether] on enp0s3
? (10.0.2.11) at 08:00:27:e2:aa:e2 [ether] on enp0s3
```

The gateway's IP now maps to the attacker's MAC (the same MAC as 10.0.2.11), so the victim's off-subnet traffic goes through the attacker. The script had read the real gateway MAC as `52:54:00:12:35:00`. The script restores the ARP tables when it stops.
