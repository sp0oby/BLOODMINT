// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Mint} from "../src/Mint.sol";

contract MintTest is Test {
    Mint drop;
    address ana = address(0xA11A);
    address bo = address(0xB0B0);

    function setUp() public {
        drop = new Mint("Test Print", "TEST", 10, 3, bytes32(0), address(this));
        drop.setPrices(0.02 ether, 0.01 ether);
        vm.deal(ana, 10 ether);
        vm.deal(bo, 10 ether);
    }

    receive() external payable {}

    function leaf(address who) internal pure returns (bytes32) {
        return keccak256(bytes.concat(keccak256(abi.encode(who))));
    }

    function open(Mint.Phase p) internal {
        drop.setPhase(p);
    }

    function test_closedByDefault() public {
        vm.prank(ana);
        vm.expectRevert(Mint.PhaseClosed.selector);
        drop.mint{value: 0.02 ether}(1);
    }

    function test_publicMint() public {
        open(Mint.Phase.Public);
        vm.prank(ana);
        drop.mint{value: 0.06 ether}(3);
        assertEq(drop.balanceOf(ana), 3);
        assertEq(drop.ownerOf(1), ana);
        assertEq(drop.ownerOf(3), ana);
        assertEq(drop.totalSupply(), 3);
    }

    function test_priceMustBeExact() public {
        open(Mint.Phase.Public);
        vm.startPrank(ana);
        vm.expectRevert(Mint.WrongPrice.selector);
        drop.mint{value: 0.02 ether}(2);
        vm.expectRevert(Mint.WrongPrice.selector);
        drop.mint{value: 0.05 ether}(2);
    }

    function test_walletLimitCoversBothPhases() public {
        drop.setMerkleRoot(leaf(ana));
        open(Mint.Phase.Allowlist);
        vm.prank(ana);
        drop.allowlistMint{value: 0.02 ether}(2, new bytes32[](0));
        open(Mint.Phase.Public);
        vm.startPrank(ana);
        vm.expectRevert(Mint.OverWalletLimit.selector);
        drop.mint{value: 0.04 ether}(2);
        drop.mint{value: 0.02 ether}(1);
        vm.expectRevert(Mint.OverWalletLimit.selector);
        drop.mint{value: 0.02 ether}(1);
    }

    function test_allowlistRefusesOthers() public {
        drop.setMerkleRoot(leaf(ana));
        open(Mint.Phase.Allowlist);
        vm.prank(bo);
        vm.expectRevert(Mint.NotOnAllowlist.selector);
        drop.allowlistMint{value: 0.01 ether}(1, new bytes32[](0));
    }

    /// The same three addresses and root as engine/engine_tests.blood, so the page and the contract agree.
    function test_rootMatchesThePage() public {
        address[3] memory who = [
            0x15d34AAf54267DB7D7c367839AAf71A00a2C6A65,
            0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC,
            0x70997970C51812dc3A010C7d01b50e0d17dc79C8
        ];
        bytes32 first = pair(leaf(who[0]), leaf(who[1]));
        bytes32 root = pair(first, leaf(who[2]));
        assertEq(root, 0x0be1f8baf2b1665f9d13ea9e61d26e1d0c2a52b1fdf2b14c4ac3152036187859);
        drop.setMerkleRoot(root);
        open(Mint.Phase.Allowlist);
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = first;
        vm.deal(who[2], 1 ether);
        vm.prank(who[2]);
        drop.allowlistMint{value: 0.01 ether}(1, proof);
        assertEq(drop.ownerOf(1), who[2]);
    }

    function pair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b ? keccak256(bytes.concat(a, b)) : keccak256(bytes.concat(b, a));
    }

    function testFuzz_neverOversells(uint8[20] memory wants) public {
        open(Mint.Phase.Public);
        for (uint160 i = 0; i < wants.length; ++i) {
            address who = address(0x1000 + i);
            uint256 n = wants[i];
            vm.deal(who, 100 ether);
            vm.prank(who);
            try drop.mint{value: 0.02 ether * n}(n) {} catch {}
            assertLe(drop.balanceOf(who), 3);
        }
        assertLe(drop.totalSupply(), 10);
        assertEq(address(drop).balance, drop.totalSupply() * 0.02 ether);
    }

    function test_hugeQuantityDoesNotOverflow() public {
        open(Mint.Phase.Public);
        vm.prank(ana);
        vm.expectRevert(Mint.SoldOut.selector);
        drop.mint(type(uint256).max);
    }

    function test_onlyOwner() public {
        vm.startPrank(ana);
        vm.expectRevert();
        drop.setPhase(Mint.Phase.Public);
        vm.expectRevert();
        drop.setPrices(0, 0);
        vm.expectRevert();
        drop.setMerkleRoot(0);
        vm.expectRevert();
        drop.setBaseURI("x");
        vm.expectRevert();
        drop.lockMetadata();
        vm.expectRevert();
        drop.reserve(ana, 1);
        vm.expectRevert();
        drop.withdraw(payable(ana));
    }

    function test_metadata() public {
        drop.reserve(bo, 1);
        assertEq(drop.tokenURI(1), "");
        drop.setBaseURI("ipfs://cid/");
        assertEq(drop.tokenURI(1), "ipfs://cid/1.json");
        drop.lockMetadata();
        vm.expectRevert(Mint.Locked.selector);
        drop.setBaseURI("ipfs://other/");
    }

    function test_withdraw() public {
        open(Mint.Phase.Public);
        vm.prank(ana);
        drop.mint{value: 0.02 ether}(1);
        uint256 before = bo.balance;
        drop.withdraw(payable(bo));
        assertEq(bo.balance - before, 0.02 ether);
    }
}
