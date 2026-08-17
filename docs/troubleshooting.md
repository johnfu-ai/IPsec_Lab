# Troubleshooting Guide

## Namespace Issues

### Namespaces already exist from a previous run
```bash
sudo scripts/teardown.sh
sudo scripts/setup.sh
```

### veth interface not coming up
Check the interface state inside the namespace:
```bash
ip netns exec ipsec-client ip link show veth-c1
```
If the interface shows `DOWN`, bring it up manually:
```bash
ip netns exec ipsec-client ip link set veth-c1 up
```

### Cannot ping between namespaces
1. Verify the bridge is up: `ip link show br-ipsec`
2. Verify veth host-side interfaces are up: `ip link show veth-c0`
3. Check routes inside the namespace: `ip netns exec ipsec-client ip route`
4. Flush any iptables rules that may block forwarding:
   ```bash
   sudo iptables -F FORWARD
   sudo iptables -P FORWARD ACCEPT
   ```

## strongSwan Issues

### charon-systemd fails to start
Check the log file:
```bash
cat logs/server-charon.log
cat logs/client-charon.log
```

Common causes:
- **Address already in use**: Another charon instance is running. Kill it:
  ```bash
  sudo pkill charon-systemd
  ```
- **VICI socket already exists**: Remove stale socket:
  ```bash
  rm -f run/client/charon.vici run/server/charon.vici
  ```
- **Permission denied on private key**: Keys must be mode 0600:
  ```bash
  chmod 600 config/client/swanctl/private/client.key
  chmod 600 config/server/swanctl/private/server.key
  ```

### swanctl --load-all fails
- Verify the VICI socket exists: `ls -la run/*/charon.vici`
- Check charon is running: `pgrep -a charon`
- Try with verbose output: `swanctl --socket unix:///home/john/IPsec_Lab/run/client/charon.vici --load-all --noprompt --raw`

### IKE negotiation fails (no SA established)
1. Check charon logs for "selected proposal" or "no proposal chosen" messages
2. Ensure proposals match between client and server swanctl.conf
3. Verify both sides have the CA certificate installed
4. Check certificate SANs match the expected identities:
   ```bash
   pki --print --in pki/server/server.pem | grep -i "subject\|SAN"
   ```

### IKE_AUTH fails (authentication error)
1. Verify the CA cert is in `x509ca/` on both sides
2. Verify the server cert has `serverAuth` flag and the client cert has `clientAuth`:
   ```bash
   pki --print --in pki/server/server.pem | grep flag
   ```
3. Verify the identity in swanctl.conf matches the certificate CN:
   - Server: `id = CN=ipsec-server.lab.local` must match server cert CN
   - Client: `id = CN=ipsec-client.lab.local` must match client cert CN
4. Check that private keys match their certificates:
   ```bash
   diff <(pki --pub --in pki/client/client.key --type ecdsa) \
        <(pki --pub --in pki/client/client.pem)
   ```

### ESP one-way traffic
If ESP packets flow in one direction only:
1. Check XFRM state on both sides:
   ```bash
   ip netns exec ipsec-client ip xfrm state
   ip netns exec ipsec-server ip xfrm state
   ```
2. Verify both inbound and outbound SAs exist
3. Check XFRM policies match on both sides:
   ```bash
   ip netns exec ipsec-client ip xfrm policy
   ```

## Capture Issues

### tcpdump/tshark permission denied
Must run as root inside the namespace:
```bash
sudo ip netns exec ipsec-capture tcpdump -i veth-m1 -w captures/test.pcap
```

### No ESP packets in capture
1. Verify the capture is running **before** initiating the tunnel
2. Verify promiscuous mode: `ip netns exec ipsec-capture ip link show veth-m1`
3. Check the bridge is forwarding: `bridge fdb show br br-ipsec`

### Capture file is empty
The capture filter may be too restrictive. Try with no filter:
```bash
sudo ip netns exec ipsec-capture tcpdump -i veth-m1 -w captures/all.pcap
```

## WSL2-Specific Issues

### systemd not running
charon-systemd can run without systemd. The scripts start it directly. If the system-level `systemctl start strongswan` is interfering:
```bash
sudo systemctl stop strongswan
sudo systemctl disable strongswan
```

### Kernel parameters per namespace
Some sysctl values may need adjustment inside namespaces:
```bash
ip netns exec ipsec-client sysctl net.ipv4.ip_forward=1
ip netns exec ipsec-client sysctl net.ipv4.conf.all.rp_filter=0
ip netns exec ipsec-client sysctl net.ipv4.conf.veth-c1.rp_filter=0
```

### AppArmor blocking charon
If AppArmor denies charon operations:
```bash
sudo aa-status | grep charon
sudo apt install apparmor-utils
sudo aa-disable /etc/apparmor.d/usr.sbin.charon-systemd
```
