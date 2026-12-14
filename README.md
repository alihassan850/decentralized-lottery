# Decentralized USDC Lottery

Assignment 09 | Solidity 0.8.24 | Foundry

## Objective
Accept test USDC, trigger timed draws via Automation, select winners with VRF v2.5, and reopen rounds.

## Project layout
- `src/Assignment.sol` — implementation
- `test/Assignment.t.sol` — local Foundry tests
- `script/Deploy.s.sol` — deployment entry point
- `setup.sh` — pinned library installation
- `.github/workflows/ci.yml` — build/test workflow

## Getting started
Install Foundry from https://getfoundry.sh/introduction/installation/ and Git. From this repository:

```bash
bash setup.sh
forge build
forge test -vvv
```

## Deploy
Start `anvil` in a separate terminal. Import a dedicated test-only signer with `cast wallet import test-deployer --interactive` (never commit keys). Set any variables documented below; use `cp .env.example .env`, edit, then `set -a; source .env; set +a`.

```bash
forge script script/Deploy.s.sol:Deploy --rpc-url http://127.0.0.1:8545 --account test-deployer --sender YOUR_SIGNER_ADDRESS --broadcast
```

Replace the RPC URL with a configured testnet URL for live testing. Fund the signer with test ETH. Do not use mainnet or real funds.

## Demonstration and design notes
Local mock uses 6-decimal USDC. Approve the entry fee (5e6), enter, advance time, request a draw, call the mock coordinator to fulfill, then winner claims. `forge test --match-test testDrawAndClaim -vvvv` exercises the entire state transition.

Live configuration: set `LOCAL_MODE=false`; obtain a supported testnet USDC, coordinator, gas lane and confirmation count from official network documentation. Create/fund a VRF v2.5 subscription, deploy the lottery, register it as consumer, then request a draw using the local manual/keeper flow. **Legacy Automation is no longer available for new live deployments:** Chainlink documents testnet v2.1 sunset on June 24, 2026 and mainnet v2.1 sunset on July 31, 2026. The original assignment API is preserved for classroom exercises. For a current decentralized deployment, migrate to Chainlink Runtime Environment (CRE): schedule a cron trigger, read `eligible()` with the EVM read capability, and when eligible deliver a CRE report to a compatible receiver that invokes `performUpkeep(bytes(""))`. Use the official receiver security pattern, simulate the workflow, and request CRE deployment access. A deployed CRE workflow and receiver are not included. See https://docs.chain.link/cre/overview and https://docs.chain.link/chainlink-automation/introduction. An optional local Cast keeper is provided for development; it is not decentralized Chainlink Automation. The implementation uses an ABI-compatible minimal coordinator/consumer interface and a fixed coordinator rather than the official upgradeable/migratable consumer base. Verify service availability and compatibility for the chosen chain. No live fulfillment has been verified. A stuck VRF request requires an operational recovery design (not included); do not cancel/re-request randomness to choose a winner. Pull-based payouts avoid external calls during fulfillment. For learning only, not a public gambling service.

References: https://docs.chain.link/vrf/v2-5/getting-started and https://docs.chain.link/chainlink-automation.

## Verification status
Educational starter project. Source and tests supplied; not independently compiled or executed in the generation environment. Run the commands above and record actual output before claiming passing tests or deployed addresses. Not audited or production-ready.

For the local keeper, set `LOTTERY_ADDRESS`, `KEEPER_ACCOUNT` and `RPC_URL` and run `bash scripts/local-keeper.sh` whenever you want to check a draw. A manual call to the local mock coordinator is still required to fulfill local VRF requests.
