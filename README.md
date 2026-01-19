# PadSuccess

A smart contract system for tracking the success rate of token launchpad operators and issuing corresponding reputation tokens for performance assessment on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

PadSuccess is a decentralized reputation tracking system designed for the token launchpad ecosystem. It enables launchpad operators to build verifiable track records through on-chain performance metrics. Operators earn reputation tokens (PADREP) based on their launch success rates, providing transparent and immutable performance data for investors and participants.

## Features

### Operator Registration and Management
- Self-registration system for launchpad operators
- Operator activation/deactivation by contract owner
- Complete launch history tracking per operator

### Launch Tracking
- Create and track individual token launches
- Finalize launches with success/failure outcomes
- Immutable launch records with timestamps

### Reputation System
- Tiered reputation levels based on success rate:
  - **Platinum**: 90%+ success rate (100 tokens per successful launch)
  - **Gold**: 75-89% success rate (50 tokens per successful launch)
  - **Silver**: 50-74% success rate (25 tokens per successful launch)
  - **Bronze**: 25-49% success rate (10 tokens per successful launch)
  - **Unranked**: Below 25% success rate

### Fungible Reputation Token (PADREP)
- Transferable reputation tokens
- Automatic minting upon successful launches
- Token standard compliance with name, symbol, and decimals

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Token Name | PadSuccess Reputation Token |
| Token Symbol | PADREP |
| Decimals | 0 |
| Epoch | Latest |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-OPERATOR-NOT-FOUND | Operator address not registered |
| u102 | ERR-OPERATOR-ALREADY-EXISTS | Operator already registered |
| u103 | ERR-INVALID-SUCCESS-RATE | Invalid success rate value |
| u104 | ERR-LAUNCH-NOT-FOUND | Launch ID does not exist |
| u105 | ERR-LAUNCH-ALREADY-FINALIZED | Launch has already been finalized |
| u106 | ERR-INVALID-AMOUNT | Invalid token transfer amount |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/PadSuccess.git
cd PadSuccess
```

2. Navigate to the contract directory:
```bash
cd PadSuccess_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage

### Interacting via Clarinet Console

Start the Clarinet console:
```bash
cd PadSuccess_contract
clarinet console
```

### Example Workflows

#### Register as an Operator
```clarity
(contract-call? .PadSuccess register-operator)
```

#### Create a New Token Launch
```clarity
(contract-call? .PadSuccess create-launch "MyToken")
```

#### Finalize a Launch (Success)
```clarity
(contract-call? .PadSuccess finalize-launch u0 true)
```

#### Finalize a Launch (Failure)
```clarity
(contract-call? .PadSuccess finalize-launch u0 false)
```

#### Check Operator Success Rate
```clarity
(contract-call? .PadSuccess get-success-rate 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Operator Reputation Tier
```clarity
(contract-call? .PadSuccess get-reputation-tier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Check Reputation Token Balance
```clarity
(contract-call? .PadSuccess get-reputation-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Transfer Reputation Tokens
```clarity
(contract-call? .PadSuccess transfer u10 tx-sender 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG none)
```

## Contract Functions

### Public Functions

#### register-operator
Registers the caller as a new launchpad operator.

**Parameters:** None

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .PadSuccess register-operator)
;; Returns: (ok true)
```

---

#### create-launch
Creates a new token launch record for the calling operator.

**Parameters:**
- `token-name` (string-ascii 64): Name of the token being launched

**Returns:** `(response uint uint)` - Returns the launch ID on success

**Example:**
```clarity
(contract-call? .PadSuccess create-launch "MyAwesomeToken")
;; Returns: (ok u0)
```

---

#### finalize-launch
Finalizes a launch with the outcome (success or failure). Only callable by the contract owner or the launch operator.

**Parameters:**
- `launch-id` (uint): The ID of the launch to finalize
- `was-successful` (bool): Whether the launch was successful

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .PadSuccess finalize-launch u0 true)
;; Returns: (ok true)
```

---

#### deactivate-operator
Deactivates an operator, preventing them from creating new launches. Only callable by the contract owner.

**Parameters:**
- `operator` (principal): The operator address to deactivate

**Returns:** `(response bool uint)`

---

#### reactivate-operator
Reactivates a previously deactivated operator. Only callable by the contract owner.

**Parameters:**
- `operator` (principal): The operator address to reactivate

**Returns:** `(response bool uint)`

---

#### transfer
Transfers reputation tokens between accounts.

**Parameters:**
- `amount` (uint): Number of tokens to transfer
- `sender` (principal): Address sending the tokens
- `recipient` (principal): Address receiving the tokens
- `memo` (optional buff 34): Optional memo for the transfer

**Returns:** `(response bool uint)`

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-operator` | `operator: principal` | `(optional {...})` | Returns operator profile data |
| `get-launch` | `launch-id: uint` | `(optional {...})` | Returns launch details |
| `get-success-rate` | `operator: principal` | `(response uint uint)` | Returns success rate (0-100) |
| `get-reputation-tier` | `operator: principal` | `(response string uint)` | Returns tier name |
| `get-total-operators` | None | `uint` | Total registered operators |
| `get-total-launches` | None | `uint` | Total launches created |
| `get-reputation-balance` | `account: principal` | `uint` | Token balance |
| `get-operator-launch-at-index` | `operator: principal, index: uint` | `(optional uint)` | Launch ID at index |
| `get-operator-launch-count` | `operator: principal` | `uint` | Total launches by operator |
| `is-operator-registered` | `operator: principal` | `bool` | Registration status |
| `get-name` | None | `(response string uint)` | Token name |
| `get-symbol` | None | `(response string uint)` | Token symbol (PADREP) |
| `get-decimals` | None | `(response uint uint)` | Token decimals (0) |
| `get-total-supply` | None | `(response uint uint)` | Total token supply |

## Deployment

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your deployment settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

After deployment, verify the contract by:

1. Checking contract exists on the explorer
2. Calling read-only functions to verify initial state:
```clarity
(contract-call? '<deployed-address>.PadSuccess get-total-operators)
;; Should return: u0

(contract-call? '<deployed-address>.PadSuccess get-total-launches)
;; Should return: u0
```

## Security Notes

### Access Control
- **Contract Owner**: The deployer address becomes the immutable contract owner with privileges to:
  - Finalize any launch
  - Deactivate/reactivate operators
- **Operators**: Can only manage their own launches and must be active to create new launches
- **Token Transfers**: Users can only transfer tokens from their own account

### Important Considerations

1. **Immutable Contract Owner**: The contract owner is set at deployment time to `tx-sender` and cannot be changed. Ensure the deploying wallet is properly secured.

2. **Launch Finalization**: Once a launch is finalized, it cannot be changed. Verify launch outcomes carefully before finalizing.

3. **Operator Registration**: Registration is permissionless. Anyone can register as an operator, but their reputation must be earned through successful launches.

4. **Token Minting**: Reputation tokens are only minted upon successful launch finalization. There is no other minting mechanism, ensuring tokens represent actual performance.

5. **Success Rate Calculation**: Success rate is calculated as `(successful-launches * 100) / total-launches`. A new operator with zero launches has a 0% success rate.

6. **No Token Burning**: The contract does not include a burn mechanism. Reputation tokens remain in circulation once minted.

### Audit Recommendations

Before mainnet deployment:
- Conduct a thorough security audit
- Test all edge cases on testnet
- Verify access control mechanisms
- Review token economics and tier thresholds

## Project Structure

```
PadSuccess/
├── README.md
├── .gitignore
└── PadSuccess_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── PadSuccess.clar
    ├── settings/
    ├── tests/
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

## License

This project is open source. Please check the repository for specific license terms.
