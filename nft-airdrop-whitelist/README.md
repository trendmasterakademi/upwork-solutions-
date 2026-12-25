# Stateful NFT Airdrop & Claim Engine (Merkle Whitelist & Eligibility Checks)

This directory contains a production-grade prototype demonstrating gas-optimized smart contract architecture for whitelist verifying and multi-token holding eligibility rules.

## Core Architecture

### 1. Gas Optimization via Merkle Whitelist
Storing thousands of whitelisted addresses directly on-chain is cost-prohibitive. By utilizing a **Merkle Tree**, we hash the whitelist off-chain and submit only the 32-byte **Merkle Root** to the smart contract.
- **On-chain Storage cost:** \(O(1)\) (single `bytes32` value).
- **Claim verification cost:** \(O(\log N)\) cryptographic hashes, executed at the claimer's expense.
- **Dynamic Updates:** Whitelists can be re-generated and updated via `setMerkleRoot` by the platform owner without resetting any state.

### 2. Multi-Token Holding Eligibility Check
The contract includes dynamic switches for cross-token requirements:
- **ERC-20 Holdings:** Reverts claims unless the user holds a minimum quantity of a specified token (e.g., holding a utility token like $DAO to participate).
- **ERC-721/NFT Holdings:** Reverts claims unless the user owns a specific NFT collection (e.g., exclusive airdrops for holders of a specific genesis collection).

---

## Directory Structure

```text
├── contracts/
│   ├── AirdropClaim.sol      # Main airdrop and eligibility check smart contract
│   ├── MockERC20.sol         # Mock token for simulating airdrops/eligibility
│   └── MockERC721.sol        # Mock NFT for simulating NFT holdings
├── scripts/
│   └── merkleHelper.ts       # Off-chain Merkle proof generation library
├── test/
│   └── AirdropClaim.test.ts  # Comprehensive mocha/chai unit tests
├── hardhat.config.ts         # Hardhat settings & compiler optimization
└── package.json              # Node dependencies
```

---

## Setup & Testing Instructions

Ensure you have [Node.js](https://nodejs.org/) installed, then run:

### 1. Install Dependencies
```bash
npm install
```

### 2. Compile Smart Contracts
```bash
npx hardhat compile
```

### 3. Run Unit Tests
```bash
npx hardhat test
```
This runs the full test suite verifying:
- Successful claims with valid Merkle proofs.
- Double-claim prevention mechanisms.
- Dynamic ERC-20 holding checks.
- Dynamic ERC-721 NFT holding checks.
- Administrative settings.
