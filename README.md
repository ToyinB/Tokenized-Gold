# Tokenized Gold Smart Contract (TGOLD)

A robust Clarity smart contract for tokenizing physical gold assets on the Stacks blockchain. This contract creates a digital representation of physical gold reserves, enabling fractional ownership and trading while maintaining full traceability to underlying assets.

## Overview

The Tokenized Gold contract implements a SIP-010 compatible fungible token backed by verified physical gold reserves. Each token represents a claim on physical gold stored by authorized custodians, with complete audit trails and certificate verification.

## Key Features

### 🏆 **Core Functionality**
- **SIP-010 Compatible**: Standard token interface with transfer, approve, and allowance functions
- **Minting & Burning**: Controlled token creation tied to gold reserves and redemption capabilities
- **Gold Reserve Management**: Direct linking of tokens to physical gold with detailed metadata
- **Multi-level Access Control**: Owner and operator-based permission system

### 🔒 **Security Features**
- **Input Validation**: Comprehensive validation of all user inputs and amounts
- **Emergency Controls**: Contract pause mechanism and emergency transfer capabilities
- **Authorization System**: Granular permissions for minting, burning, and administrative functions
- **Overflow Protection**: Built-in safeguards against arithmetic overflow attacks

### 📊 **Gold-Specific Features**
- **Reserve Tracking**: Weight, purity, location, custodian, and certificate hash for each reserve
- **Audit Trail**: Complete transaction logging with reserve linkage
- **Certificate Verification**: 32-byte hash storage for physical gold certificates
- **Custodian Management**: Track responsible parties for physical gold storage

## Token Details

- **Name**: Tokenized Gold
- **Symbol**: TGOLD
- **Decimals**: 8
- **Type**: SIP-010 Fungible Token

## Contract Functions

### Public Functions

#### Token Operations
```clarity
(transfer (amount uint) (to principal) (memo (optional (buff 34))))
(transfer-from (sender principal) (recipient principal) (amount uint))
(approve (spender principal) (amount uint))
```

#### Minting & Burning
```clarity
(mint (recipient principal) (amount uint) (reserve-id uint))
(burn (amount uint))
```

#### Gold Reserve Management
```clarity
(add-gold-reserve (weight uint) (purity uint) (location string-ascii) (custodian principal) (certificate-hash buff))
```

#### Administrative Controls
```clarity
(set-contract-pause (paused bool))
(add-authorized-operator (operator principal))
(remove-authorized-operator (operator principal))
(emergency-transfer (from principal) (to principal) (amount uint))
```

### Read-Only Functions
```clarity
(get-balance (who principal))
(get-total-supply)
(get-gold-reserve (reserve-id uint))
(get-allowance (owner principal) (spender principal))
```

## Access Control

### Contract Owner
- Deploy contract and become permanent owner
- Add/remove authorized operators
- Pause/unpause contract operations
- Execute emergency transfers during pause
- Toggle minting/burning capabilities

### Authorized Operators
- Mint new tokens against gold reserves
- Add new gold reserves to the system
- Cannot perform administrative functions

### Token Holders
- Transfer tokens to other users
- Approve token spending allowances
- Burn their own tokens for redemption

## Gold Reserve Structure

Each gold reserve contains:
```clarity
{
  weight: uint,              // Weight in grams
  purity: uint,              // Purity in parts per thousand (0-1000)
  location: string-ascii,    // Storage location description
  custodian: principal,      // Responsible custodian address
  certificate-hash: buff     // SHA-256 hash of physical certificate
}
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-token-owner` | Token operation not authorized |
| u102 | `err-insufficient-balance` | Insufficient token balance |
| u103 | `err-token-not-found` | Gold reserve not found |
| u104 | `err-invalid-amount` | Amount out of valid range |
| u105 | `err-contract-paused` | Contract is paused |
| u106 | `err-unauthorized` | Operation not authorized |
| u107 | `err-invalid-recipient` | Invalid recipient address |
| u108 | `err-invalid-input` | Invalid input parameters |

## Security Considerations

### Input Validation
- All amounts validated against zero and maximum uint bounds
- Principal addresses checked against contract and burn addresses
- String and buffer inputs validated for proper length
- Purity values restricted to 0-1000 range

### Access Controls
- Owner-only administrative functions with immutable ownership
- Operator system for controlled minting operations
- Emergency pause mechanism for critical situations

### Economic Security
- Minting requires existing gold reserves
- Burning reduces total supply permanently
- Transfer restrictions during contract pause

## Deployment & Usage

### Prerequisites
- Stacks blockchain development environment
- Clarity CLI tools
- Sufficient STX for deployment costs

### Basic Usage Flow
1. **Deploy Contract**: Deploy with owner privileges
2. **Add Operators**: Authorize trusted parties for gold operations
3. **Add Gold Reserves**: Register physical gold with metadata
4. **Mint Tokens**: Create tokens against verified reserves
5. **Enable Trading**: Users can transfer and trade tokens
6. **Redeem Gold**: Users burn tokens for physical gold claims

### Integration
This contract follows SIP-010 standards, making it compatible with:
- Stacks wallets (Hiro Wallet, Xverse)
- DEX platforms supporting SIP-010 tokens
- Portfolio tracking applications
- DeFi protocols on Stacks

## Best Practices

- **Reserve Management**: Maintain 1:1 backing ratio between tokens and gold
- **Certificate Verification**: Store secure hashes of physical certificates
- **Operator Vetting**: Carefully select and monitor authorized operators
- **Regular Audits**: Conduct periodic reviews of gold reserves and token supply
- **Emergency Procedures**: Establish clear protocols for contract pause scenarios

