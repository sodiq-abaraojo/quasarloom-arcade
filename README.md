# QuasarLoom Arcade

[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-blue)](https://docs.stacks.co/docs/clarity)
[![License](https://img.shields.io/badge/License-ISC-green.svg)](LICENSE)
[![Test Status](https://img.shields.io/badge/Tests-Passing-brightgreen.svg)](#testing)

## Overview

QuasarLoom Arcade is a lean, extensible on-chain gaming kernel built on the Stacks blockchain. It provides a comprehensive smart contract solution for running competitive game loops with NFT collectibles, player management, leaderboards, and automated prize distribution systems.

### Key Features

- **Game Asset NFTs**: Mint and manage non-fungible game assets with rich metadata including rarity and power levels
- **Player Registration**: On-chain player onboarding with configurable entry fees
- **Leaderboard System**: Track player scores, games played, and total rewards
- **Admin Controls**: Secure admin whitelist system for operational authority delegation
- **Prize Distribution**: Automated reward calculation and distribution framework
- **Security Guards**: Input validation, principal safety checks, and transfer permissions

## Architecture

### Core Components

1. **Game Assets (NFTs)**
   - Unique collectibles with metadata (name, description, rarity, power-level)
   - Secure transfer mechanisms with ownership validation
   - Admin-controlled minting system

2. **Player Management**
   - Registration system with STX fee collection
   - Comprehensive player statistics tracking
   - Leaderboard integration

3. **Administration**
   - Whitelist-based admin system
   - Secure privilege escalation controls
   - Game configuration management

4. **Rewards System**
   - Score-based reward calculation
   - Automated distribution to top players
   - Configurable prize pools

## Smart Contract Interface

### Public Functions

#### Administration

```clarity
;; Add a new admin to the whitelist
(define-public (add-game-admin (new-admin principal)))

;; Initialize game parameters
(define-public (initialize-game (entry-fee uint) (max-entries uint)))
```

#### Game Assets

```clarity
;; Mint a new game asset NFT
(define-public (mint-game-asset 
  (name (string-ascii 50))
  (description (string-ascii 200))
  (rarity (string-ascii 20))
  (power-level uint)))

;; Transfer game asset to another player
(define-public (transfer-game-asset (token-id uint) (recipient principal)))
```

#### Player Operations

```clarity
;; Register as a new player
(define-public (register-player))

;; Update player score (admin only)
(define-public (update-player-score (player principal) (new-score uint)))

;; Distribute rewards to top players
(define-public (distribute-bitcoin-rewards))
```

### Read-Only Functions

```clarity
;; Check if principal is an admin
(define-read-only (is-game-admin (sender principal)))

;; Get top players (placeholder for future sorting implementation)
(define-read-only (get-top-players))
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u2 | ERR-INVALID-GAME-ASSET | Invalid or non-existent game asset |
| u3 | ERR-INSUFFICIENT-FUNDS | Insufficient STX balance |
| u4 | ERR-TRANSFER-FAILED | NFT transfer operation failed |
| u5 | ERR-LEADERBOARD-FULL | Maximum leaderboard entries reached |
| u6 | ERR-ALREADY-REGISTERED | Player already registered |
| u7 | ERR-INVALID-REWARD | Invalid reward configuration |
| u8 | ERR-INVALID-INPUT | Invalid input parameters |
| u9 | ERR-INVALID-SCORE | Score outside valid range (0-10000) |
| u10 | ERR-INVALID-FEE | Fee outside valid range (1-1000) |
| u11 | ERR-INVALID-ENTRIES | Max entries outside valid range (1-500) |
| u12 | ERR-PLAYER-NOT-FOUND | Player not found in leaderboard |

## Configuration

### Default Parameters

- **Game Fee**: 10 µSTX (configurable)
- **Max Leaderboard Entries**: 50 players (configurable)
- **Score Range**: 0-10,000 points
- **Power Level Range**: 0-1,000 units
- **Entry Fee Range**: 1-1,000 µSTX
- **Max Entries Range**: 1-500 players

## Development Setup

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) v16 or higher
- [Git](https://git-scm.com/)

### Installation

1. Clone the repository:

```bash
git clone https://github.com/sodiq-abaraojo/quasarloom-arcade.git
cd quasarloom-arcade
```

2. Install dependencies:

```bash
npm install
```

3. Verify Clarinet installation:

```bash
clarinet --version
```

### Project Structure

```text
quasarloom-arcade/
├── contracts/
│   └── quasarloom-arcade.clar    # Main smart contract
├── tests/
│   └── quasarloom-arcade.test.ts # Test suite
├── settings/
│   ├── Devnet.toml              # Development network config
│   ├── Testnet.toml             # Testnet configuration
│   └── Mainnet.toml             # Mainnet configuration
├── Clarinet.toml                # Project configuration
├── package.json                 # Node.js dependencies
├── tsconfig.json               # TypeScript configuration
└── vitest.config.js            # Test configuration
```

## Testing

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing
npm run test:watch
```

### Contract Validation

```bash
# Check contract syntax and analysis
clarinet check

# Format contract code
clarinet fmt --in-place
```

## Deployment

### Local Development

1. Start Clarinet console:

```bash
clarinet console
```

1. Deploy and interact with contracts in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`
2. Deploy to Stacks testnet:

```bash
clarinet deployments generate --low-cost
clarinet deployments apply
```

### Mainnet Deployment

1. Configure production settings in `settings/Mainnet.toml`
2. Deploy to Stacks mainnet:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Controls

- Admin functions protected by whitelist verification
- Player registration requires STX payment
- NFT transfers validate ownership
- Score updates restricted to admin principals

### Input Validation

- String length validation for metadata fields
- Numeric range validation for scores and fees
- Principal safety checks to prevent unauthorized access
- Safe arithmetic operations to prevent overflow

### Best Practices

- Use `unwrap!` for safe option handling
- Implement proper error handling for all edge cases
- Validate all external inputs before processing
- Use `asserts!` for precondition checking

## Gas Optimization

The contract is optimized for gas efficiency through:

- Minimal state reads/writes
- Efficient data structures
- Batched operations where possible
- Conservative memory usage

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices and conventions
- Add comprehensive tests for new features
- Update documentation for API changes
- Run `clarinet check` before committing
- Ensure all tests pass before submitting PR

## Roadmap

### Phase 1 (Current)

- ✅ Basic game asset NFT system
- ✅ Player registration and leaderboards
- ✅ Admin controls and permissions
- ✅ Basic reward distribution

### Phase 2 (Planned)

- [ ] Advanced leaderboard sorting algorithms
- [ ] Multi-game support and game sessions
- [ ] Enhanced metadata and asset properties
- [ ] Integration with external oracles

### Phase 3 (Future)

- [ ] Cross-chain asset bridging
- [ ] Advanced tournament mechanics
- [ ] Governance token integration
- [ ] Mobile SDK development

## License

This project is licensed under the ISC License - see the [LICENSE](LICENSE) file for details.

## Support

- **Documentation**: [Stacks Documentation](https://docs.stacks.co/)
- **Community**: [Stacks Discord](https://discord.gg/stacks)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for development tooling
- Clarity language contributors
