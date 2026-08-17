IPsec Lab — learning capture set
================================

Generated from a live Docker run (client 10.10.0.10 → server 10.10.0.20).

full-session.pcap              Raw capture: IKE (UDP 500/4500) + ESP (proto 50)
00-protocol-hierarchy.txt      Protocol tree
01-packet-summary.txt          One line per packet (the map of the session)
02-ike-sa-init-verbose.txt     Full decode of IKE_SA_INIT (plaintext, type 34)
02-ike-sa-init-hex.txt         Hex dump of IKE_SA_INIT
03-ike-auth-verbose.txt        IKE_AUTH outer header (payloads encrypted, type 35)
03-ike-auth-hex.txt            Hex dump of IKE_AUTH
03b-create-child-sa-verbose.txt CREATE_CHILD_SA for tunnel mode (type 36)
04-esp-fields.txt              ESP SPI / sequence / length
04-esp-verbose.txt             ESP header decode (inner ICMP stays encrypted)
05-ike-spis.txt                IKE initiator/responder SPIs per packet
06-sa-xfrm-state.txt           swanctl SAs + Linux XFRM keys (lab session only)
07-full-session.json           tshark JSON
08-statistics.txt              Counts and unique ESP SPIs
09-client-charon.log           strongSwan initiator log (payload-level)
10-server-charon.log           strongSwan responder log (payload-level)

Re-generate:
  ./scripts/generate-learning-artifacts.sh

Walkthrough (Chinese / English):
  docs/learning/ike-esp-messages.zh.md
  docs/learning/ike-esp-messages.en.md

Read the pcap:
  tshark -r full-session.pcap
  tshark -r full-session.pcap -Y "isakmp.exchangetype == 34" -V
