# Cross-Chain Bridge Implementation

## Overview
Implements a lightweight cross-chain bridge system for wrapping assets between Stacks and other blockchain networks using validator signatures and mint/burn logic.

## Contracts

### bridge-core.clar (259 lines)
Core bridge contract managing cross-chain asset transfers:
- **Lock/Unlock**: Securely locks native STX tokens and unlocks with validator approval
- **Mint/Burn**: Creates wrapped tokens on Stacks and burns them for redemption
- **Validator System**: Multi-signature validation with configurable threshold
- **Replay Protection**: Nonce-based system prevents duplicate transactions
- **Emergency Controls**: Pause functionality for security incidents

**Key Features:**
- Initialize bridge with validator set and signature threshold
- Lock tokens with destination address on external chain
- Mint wrapped tokens with validator signatures
- Burn wrapped tokens to initiate redemption
- Unlock locked tokens with validator consensus
- Admin controls for validator management

### wrapped-token.clar (188 lines)
SIP-010 compliant fungible token for wrapped assets:
- **Token Standard**: Full SIP-010 implementation
- **Minting/Burning**: Role-based access control for bridge operations
- **Transfers**: Standard transfer and approval mechanisms
- **Allowances**: ERC-20 style spending allowances
- **Admin Controls**: Pause functionality and role management

**Key Features:**
- Mint/burn tokens through authorized bridge contracts
- Transfer tokens between users
- Approve spending allowances
- Query balances and token metadata

## Architecture

### Security Model
1. **Multi-Signature Validation**: Requires threshold of validator signatures (configurable, default 2)
2. **Validator Registry**: Only authorized validators can sign transactions
3. **Replay Protection**: Unique nonce tracking prevents transaction replay
4. **Emergency Pause**: Admin can pause bridge operations if needed
5. **Role-Based Access**: Separate minter/burner roles for token contract

### Transaction Flow

**Bridging Stacks → External Chain:**
1. User locks STX in bridge-core contract
2. Validators observe lock event and sign attestation
3. User claims wrapped tokens on external chain

**Bridging External Chain → Stacks:**
1. User locks assets on external chain
2. Validators sign the lock proof
3. User submits signatures to mint wrapped tokens on Stacks
4. Bridge verifies signatures and mints tokens

**Redemption:**
1. User burns wrapped tokens on Stacks
2. Validators observe and sign burn event
3. Original assets released on source chain

## Technical Details

### Data Structures
- Lock/burn records with user, amount, destination, timestamp
- Validator registry with authorization flags
- Processed nonce tracking for replay protection
- User balance mapping for wrapped tokens

### Error Handling
Comprehensive error codes for:
- Authorization failures
- Invalid amounts/signatures
- Paused operations
- Already processed transactions
- Insufficient balances

## Testing
All contracts pass `clarinet check` with:
- ✅ bridge-core.clar: 259 lines
- ✅ wrapped-token.clar: 188 lines
- ✅ All npm tests passing

## Configuration
Default settings:
- Signature threshold: 2 validators
- Token decimals: 6
- Nonce tracking enabled
- Emergency pause available

## Future Enhancements
- Support for multiple token types
- Dynamic validator set with staking
- Optimistic verification
- Cross-chain messaging integration
- Governance for parameter updates
