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
    uint96 constant ROYALTY = 500; // in hundredths of a percent: 500 is 5%
    address constant ROYALTY_TO = address(0); // zero means the address that deploys
    bytes32 constant MERKLE_ROOT = 0; // from `blood run -- check`

    function run() external {
        vm.startBroadcast();
        Mint drop = new Mint(
            Mint.Setup({
                name: NAME,
                symbol: SYMBOL,
                maxSupply: MAX_SUPPLY,
                maxPerWallet: MAX_PER_WALLET,
                provenance: PROVENANCE,
                owner: msg.sender,
                price: PRICE,
                allowlistPrice: ALLOWLIST_PRICE,
                merkleRoot: MERKLE_ROOT,
                royaltyTo: ROYALTY_TO == address(0) ? msg.sender : ROYALTY_TO,
                royalty: ROYALTY
            })
        );
        vm.stopBroadcast();
        console.log("Put this in drop.blood, as the contract:", address(drop));
        console.log("And this, as first_block:", block.number);
    }
}
