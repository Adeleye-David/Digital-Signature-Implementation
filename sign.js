/**
 * @file sign.js
 * @description Off-chain ECDSA signature generation for voucher authentication
 * 
 * This script demonstrates the first part of the digital signature system:
 * 1. Load the signer's private key from environment variables
 * 2. Define voucher parameters (discounted price and expiry)
 * 3. Hash the voucher data using Keccak-256
 * 4. Sign the hash using ECDSA (secp256k1 curve)
 * 5. Extract and display the signature components (v, r, s)
 * 
 * The signature components are then passed to the smart contract's buyWithVoucher()
 * function for on-chain verification.
 * 
 * Security Note: The PRIVATE_KEY should NEVER be committed to version control.
 * It should only be stored in a .env file which is added to .gitignore.
 * 
 * Author: David Adeleye
 * Email: davidadeleye0026@gmail.com
 */

const { ethers } = require("ethers");
const dotenv = require("dotenv");

// Load environment variables from .env file
// This allows the PRIVATE_KEY to be loaded securely without hardcoding
dotenv.config();

/**
 * STEP 1: Initialize the wallet with the private key
 * 
 * The private key is a 256-bit hexadecimal value that uniquely identifies the signer.
 * From this key, ethers.js derives:
 * - Public Key (via secp256k1 elliptic curve)
 * - Ethereum Address (Keccak-256 hash of public key)
 * 
 * Security: Must be kept secret - anyone with this key can sign messages
 */
const privateKey = process.env.PRIVATE_KEY;
if (!privateKey) {
    throw new Error("PRIVATE_KEY not found in .env file. Please create a .env file with PRIVATE_KEY=<your-private-key>");
}

// Create a wallet instance from the private key
// This wallet can be used to sign messages and transactions
const wallet = new ethers.Wallet(privateKey);
console.log("Signer Wallet Address:", wallet.address);

/**
 * STEP 2: Define voucher parameters
 * 
 * These parameters define what is being signed:
 * - discountedPrice: The amount (in Wei) the user will pay
 *   Example: 0.1 ETH = 100000000000000000 Wei (10^17)
 * - expiry: Unix timestamp when this voucher becomes invalid
 *   Prevents indefinite reuse of the signature
 */
const discountedPrice = ethers.parseEther("0.1");  // 0.1 ETH in Wei
const expiry = Math.floor(Date.now() / 1000) + 3600;  // Valid for 1 hour from now

/**
 * STEP 3: Hash the voucher data using Keccak-256
 * 
 * Keccak-256 is the cryptographic hash function used by Ethereum.
 * solidityPacked() encodes the parameters exactly as Solidity would:
 * - uint256 values are padded to 32 bytes
 * - No padding or additional encoding is applied
 * 
 * This ensures that the hash computed here matches the hash computed
 * in the Solidity contract (in VOUCHER.sol).
 * 
 * Formula: voucherHash = keccak256(abi.encodePacked(discountedPrice, expiry))
 */
const voucherHash = ethers.keccak256(
    ethers.solidityPacked(
        ["uint256", "uint256"],
        [discountedPrice, expiry]
    )
);

/**
 * Main async function to sign the voucher hash
 * 
 * This implements ECDSA signing with EIP-191 Ethereum message prefix.
 * EIP-191 is the standard for signing arbitrary messages in Ethereum
 * (distinct from transaction signing) to prevent accidentally signing
 * data that could be executed as a transaction.
 * 
 * The format is:
 * "\x19Ethereum Signed Message:\n32" + message
 * where the message is the 32-byte voucher hash.
 */
async function main() {
    console.log("\n========== VOUCHER SIGNATURE GENERATION ==========\n");
    
    console.log("=== INPUT DATA ===");
    console.log("Signer Address:", wallet.address);
    console.log("Discounted Price (Wei):", discountedPrice.toString());
    console.log("Discounted Price (ETH):", ethers.formatEther(discountedPrice));
    console.log("Voucher Expiry (Unix):", expiry);
    console.log("Voucher Expiry (UTC):", new Date(expiry * 1000).toUTCString());
    console.log("Voucher Hash:", voucherHash);

    /**
     * STEP 4: Sign the message using ECDSA
     * 
     * wallet.signMessage() performs:
     * 1. Takes the voucher hash as bytes
     * 2. Applies EIP-191 prefix to create the Ethereum signed message hash
     * 3. Uses ECDSA with the private key to sign the hash
     * 4. Returns the signature as a concatenation of r, s, and v values
     * 
     * The resulting signature is a proof that the message was signed
     * by the holder of the private key corresponding to wallet.address.
     * 
     * ECDSA Signature Components:
     * - r: x-coordinate of a point R on the secp256k1 elliptic curve
     * - s: A scalar value that proves knowledge of the private key
     * - v: Recovery identifier (27 or 28) used to recover the public key
     */
    const signature = await wallet.signMessage(
        ethers.getBytes(voucherHash)
    );

    /**
     * Parse the signature to extract components
     * 
     * Ethers.js Signature.from() converts the concatenated signature
     * string into structured components (r, s, v).
     */
    const sig = ethers.Signature.from(signature);

    console.log("\n=== GENERATED SIGNATURE ===");
    console.log("Full Signature:", signature);
    console.log("\n--- Signature Components ---");
    console.log("r (0x...):", sig.r);
    console.log("s (0x...):", sig.s);
    console.log("v (recovery ID):", sig.v);

    console.log("\n========== READY FOR ON-CHAIN VERIFICATION ==========");
    console.log("\nThese signature components should be passed to the");
    console.log("buyWithVoucher() function in VOUCHER.sol:");
    console.log(`
    buyWithVoucher(
        discountedPrice=${discountedPrice.toString()},
        expiry=${expiry},
        v=${sig.v},
        r="${sig.r}",
        s="${sig.s}"
    )
    `);
}

// Execute the main function
main().catch(error => {
    console.error("Error:", error.message);
    process.exit(1);
});