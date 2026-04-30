// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title SignedVoucherSale
 * @author David Adeleye (davidadeleye0026@gmail.com)
 * @notice A smart contract that verifies ECDSA digital signatures for discounted purchases
 * 
 * @dev This contract implements the on-chain verification component of a public-key
 * digital signature system. It uses ECDSA (Elliptic Curve Digital Signature Algorithm)
 * to verify that a user has a valid, signed voucher from a trusted signer before
 * allowing a discounted purchase.
 * 
 * The contract verifies:
 * 1. The voucher has not expired
 * 2. The discount is valid (discountedPrice < fullPrice)
 * 3. The correct ETH amount was sent
 * 4. The signature is valid and signed by the trusted signer
 * 
 * Signature Verification Process:
 * - Reconstructs the exact hash that was signed off-chain
 * - Applies the EIP-191 Ethereum Signed Message prefix
 * - Uses ecrecover() to recover the signer's address from the signature
 * - Compares recovered address with the trusted signer
 * 
 * Security: This contract should only be deployed with a trusted signer address.
 * All vouchers must be signed by the private key corresponding to the signer address.
 */
contract SignedVoucherSale {
    // ============ STATE VARIABLES ============
    
    /// @notice The Ethereum address of the trusted signer who issues valid vouchers
    /// @dev This address is set at deployment and cannot be changed
    address public immutable signer;
    
    /// @notice The full price (in Wei) for a regular, full-price purchase
    /// @dev Discounted price must be less than this value
    uint256 public immutable fullPrice;

    // ============ CONSTRUCTOR ============
    
    /**
     * @notice Initialize the contract with a trusted signer and full price
     * @param _signer The Ethereum address authorized to sign vouchers
     * @param _fullPrice The full price in Wei for a non-discounted purchase
     * @dev Both parameters are immutable and cannot be changed after deployment
     * @dev Reverts if _signer is address(0) or _fullPrice is 0
     */
    constructor(address _signer, uint256 _fullPrice) {
        require(_signer != address(0), "Zero signer");
        require(_fullPrice > 0, "Zero price");
        signer = _signer;
        fullPrice = _fullPrice;
    }

    // ============ PUBLIC FUNCTIONS ============

    /**
     * @notice Purchase an item at a discounted price using a signed voucher
     * @param discountedPrice The reduced price (in Wei) offered by the voucher
     * @param expiry Unix timestamp indicating when the voucher expires
     * @param v ECDSA signature component: recovery identifier (27 or 28)
     * @param r ECDSA signature component: x-coordinate of point R on curve
     * @param s ECDSA signature component: proof of signer knowledge
     * @return bool True if the purchase was successful
     * 
     * @dev This function performs the following verification steps:
     * 1. **Expiry Check**: Ensures the voucher has not expired
     *    - Uses block.timestamp (current block time in Unix seconds)
     *    - Prevents indefinite reuse of signatures
     * 
     * 2. **Discount Validity**: Ensures a real discount is offered
     *    - discountedPrice must be strictly less than fullPrice
     *    - Prevents vouchers for full-price or higher
     * 
     * 3. **Payment Verification**: Ensures correct ETH was sent
     *    - msg.value must equal discountedPrice exactly
     *    - Prevents overpayment or underpayment
     * 
     * 4. **Signature Verification** (see _verifySignature):
     *    - Reconstructs the voucher data hash
     *    - Applies EIP-191 Ethereum Signed Message prefix
     *    - Recovers the signer from the signature
     *    - Verifies recovered address matches the trusted signer
     * 
     * @dev The function is payable to accept ETH payment
     * @dev Currently returns true on success; can be extended to emit events
     * 
     * Reverts if any check fails with specific error messages:
     * - "Expired" if block.timestamp > expiry
     * - "No discount" if discountedPrice >= fullPrice
     * - "Wrong ETH" if msg.value != discountedPrice
     * - "Bad signature" if signature is invalid or not from trusted signer
     */
    function buyWithVoucher(
        uint256 discountedPrice,
        uint256 expiry,
        uint8 v,
        bytes32 r,
        bytes32 s 

    ) external payable returns (bool) {
        // ===== VALIDATION CHECKS =====
        
        // Check 1: Voucher Expiry
        // The voucher must not be expired
        // block.timestamp is the current block's time in Unix seconds
        // This prevents use of old vouchers indefinitely
        require(block.timestamp <= expiry, "Expired");
        
        // Check 2: Discount Validation
        // The discounted price must be genuinely discounted
        // This ensures the voucher provides actual value
        require(discountedPrice < fullPrice, "No discount");
        
        // Check 3: Payment Validation
        // The sender must send exactly the discounted price in ETH
        // msg.value is the amount of ETH sent with this transaction
        require(msg.value == discountedPrice, "Wrong ETH");

        // ===== SIGNATURE VERIFICATION =====
        
        // Call internal function to verify the signature
        // This ensures the voucher was legitimately issued by the trusted signer
        require(
            _verifySignature(discountedPrice, expiry, v, r, s),
            "Bad signature"
        );
        
        // If all checks pass, the purchase is valid
        return true;
    }

    // ============ INTERNAL FUNCTIONS ============

    /**
     * @notice Verify that a signature was created by the trusted signer
     * @param discountedPrice The discounted price being purchased
     * @param expiry The voucher expiry timestamp
     * @param v ECDSA recovery identifier
     * @param r ECDSA signature component
     * @param s ECDSA signature component
     * @return bool True if the signature is valid and from the trusted signer
     * 
     * @dev This function implements ECDSA signature verification:
     * 
     * Step 1: Reconstruct the Voucher Hash
     *   keccak256(abi.encodePacked(discountedPrice, expiry))
     *   This is the exact same hash that was signed off-chain
     *   The abi.encodePacked() ensures Solidity packing rules are followed
     * 
     * Step 2: Apply EIP-191 Ethereum Signed Message Prefix
     *   This is the standard format for signing messages in Ethereum
     *   Prevents accidentally signing transaction data
     *   Format: keccak256("\x19Ethereum Signed Message:\n32" + voucherHash)
     *   The "\n32" indicates the message is 32 bytes long
     * 
     * Step 3: Recover Signer Address Using ecrecover
     *   ecrecover(hash, v, r, s) returns the address that signed the hash
     *   Returns address(0) if the signature is invalid
     *   Uses the (v, r, s) components from ECDSA signing
     * 
     * Step 4: Compare Recovered Address with Trusted Signer
     *   If recovered == signer, the signature is valid
     *   This proves the message was signed by the trusted private key holder
     * 
     * @dev ecrecover is a precompiled Solidity function that costs ~3000 gas
     * @dev The signature components (r, s, v) come from the sign.js script
     * @dev EIP-191 compliance ensures compatibility across Ethereum tooling
     */
    function _verifySignature(
        uint256 discountedPrice,
        uint256 expiry,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal view returns (bool) {
        // Step 1: Reconstruct the voucher hash
        // This hash represents the voucher data that was signed
        // abi.encodePacked encodes values without padding (packed encoding)
        // keccak256 hashes the result to produce a 32-byte hash
        bytes32 voucherHash = keccak256(
            abi.encodePacked(discountedPrice, expiry)
        );
        
        // Step 2: Apply EIP-191 Ethereum Signed Message prefix
        // This wraps the hash in the standard Ethereum signing format
        // "\x19Ethereum Signed Message:\n32" is the literal prefix
        // This ensures we're verifying an Ethereum signed message, not a transaction
        bytes32 ethSignedHash = keccak256(
            abi.encodePacked(
                "\x19Ethereum Signed Message:\n32",
                voucherHash
            )
        );

        // Step 3: Recover the signer's address from the signature
        // ecrecover is a built-in Solidity function that uses ECDSA math
        // It reconstructs the public key from (r, s, v) and hashes it to get the address
        // Returns address(0) if the signature is invalid
        address recovered = ecrecover(ethSignedHash, v, r, s);
        
        // Step 4: Verify the recovered address is the trusted signer
        // This proves the signature came from the holder of the signer's private key
        return recovered == signer;
    }
}
