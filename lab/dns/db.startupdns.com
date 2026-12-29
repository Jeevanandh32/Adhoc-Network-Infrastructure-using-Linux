; /etc/bind/db.startupdns.com on the master DNS VM.
; Dual-stack (A + AAAA) records for both name servers and the web server.
; Transcribed from the lab screenshots (TELE 5330, Fall 2024).
$TTL    604800
@       IN      SOA     localhost. root.localhost. (
                        2024120101      ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.startupdns.com.
@       IN      NS      ns2.startupdns.com.
;
ns1     IN      A       10.0.2.7
ns1     IN      AAAA    fd00::1
;
ns2     IN      A       10.0.2.8
ns2     IN      AAAA    fd00::2
;
www     IN      A       10.0.2.9
www     IN      AAAA    fd00::3
