// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {Mint} from "../src/Mint.sol";

/// Edit the values, then run it with a Foundry keystore account. Minting stays closed until you open it.
contract Deploy is Script {
    string constant NAME = "Test Print";
    string constant SYMBOL = "TEST";
    uint256 constant MAX_SUPPLY = 333;
    uint256 constant MAX_PER_WALLET = 5;
    bytes32 constant PROVENANCE = 0; // from BloodLips' build/provenance.txt, with 0x in front
    uint256 constant PRICE = 0.01 ether;
    uint256 constant ALLOWLIST_PRICE = 0.005 ether;
    bytes32 constant MERKLE_ROOT = 0; // from `blood run -- check`

    function run() external {
        vm.startBroadcast();
        Mint drop = new Mint(NAME, SYMBOL, MAX_SUPPLY, MAX_PER_WALLET, PROVENANCE, msg.sender);
        drop.setPrices(PRICE, ALLOWLIST_PRICE);
        if (MERKLE_ROOT != 0) drop.setMerkleRoot(MERKLE_ROOT);
        vm.stopBroadcast();
        console.log("Put this in drop.blood, as the contract:", address(drop));
        console.log("And this, as first_block:", block.number);
    }
}
