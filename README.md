
A decentralized music licensing platform built on Stacks blockchain that enables musicians to mint their tracks as NFTs and grant commercial usage rights through simple one-click transactions.

## Overview

SoundMint revolutionizes music licensing by allowing artists to tokenize their musical works and automatically grant commercial licenses to buyers. Each music NFT comes with embedded licensing terms that can be purchased and transferred seamlessly on-chain.

## Core Features

### Music NFT Minting
- Artists mint unique music NFTs with metadata (title, artist name, genre, duration)
- Each NFT represents ownership of a musical work
- Immutable on-chain record of creation and ownership

### Commercial License Management
- One-click commercial license purchasing
- Multiple license types: personal, commercial, exclusive
- Automated royalty distribution to artists
- License terms stored permanently on-chain

### Revenue Tracking
- Real-time earnings tracking for artists
- Withdrawal functionality for accumulated royalties
- Transparent transaction history

### Marketplace Features
- NFT listing and delisting
- Price management by artists
- License price configuration per NFT
- Purchase history and ownership verification

## Contract Functions

### Admin Functions
- Contract initialization
- Platform fee configuration
- Emergency pause/unpause

### Artist Functions
- `mint-music-nft`: Create new music NFT
- `list-for-sale`: List NFT on marketplace
- `delist-from-sale`: Remove NFT from marketplace
- `set-license-price`: Configure commercial license pricing
- `withdraw-earnings`: Collect accumulated royalties

### Buyer Functions
- `purchase-nft`: Buy music NFT
- `purchase-license`: Acquire commercial usage rights
- `transfer-nft`: Transfer NFT ownership

### Query Functions
- `get-nft-owner`: Check current NFT owner
- `get-nft-metadata`: Retrieve music details
- `get-license-info`: View license terms and pricing
- `get-artist-earnings`: Check artist balance

## Technical Architecture

Built using Clarity smart contract language with:
- Non-fungible token standard implementation
- Principal-based ownership tracking
- Map-based data structures for efficient lookups
- Error handling with response types
- Comprehensive validation checks

## Use Cases

1. **Independent Musicians**: Monetize music directly without intermediaries
2. **Content Creators**: Purchase legitimate commercial licenses for videos/podcasts
3. **Record Labels**: Distribute and track digital music rights
4. **Music Collectors**: Own authentic digital music assets

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks testnet or mainnet using Clarinet deployment plans.

## License Terms

SoundMint supports three license tiers:
- **Personal**: Non-commercial use only
- **Commercial**: Standard commercial usage rights
- **Exclusive**: Full exclusive rights with restrictions on artist

## Security Features

- Ownership validation on all transfers
- Reentrancy protection
- Integer overflow prevention
- Access control on sensitive functions
- Input validation on all public functions

## Future Enhancements

- Royalty splitting for collaborations
- Streaming integration
- IPFS metadata storage
- Secondary market royalties
- Time-limited licenses

---

Built with Clarity on Stacks blockchain for transparent, permissionless music licensing.
