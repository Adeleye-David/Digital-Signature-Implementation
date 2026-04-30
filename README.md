# Signed Voucher Sale: A Public-Key Digital Signature System

**A lightweight implementation of a public-key digital signature system for signing and verifying data integrity and authenticity on the Ethereum blockchain.**

**Author:** David Adeleye  
**Email:** davidadeleye0026@gmail.com

---

## Table of Contents

1. [Overview](#overview)
2. [Project Architecture](#project-architecture)
3. [Cryptographic Foundation](#cryptographic-foundation)
4. [System Components](#system-components)
5. [Installation](#installation)
6. [Usage](#usage)
7. [Testing](#testing)
8. [Security Considerations](#security-considerations)
9. [Technical Details](#technical-details)

---

## Overview

This project implements a **public-key digital signature system** for authenticating discounted purchase vouchers on Ethereum. The system enables an off-chain trusted signer to issue signed vouchers that users can submit on-chain to purchase items at discounted prices, with the smart contract verifying the cryptographic signature to ensure data integrity and authenticity.

### Key Features

- **Off-Chain Signing**: Uses ECDSA (Elliptic Curve Digital Signature Algorithm) to sign voucher data
- **On-Chain Verification**: Smart contract verifies signatures using `ecrecover` to recover the signer's address
- **Ethereum Standard Compliance**: Implements EIP-191 message signing standard with Ethereum-specific prefix
- **Time-Based Expiry**: Vouchers include expiration timestamps to prevent replay attacks
- **Price Validation**: Ensures discounted price is less than full price

---

## Project Architecture

```
Signature/
├── sign.js                  # Off-chain signature generation script
├── src/
│   └── VOUCHER.sol         # Smart contract for voucher verification
├── script/
│   └── DeployVoucher.s.sol  # Deployment script
├── test/
│   └── VoucherTest.t.sol    # Test suite
├── foundry.toml             # Foundry configuration
└── package.json             # Node.js dependencies
```

### Workflow Diagram

```
1. Off-Chain (sign.js):
   Signer → Create Voucher Data → Hash Data → Sign Hash → Extract (v, r, s)

2. On-Chain (VOUCHER.sol):
   User → Submit Signature + Data → Verify Signature → Recover Signer → Validate Purchase
```

---

## Cryptographic Foundation

### ECDSA (Elliptic Curve Digital Signature Algorithm)

This system uses ECDSA with the secp256k1 elliptic curve (same as Bitcoin and Ethereum):

- **Private Key**: 256-bit random value (kept secret by the signer)
- **Public Key**: Derived point on the secp256k1 curve
- **Signature Components**: (r, s, v) where:
  - `r`: x-coordinate of a point on the curve
  - `s`: Signature proof value
  - `v`: Recovery identifier (27 or 28), allows recovery of the public key

### EIP-191 Message Signing Standard

Ethereum uses a standardized message signing format to prevent accidentally signing transaction data:

```
keccak256(
  "\x19Ethereum Signed Message:\n" + 
  message_length + 
  message
)
```

This prevents signing transactions that could be replayed directly on-chain.

### Keccak-256 Hash Function

Used to compute deterministic, non-reversible digests:
- Input: Any data (voucher price + expiry)
- Output: Fixed 32-byte hash
- Property: Small input change → completely different hash

---

## System Components

### 1. sign.js - Off-Chain Signature Generation

Generates signed voucher data using a private key stored in `.env`:

**Process:**
1. Load wallet with private key
2. Define voucher parameters (discounted price, expiry)
3. Hash voucher data using Keccak-256
4. Sign the hash using ECDSA
5. Extract and display signature components (v, r, s)

**Input:** `.env` file with `PRIVATE_KEY`  
**Output:** Signature components (v, r, s) for on-chain verification

### 2. VOUCHER.sol - Smart Contract

Verifies signatures and executes validated purchases:

**Key Functions:**
- `constructor(address _signer, uint256 _fullPrice)`: Initialize with trusted signer and full price
- `buyWithVoucher(...)`: Process discounted purchase with signature verification

**Verification Process:**
1. Check expiry timestamp
2. Validate discount (discounted < full price)
3. Verify ETH payment amount
4. Reconstruct voucher hash
5. Compute EIP-191 signed message hash
6. Use `ecrecover` to recover signer from signature
7. Compare recovered address with trusted signer

### 3. DeployVoucher.s.sol - Deployment Script

Foundry script to deploy the smart contract to a blockchain.

### 4. VoucherTest.t.sol - Test Suite

Comprehensive tests using Foundry's testing framework to validate:
- Contract deployment
- Valid signature verification
- Invalid signature rejection

---

## Installation

### Prerequisites

- **Node.js** ≥ 18.0 and **npm** ≥ 9.0
- **Foundry** (Forge, Cast, Anvil)
- **Git**

### Setup Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Signature
   ```

2. **Install Node.js dependencies**
   ```bash
   npm install
   ```

3. **Configure environment variables**
   Create a `.env` file in the project root:
   ```env
   PRIVATE_KEY=<your-256-bit-hex-private-key>
   ```
   
   > **⚠️ Security Warning:** Never commit `.env` to version control. Add to `.gitignore`.

4. **Build Solidity contracts**
   ```bash
   forge build
   ```

---

## Usage

### Generating a Signature

Run the signature generation script:

```bash
node sign.js
```

**Output Example:**
```
Wallet Address   : 0xeDF9Ab948E9C26fA5B101c1a56878052aB1a94dB
=== INPUT DATA ===
Signer: 0xeDF9Ab948E9C26fA5B101c1a56878052aB1a94dB
Price: 100000000000000000
Expiry: 1777315122

=== SIGNATURE ===
r: 0xc257bcb3bd1e041e4a48b6a877e4692ea885bb54941de58fb3292e34536cf4e2
s: 0x395e5ec3b9f869764a9169370fd824bd57bcd5324c0e88e38ca475715ef867cc
v: 27
```

These values (v, r, s) are passed to the `buyWithVoucher()` contract function.

### Deploying the Contract

```bash
forge script script/DeployVoucher.s.sol --rpc-url <RPC_URL> --private-key $PRIVATE_KEY --broadcast
```

### Interacting with the Contract

Using Cast (Foundry's tool):

```bash
cast send <CONTRACT_ADDRESS> "buyWithVoucher(uint256,uint256,uint8,bytes32,bytes32)" \
  100000000000000000 \
  1777315122 \
  27 \
  0xc257bcb3bd1e041e4a48b6a877e4692ea885bb54941de58fb3292e34536cf4e2 \
  0x395e5ec3b9f869764a9169370fd824bd57bcd5324c0e88e38ca475715ef867cc \
  --value 100000000000000000
```

---

## Testing

### Run All Tests

```bash
forge test
```

### Run Tests with Verbose Output

```bash
forge test -v
```

### Run Specific Test

```bash
forge test --match testBuyWithVoucher
```

### Test Coverage

```bash
forge coverage
```

### Test Cases Included

1. **testVoucherIsNotZeroAddress**: Verifies contract deployment
2. **testBuyWithVoucher**: Validates successful purchase with valid signature
3. **testBuyWithInvalidRValue**: Ensures invalid signatures are rejected

---

## Security Considerations

### ✅ Security Features

- **Signature Verification**: Uses industry-standard ECDSA
- **Expiry Timestamps**: Prevents indefinite signature reuse
- **Message Prefix (EIP-191)**: Prevents cross-protocol attacks
- **Signer Address Recovery**: No stored signatures needed
- **Price Validation**: Ensures discount is applied

### ⚠️ Potential Risks & Mitigations

| Risk | Mitigation |
|------|-----------|
| Expired signatures | Contract checks `block.timestamp <= expiry` |
| Replay attacks | Expiry time + unique data per voucher |
| Private key compromise | Store securely in environment variables |
| Wrong ETH amount | Contract validates `msg.value == discountedPrice` |
| Signature malleability | Use EIP-191 standard format |

### Recommendations for Production

1. **Nonce/Counter**: Add nonce per user to prevent reuse
2. **Chainid**: Include chain ID to prevent cross-chain replay attacks
3. **Access Control**: Consider role-based permissions
4. **Rate Limiting**: Implement off-chain rate limiting
5. **Audit**: Have security professionals review before mainnet deployment

---

## Technical Details

### Data Flow Diagram

```
Off-Chain:
   private_key → ECDSA_sign() → (r, s, v)
                                    ↓
   (price, expiry) → keccak256() → hash
                                    ↓
                   EIP-191 prefix + hash → eth_signed_hash

On-Chain:
   eth_signed_hash + (r, s, v) → ecrecover() → recovered_address
                                                    ↓
                              recovered_address == signer? → ✓ Verified
```

### Gas Optimization Notes

- `ecrecover`: ~3,000 gas
- `keccak256`: ~100 gas (per hash)
- No storage writes during verification (stateless)
- Minimal contract footprint

### Supported Networks

Works on any EVM-compatible blockchain:
- Ethereum Mainnet
- Sepolia Testnet
- Arbitrum, Optimism, Polygon, etc.

---

## References

- [EIP-191: Signed Data Standard](https://eips.ethereum.org/EIPS/eip-191)
- [ECDSA - Wikipedia](https://en.wikipedia.org/wiki/Elliptic_Curve_Digital_Signature_Algorithm)
- [Ethers.js Documentation](https://docs.ethers.org/)
- [Foundry Book](https://book.getfoundry.sh/)
- [Solidity Documentation](https://docs.soliditylang.org/)

---

## License

MIT

---

**For questions or contributions, contact:** davidadeleye0026@gmail.com
$ forge script script/Counter.s.sol:CounterScript --rpc-url <your_rpc_url> --private-key <your_private_key>
```

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
