#!/bin/bash
# Verify production compose services on ephemeral loopback ports with Caddy's local CA.
# The generated certificate is trusted by these test processes only.
set -euo pipefail
cd "$(dirname "$0")/.."
scratch=$(mktemp -d)
export HARBOR_DOMAIN=localhost HARBOR_BIND=127.0.0.1 HARBOR_HTTP=0 HARBOR_HTTPS=0
compose=(docker compose -p "neon-harbor-test-$$" -f server/compose.yml)
cleanup() {
  "${compose[@]}" down --volumes --remove-orphans
  rm -f "$scratch/ca.crt"
  rmdir "$scratch"
}
trap cleanup EXIT
"${compose[@]}" up -d --wait --build
port=$("${compose[@]}" port proxy 443 | awk -F: '{print $NF}')
for i in {1..20}; do
  if "${compose[@]}" cp proxy:/data/caddy/pki/authorities/local/root.crt "$scratch/ca.crt" 2>/dev/null; then break; fi
  sleep 1
done
curl --fail --ipv4 --cacert "$scratch/ca.crt" --retry 3 "https://localhost:$port/health"
PORT="$port" CA="$scratch/ca.crt" node --input-type=module <<'NODE'
import { readFileSync } from 'node:fs';
import { once } from 'node:events';
import assert from 'node:assert/strict';
import { WebSocket } from 'ws';
const socket = new WebSocket('wss://localhost:' + process.env.PORT + '/ws', {
  family:4, ca:readFileSync(process.env.CA), handshakeTimeout:5000,
});
await once(socket,'open');
socket.send(JSON.stringify({t:'hello',v:1,name:'TLS Probe',room:'public'}));
const [data] = await once(socket,'message');
assert.equal(JSON.parse(data).t,'welcome');
console.log('\nWSS login succeeded with certificate verification.');
socket.close();
NODE
