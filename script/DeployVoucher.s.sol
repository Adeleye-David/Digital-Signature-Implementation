// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import {SignedVoucherSale} from "../src/VOUCHER.sol";

/**
 * @title DeployVoucher
 * @notice Foundry script to deploy the SignedVoucherSale contract
 * 
 * @dev This script handles the deployment of the SignedVoucherSale contract
 * to any EVM-compatible blockchain supported by Foundry.
 * 
 * Deployment Process:
 * 1. Define the trusted signer address (the address whose private key signs vouchers)
 * 2. Define the full purchase price in Wei (e.g., 1 ether = 10^18 Wei)
 * 3. Use vm.startBroadcast() to begin recording transactions
 * 4. Deploy a new instance of SignedVoucherSale with these parameters
 * 5. Use vm.stopBroadcast() to finalize the transaction
 * 6. Log the deployment details for verification
 * 
 * Usage:
 * forge script script/DeployVoucher.s.sol --rpc-url <RPC_URL> --private-key <DEPLOYER_KEY> --broadcast
 * 
 * Notes:
 * - The DEPLOYER_KEY should be the private key of the account paying for deployment
 * - The signer can be different from the deployer account
 * - All funds sent to the contract will be retained (no withdrawal mechanism shown)
 * 
 * Author: David Adeleye
 * Email: davidadeleye0026@gmail.com
 */
contract DeployVoucher is Script {
    /// @notice The deployed contract instance
    SignedVoucherSale public voucher;

    /**
     * @notice Main deployment function
     * @return address The address of the deployed SignedVoucherSale contract
     * 
     * @dev This function is called by Foundry when running `forge script`
     * The vm.startBroadcast() and vm.stopBroadcast() calls tell Foundry
     * to record all state-changing operations and submit them as transactions
     * 
     * Parameters to modify:
     * - signer: The address authorized to sign valid vouchers
     *           Must match the address derived from the private key used in sign.js
     * - fullPrice: The standard price for a non-discounted purchase
     *              Set to 1 ether (1000000000000000000 Wei)
     */
    function run() external returns (address) {
        // Configuration Parameters
        // These define the contract's core settings
        
        /// The address of the trusted signer
        /// This MUST match the wallet address that runs sign.js
        /// Change this to your signer's address
        address signer = 0xeDF9Ab948E9C26fA5B101c1a56878052aB1a94dB;
        
        /// The full price of an item without discount
        /// ethers.js uses parseEther("1") for compatibility
        /// Direct value: 1 ether = 1000000000000000000 Wei
        uint256 fullPrice = 1 ether; // Full price is 1 ETH

        // Begin recording transactions for broadcast
        // All state changes between startBroadcast and stopBroadcast
        // will be included in the submitted transactions
        vm.startBroadcast();

        // Deploy a new SignedVoucherSale contract
        // Constructor parameters:
        // - signer: Address authorized to issue valid vouchers
        // - fullPrice: Standard purchase price (all vouchers must offer discount from this)
        voucher = new SignedVoucherSale(signer, fullPrice);

        // End transaction recording
        // The deployment transaction will now be prepared for submission
        vm.stopBroadcast();

        // Log deployment information for verification
        console.log("Contract deployed at:", address(voucher));
        console.log("Signer:", signer);
        console.log("Full Price (Wei):", fullPrice);
        console.log("Full Price (ETH):", fullPrice / 1 ether);

        return address(voucher);
    }
}
