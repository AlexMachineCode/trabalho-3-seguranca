#!/usr/bin/env bash

iptables -t nat -F 2>/dev/null || true
iptables -F 2>/dev/null || true
iptables -P FORWARD ACCEPT 2>/dev/null || true

iptables -t nat -A PREROUTING -d 10.10.0.254 -p tcp --dport 80 -j DNAT --to-destination 10.10.0.20:80 2>/dev/null || true
iptables -t nat -A PREROUTING -d 10.10.0.254 -p tcp --dport 443 -j DNAT --to-destination 10.10.0.20:443 2>/dev/null || true
iptables -t nat -A POSTROUTING -d 10.10.0.20 -p tcp --dport 80 -j MASQUERADE 2>/dev/null || true
iptables -t nat -A POSTROUTING -d 10.10.0.20 -p tcp --dport 443 -j MASQUERADE 2>/dev/null || true

exec sleep infinity