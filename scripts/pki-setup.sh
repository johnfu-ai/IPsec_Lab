#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKI_DIR="${LAB_DIR}/pki"
PKI_CMD="/usr/bin/pki"

mkdir -p "${PKI_DIR}"/{ca,client,server}

# DN components
CA_DN="C=US, O=IPsec Lab, CN=IPsec Lab Root CA"
SERVER_DN="C=US, O=IPsec Lab, CN=ipsec-server.lab.local"
CLIENT_DN="C=US, O=IPsec Lab, CN=ipsec-client.lab.local"

SERVER_IP="10.10.0.20"
CLIENT_IP="10.10.0.10"

echo "=== strongSwan PKI Setup ==="
echo "Using: $(${PKI_CMD} --version 2>&1 | head -1)"
echo ""

echo "--- Generating CA ECDSA-256 key ---"
${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/ca/ca.key" 2>/dev/null
echo "  Created: ${PKI_DIR}/ca/ca.key"

echo "--- Creating self-signed CA certificate ---"
${PKI_CMD} --self --in "${PKI_DIR}/ca/ca.key" --type ecdsa \
    --dn "${CA_DN}" --ca --lifetime 3650 \
    --outform pem > "${PKI_DIR}/ca/ca.pem"
echo "  Created: ${PKI_DIR}/ca/ca.pem"

echo ""
echo "--- Generating Server ECDSA-256 key ---"
${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/server/server.key" 2>/dev/null
echo "  Created: ${PKI_DIR}/server/server.key"

echo "--- Creating Server CSR ---"
${PKI_CMD} --req --in "${PKI_DIR}/server/server.key" --type ecdsa \
    --dn "${SERVER_DN}" --san "ip:${SERVER_IP}" \
    --outform pem > "${PKI_DIR}/server/server.csr"
echo "  Created: ${PKI_DIR}/server/server.csr"

echo "--- Issuing Server certificate ---"
${PKI_CMD} --issue --in "${PKI_DIR}/server/server.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag serverAuth --san "ip:${SERVER_IP}" \
    --lifetime 730 --outform pem > "${PKI_DIR}/server/server.pem"
echo "  Created: ${PKI_DIR}/server/server.pem"

echo ""
echo "--- Generating Client ECDSA-256 key ---"
${PKI_CMD} --gen --type ecdsa --size 256 --outform pem \
    > "${PKI_DIR}/client/client.key" 2>/dev/null
echo "  Created: ${PKI_DIR}/client/client.key"

echo "--- Creating Client CSR ---"
${PKI_CMD} --req --in "${PKI_DIR}/client/client.key" --type ecdsa \
    --dn "${CLIENT_DN}" --san "ip:${CLIENT_IP}" \
    --outform pem > "${PKI_DIR}/client/client.csr"
echo "  Created: ${PKI_DIR}/client/client.csr"

echo "--- Issuing Client certificate ---"
${PKI_CMD} --issue --in "${PKI_DIR}/client/client.csr" --type pkcs10 \
    --cacert "${PKI_DIR}/ca/ca.pem" --cakey "${PKI_DIR}/ca/ca.key" \
    --flag clientAuth --san "ip:${CLIENT_IP}" \
    --lifetime 730 --outform pem > "${PKI_DIR}/client/client.pem"
echo "  Created: ${PKI_DIR}/client/client.pem"

echo ""
echo "=== Verifying certificates ==="
echo "--- CA Certificate ---"
${PKI_CMD} --print --in "${PKI_DIR}/ca/ca.pem" | grep -E "subject|issuer|serial|validity|keyid"
echo ""
echo "--- Server Certificate ---"
${PKI_CMD} --print --in "${PKI_DIR}/server/server.pem" | grep -E "subject|issuer|serial|validity|keyid|flag|SAN"
echo ""
echo "--- Client Certificate ---"
${PKI_CMD} --print --in "${PKI_DIR}/client/client.pem" | grep -E "subject|issuer|serial|validity|keyid|flag|SAN"

echo ""
echo "--- Verification against CA ---"
${PKI_CMD} --verify --in "${PKI_DIR}/server/server.pem" --cacert "${PKI_DIR}/ca/ca.pem"
${PKI_CMD} --verify --in "${PKI_DIR}/client/client.pem" --cacert "${PKI_DIR}/ca/ca.pem"

echo ""
echo "=== Installing certificates into strongSwan config directories ==="

# Server config
cp "${PKI_DIR}/ca/ca.pem" "${LAB_DIR}/config/server/swanctl/x509ca/ca.pem"
cp "${PKI_DIR}/server/server.pem" "${LAB_DIR}/config/server/swanctl/x509/server.pem"
cp "${PKI_DIR}/server/server.key" "${LAB_DIR}/config/server/swanctl/private/server.key"
chmod 600 "${LAB_DIR}/config/server/swanctl/private/server.key"

# Client config
cp "${PKI_DIR}/ca/ca.pem" "${LAB_DIR}/config/client/swanctl/x509ca/ca.pem"
cp "${PKI_DIR}/client/client.pem" "${LAB_DIR}/config/client/swanctl/x509/client.pem"
cp "${PKI_DIR}/client/client.key" "${LAB_DIR}/config/client/swanctl/private/client.key"
chmod 600 "${LAB_DIR}/config/client/swanctl/private/client.key"

echo "  Server: x509ca/ca.pem, x509/server.pem, private/server.key"
echo "  Client: x509ca/ca.pem, x509/client.pem, private/client.key"
echo ""
echo "=== PKI setup complete ==="
echo "Next: make generate  (rerun the lab + rebuild captures/learning/)"
