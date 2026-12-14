#!/usr/bin/env bash
# Local development only, not Chainlink Automation or CRE.
set -euo pipefail
: "${RPC_URL:?set local RPC URL}"
: "${LOTTERY_ADDRESS:?set lottery address}"
: "${KEEPER_ACCOUNT:?set test keystore account}"
ready=$(cast call "$LOTTERY_ADDRESS" 'eligible()(bool)' --rpc-url "$RPC_URL")
if [[ "$ready" == true ]]; then
  cast send "$LOTTERY_ADDRESS" 'performUpkeep(bytes)' 0x --rpc-url "$RPC_URL" --account "$KEEPER_ACCOUNT"
else
  echo "Draw not ready"
fi
