A blockchain-based system for protecting, verifying, and tokenizing cultural artifacts, traditional crafts, and historical documents on the Stacks blockchain.

## Overview

The Cultural Heritage Registry provides an immutable, transparent platform for institutions, collectors, and cultural organizations to register and verify authentic heritage items. Each registered artifact receives a unique on-chain identity with comprehensive metadata, provenance tracking, and ownership management.

## Core Features

### Artifact Registration
- Register cultural items with detailed metadata (name, description, origin, era, category)
- Assign unique registry identifiers to each artifact
- Record creation timestamp and registrar information
- Support for multiple artifact categories (manuscripts, sculptures, textiles, etc.)

### Verification System
- Multi-level verification status tracking (pending, verified, disputed, revoked)
- Authorized verifier management by contract owner
- Verification records with verifier identity and timestamp
- Dispute mechanism for contested authenticity

### Provenance Tracking
- Complete ownership history on-chain
- Transfer records with timestamps
- Previous owner tracking
- Immutable chain of custody

### Access Control
- Owner-only administrative functions
- Verifier authorization system
- Transfer restrictions based on verification status
- Public read access to registry data

## Technical Specifications

### Data Structures

**Artifact Record**
- ID (uint)
- Name (string-utf8)
- Description (string-utf8)
- Origin location (string-utf8)
- Historical era (string-utf8)
- Category (string-utf8)
- Current owner (principal)
- Registrar (principal)
- Registration timestamp (uint)
- Verification status (string-ascii)
- Verifier (optional principal)
- Verification timestamp (optional uint)

**Provenance Entry**
- Previous owner (principal)
- New owner (principal)
- Transfer timestamp (uint)
- Artifact ID (uint)

### Public Functions

- `register-artifact` - Register new cultural heritage item
- `verify-artifact` - Mark artifact as verified (verifiers only)
- `dispute-artifact` - Challenge artifact authenticity
- `transfer-artifact` - Transfer ownership of verified artifacts
- `update-artifact-metadata` - Update artifact information (owner only)
- `add-verifier` - Authorize new verifier (contract owner only)
- `remove-verifier` - Revoke verifier status (contract owner only)
- `revoke-verification` - Revoke artifact verification (owner only)

### Read-Only Functions

- `get-artifact` - Retrieve complete artifact record
- `get-artifact-owner` - Query current owner
- `get-artifact-verification-status` - Check verification state
- `is-verifier` - Check verifier authorization
- `get-provenance-record` - Retrieve transfer history
- `get-total-artifacts` - Get registry count
- `get-artifacts-by-owner` - List owner's artifacts
- `get-contract-owner` - Query contract administrator

## Use Cases

### Museums & Cultural Institutions
Document and verify collection authenticity, maintain digital records of physical holdings, enable transparent provenance for acquisitions.

### Private Collectors
Register valuable heritage items, establish ownership claims, facilitate verified transfers to future owners.

### Archaeological Organizations
Create immutable records of discovered artifacts, track items from excavation through museum placement.

### Indigenous Communities
Protect traditional crafts and sacred objects, establish rightful ownership, prevent exploitation of cultural property.

### Heritage Preservation
Combat illicit trafficking, verify authenticity before purchase, maintain global registry of significant cultural items.

## Security Considerations

- Only contract owner can modify verifier list
- Only authorized verifiers can verify artifacts
- Only artifact owners can update metadata or initiate transfers
- Verification status must be verified or pending for transfers
- All state changes are permanent and auditable

## Development

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Commands

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Open Clarinet console
clarinet console

# Deploy to devnet
clarinet deploy --devnet
```

## Project Structure

```
cultural-heritage-registry/
├── contracts/
│   └── cultural-heritage-registry.clar
├── tests/
│   └── cultural-heritage-registry.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License - Open source for cultural preservation worldwide.
