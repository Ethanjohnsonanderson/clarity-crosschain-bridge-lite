# Clarity Cross-Chain Bridge Lite

## Overview

A lightweight cross-chain bridge system built on Stacks that enables secure asset transfers between Stacks and other blockchain networks. This implementation uses validator signature verification and mint/burn logic to wrap and unwrap assets across chains.

## Architecture

### Core Components

**Bridge Core Contract (`bridge-core.clar`)**
- Manages asset locking and unlocking on the Stacks side
- Verifies validator signatures for cross-chain operations
- Mints wrapped tokens when assets are locked on external chains
- Burns wrapped tokens and releases original assets during redemption
- Maintains validator registry and signature thresholds

### How It Works

1. **Locking Assets (Stacks → External Chain)**
   - User locks native Stacks tokens in the bridge contract
   - Validators observe the lock event and sign attestations
   - Once threshold signatures are collected, wrapped tokens are minted on the external chain

2. **Minting Wrapped Tokens (External Chain → Stacks)**
   - User locks assets on an external chain
   - Validators sign the lock proof
   - User submits validator signatures to the bridge contract
   - Bridge verifies signatures and mints wrapped tokens on Stacks

3. **Redemption (Wrapped → Original)**
   - User burns wrapped tokens on Stacks
   - Validators observe and sign the burn event
   - Original assets are released on the source chain

## Security Model

- **Multi-Signature Validation**: Requires threshold of validator signatures (e.g., 2 of 3)
- **Validator Registry**: Only authorized validators can sign transactions
- **Replay Protection**: Each transfer has a unique nonce to prevent replay attacks
- **Emergency Pause**: Admin can pause the bridge in case of security issues

## Contract Functions

### Administrative
- `initialize`: Set up initial validators and threshold
- `add-validator`: Add new validator to the registry
- `remove-validator`: Remove validator from the registry
- `set-signature-threshold`: Update required signature count
- `toggle-pause`: Pause/unpause bridge operations

### User Operations
- `lock-tokens`: Lock native tokens to bridge to external chain
- `mint-wrapped`: Mint wrapped tokens with validator signatures
- `burn-wrapped`: Burn wrapped tokens to redeem on original chain
- `claim-refund`: Claim refund for failed bridge operations

### Read-Only
- `get-validator`: Check if address is authorized validator
- `get-bridge-status`: Get current operational status
- `get-lock-details`: Retrieve lock transaction details
- `get-total-locked`: Get total amount locked in bridge

## Usage Example

```clarity
;; User locks 1000 STX to bridge to another chain
(contract-call? .bridge-core lock-tokens u1000 "0xExternalAddress")

;; User mints wrapped tokens with validator signatures
(contract-call? .bridge-core mint-wrapped 
  u1000 
  tx-sender 
  0x01234567 ;; nonce
  (list sig1 sig2 sig3))

;; User burns wrapped tokens to redeem original assets
(contract-call? .bridge-core burn-wrapped u1000 "0xExternalAddress")
```

## Development

### Prerequisites
- Clarinet CLI
- Node.js and npm
- Git

### Setup
```bash
# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Project Structure
```
.
├── contracts/
│   └── bridge-core.clar
├── tests/
│   └── bridge-core.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── package.json
```

## Testing

The project includes comprehensive tests covering:
- Validator registration and management
- Token locking and unlocking
- Signature verification
- Wrapped token minting and burning
- Edge cases and error conditions

Run tests with:
```bash
npm test
```

## Deployment

1. Configure network settings in `settings/` directory
2. Deploy using Clarinet:
```bash
clarinet deploy --network testnet
```

## Security Considerations

- Always verify validator signatures before minting
- Monitor for suspicious validator behavior
- Implement rate limiting on large transfers
- Regular security audits recommended
- Use hardware wallets for validator keys

## Future Enhancements

- Support for multiple token types
- Dynamic validator set with staking mechanism
- Optimistic verification with fraud proofs
- Cross-chain messaging protocol integration
- Governance system for parameter updates

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.
