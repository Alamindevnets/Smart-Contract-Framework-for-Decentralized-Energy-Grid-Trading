# Smart Contract Framework for Decentralized Energy Grid Trading

A decentralized peer-to-peer (P2P) energy trading platform built on the Stacks blockchain, secured by Bitcoin. This platform enables prosumers (consumers who also produce renewable energy) to securely and transparently trade their surplus energy directly with local consumers.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Smart Contracts](#smart-contracts)
- [Technology Stack](#technology-stack)
- [Prerequisites](#prerequisites)
- [Setup](#setup)
- [Testing](#testing)
- [Project Structure](#project-structure)
- [Development](#development)
- [Contributing](#contributing)
- [License](#license)

## Overview

The Stacks Energy Grid Trading platform eliminates centralized intermediaries in energy trading, reduces transaction costs, and leverages the Clarity smart contract language for deterministic, auditable energy settlements. The system operates as a decentralized auction market where prosumers register their Distributed Energy Resources (DERs) and smart meters on-chain, and energy is traded based on real-time or time-slotted availability.

## Features

- **Decentralized Trading**: Eliminates the need for a central utility company to manage P2P energy trades
- **Transparency**: Records all energy generation, consumption, and trading transactions immutably on the Stacks blockchain
- **Efficiency**: Automates the trade matching and settlement process using Clarity smart contracts
- **Tokenization**: Implements a SIP-010 Fungible Token to represent energy capacity/value traded on the platform
- **Privacy**: Utilizes Gaia for secure, private storage of high-frequency smart meter readings and user metadata

## Architecture

The system operates as a Decentralized Auction Market with the following core modules:

1. **Identity Module**: User registration and authorization management
2. **Asset Tokenization Module**: Creation and management of the Fungible Energy Token (SIP-010)
3. **Order Management Module**: Functions for creating, canceling, and fulfilling buy/sell orders
4. **Settlement Module**: Atomic exchange of Energy Tokens for currency (STX or sBTC)
5. **Data Registry Module**: On-chain registry for meter hashes and off-chain Gaia URIs

## Smart Contracts

The platform consists of the following modular smart contracts:

### 1. ft-energy-token (Asset Tokenization)
Defines, mints, transfers, and burns the fungible token used to represent the tradable unit of energy capacity/value.

### 2. prosumer-registry (Identity and Meter Data)
Registers and authorizes prosumer addresses and links them to their unique smart meter identifiers.

### 3. p2p-auction-market (Order Book & Matching)
Manages the decentralized, non-custodial order book for matching buyers and sellers.

## Technology Stack

- **Blockchain Layer**: Stacks 2.5 (secured by Bitcoin)
- **Smart Contract Language**: Clarity v2.1
- **Storage Layer**: Gaia decentralized storage for off-chain metadata
- **Testing Framework**: Vitest with Clarinet SDK
- **Standards**: SIP-010, SIP-018, SIP-019, SIP-028/029 (sBTC)

## Prerequisites

- Node.js (version 18 or higher)
- npm (version 8 or higher)
- Clarinet CLI

## Setup

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd Smart-Contract-Framework-for-Decentralized-Energy-Grid-Trading
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

## Testing

Run the test suite using Vitest:

```bash
npm test
```

For detailed test reports with coverage and costs analysis:

```bash
npm run test:report
```

To run tests in watch mode (automatically re-runs tests when files change):

```bash
npm run test:watch
```

## Project Structure

```
.
├── Clarinet.toml              # Main project configuration
├── package.json               # Node.js dependencies and scripts
├── tsconfig.json              # TypeScript configuration
├── vitest.config.js           # Vitest testing configuration
├── settings/
│   └── Devnet.toml            # Development network configuration
├── contracts/                 # Smart contracts (Clarity)
├── tests/                     # Unit tests
└── docs/                      # Documentation
```

## Development

### VS Code Tasks

This project includes predefined VS Code tasks for common development operations:

- **check contracts**: Validates smart contract syntax
- **npm test**: Runs the test suite

### Smart Contract Development

1. Add new contracts to the `contracts/` directory
2. Update `Clarinet.toml` with contract configurations
3. Write unit tests in the `tests/` directory
4. Run tests to validate contract functionality

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a pull request

## License

This project is licensed under the MIT License.