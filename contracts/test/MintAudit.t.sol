// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Vm} from "forge-std/Vm.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ERC2981} from "@openzeppelin/contracts/token/common/ERC2981.sol";
import {Mint} from "../src/Mint.sol";

/// Shared setup: the limits, prices and a four-leaf allowlist.
abstract contract AuditBase is Test {
    uint256 constant PRICE = 0.02 ether;
    uint256 constant LIST_PRICE = 0.01 ether;

    function config(uint256 supply, uint256 limit, address owner) internal pure returns (Mint.Setup memory) {
        return Mint.Setup("Audit", "AUD", supply, limit, bytes32(uint256(1)), owner, PRICE, LIST_PRICE, 0, owner, 500);
    }

    function leaf(address who) internal pure returns (bytes32) {
        return keccak256(bytes.concat(keccak256(abi.encode(who))));
    }

    function pair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b ? keccak256(bytes.concat(a, b)) : keccak256(bytes.concat(b, a));
    }

    function tree(address[4] memory who) internal pure returns (bytes32 root, bytes32[][4] memory proofs) {
        bytes32[4] memory l = [leaf(who[0]), leaf(who[1]), leaf(who[2]), leaf(who[3])];
        bytes32 left = pair(l[0], l[1]);
        bytes32 right = pair(l[2], l[3]);
        root = pair(left, right);
        for (uint256 i = 0; i < 4; ++i) {
            proofs[i] = new bytes32[](2);
            proofs[i][0] = l[i ^ 1];
            proofs[i][1] = i < 2 ? right : left;
        }
    }
}

/// A wallet contract with no onERC721Received, like a bare smart account.
contract PlainAccount {
    function run(address to, uint256 value, bytes calldata data) external payable returns (bytes memory) {
        (bool ok, bytes memory out) = to.call{value: value}(data);
        require(ok, "call failed");
        return out;
    }

    receive() external payable {}
}

/// Tries to mint again from the receiver hook, if the hook is ever called.
contract HookMinter {
    Mint immutable drop;
    uint256 public hooks;

    constructor(Mint d) {
        drop = d;
    }

    function go(uint256 n) external payable {
        drop.mint{value: msg.value}(n);
    }

    function onERC721Received(address, address, uint256, bytes calldata) external returns (bytes4) {
        ++hooks;
        drop.mint{value: 0}(1);
        return this.onERC721Received.selector;
    }
}

/// An owner that re-enters withdraw when it's paid.
contract GreedyOwner {
    Mint public drop;
    uint256 public tries;
    uint256 public wins;

    function make(Mint.Setup memory s) external {
        s.owner = address(this);
        drop = new Mint(s);
        drop.setPhase(Mint.Phase.Public);
    }

    function pull() external {
        drop.withdraw(payable(address(this)));
    }

    receive() external payable {
        if (++tries < 3) try drop.withdraw(payable(address(this))) { ++wins; } catch {}
    }
}

/// One fresh contract per batch: the wallet limit counts addresses, not people.
contract OneShot {
    constructor(Mint drop, uint256 n, address to) payable {
        uint256 first = drop.totalSupply() + 1;
        drop.mint{value: msg.value}(n);
        for (uint256 i = 0; i < n; ++i) drop.transferFrom(address(this), to, first + i);
    }
}

contract Sweeper {
    function sweep(Mint drop, address to) external payable {
        uint256 price = drop.price();
        uint256 limit = drop.maxPerWallet();
        while (drop.totalSupply() < drop.maxSupply()) {
            uint256 left = drop.maxSupply() - drop.totalSupply();
            uint256 n = left < limit ? left : limit;
            new OneShot{value: price * n}(drop, n, to);
        }
    }
}

contract ForceSend {
    constructor(address payable to) payable {
        selfdestruct(to);
    }
}

contract MintAuditTest is AuditBase {
    Mint drop;
    address ana = makeAddr("ana");
    address bo = makeAddr("bo");
    address cy = makeAddr("cy");
    address dee = makeAddr("dee");

    function setUp() public {
        drop = new Mint(config(333, 5, address(this)));
        vm.deal(ana, 1000 ether);
        vm.deal(bo, 1000 ether);
    }

    receive() external payable {}

    // Findings from the review, kept as tests so they stay fixed.

    /// M-1. Without an owner nobody could take the money out, so the last owner can't leave.
    function test_M1_ownershipCannotBeRenounced() public {
        vm.expectRevert(Mint.CannotRenounce.selector);
        drop.renounceOwnership();
        vm.prank(ana);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, ana));
        drop.renounceOwnership();
        assertEq(drop.owner(), address(this));
    }

    /// L-1. The zero address can't be paid.
    function test_L1_withdrawToZeroIsRefused() public {
        vm.deal(address(drop), 3 ether);
        vm.expectRevert(Mint.ZeroAddress.selector);
        drop.withdraw(payable(address(0)));
        assertEq(address(drop).balance, 3 ether);
    }

    /// L-2. A supply or limit of zero could never be fixed, so it doesn't deploy.
    function test_L2_zeroSupplyAndZeroLimitAreRefused() public {
        vm.expectRevert(Mint.BadSetup.selector);
        new Mint(config(0, 5, address(this)));
        vm.expectRevert(Mint.BadSetup.selector);
        new Mint(config(10, 0, address(this)));
    }

    /// L-3. The royalty stops at 10%, when deploying and later.
    function test_L3_royaltyStopsAtTenPercent() public {
        Mint.Setup memory s = config(10, 1, address(this));
        s.royalty = 1001;
        vm.expectRevert(Mint.RoyaltyTooHigh.selector);
        new Mint(s);
        vm.expectRevert(Mint.RoyaltyTooHigh.selector);
        drop.setRoyalty(bo, 1001);
        drop.reserve(ana, 1);
        drop.setRoyalty(bo, 1000);
        (address to, uint256 cut) = drop.royaltyInfo(1, 7 ether);
        assertEq(to, bo);
        assertEq(cut, 0.7 ether);
    }

    /// L-4. The lock covers the pieces and says so in an event. The collection's own file stays open on purpose.
    function test_L4_contractURIChangesAfterTheLock() public {
        drop.setBaseURI("ipfs://cid/");
        vm.expectEmit(address(drop));
        emit Mint.MetadataLocked();
        drop.lockMetadata();
        vm.expectRevert(Mint.Locked.selector);
        drop.setBaseURI("x");
        vm.expectRevert(Mint.Locked.selector);
        drop.setHiddenURI("x");
        drop.setContractURI("https://anything.example/now.json");
        assertEq(drop.contractURI(), "https://anything.example/now.json");
    }

    /// Trust. The owner can print the rest for free in the middle of a paid sale.
    function test_trust_ownerCanReserveEverything() public {
        drop.setPhase(Mint.Phase.Public);
        vm.prank(ana);
        drop.mint{value: PRICE}(1);
        drop.reserve(bo, 332);
        assertEq(drop.balanceOf(bo), 332);
        assertEq(drop.minted(bo), 0);
        vm.prank(ana);
        vm.expectRevert(Mint.SoldOut.selector);
        drop.mint{value: PRICE}(1);
    }

    /// Known limit. One caller buys the whole public sale, past a limit of five. It takes about 17.5M gas, so two
    /// transactions on a chain with the 16,777,216 cap.
    function test_limit_contractsBuyEverything() public {
        drop.setPhase(Mint.Phase.Public);
        Sweeper s = new Sweeper();
        vm.prank(ana);
        uint256 g = gasleft();
        s.sweep{value: PRICE * 333}(drop, ana);
        emit log_named_uint("gas to sweep 333", g - gasleft());
        assertEq(drop.balanceOf(ana), 333);
        assertEq(address(drop).balance, PRICE * 333);
    }

    // What holds.

    function test_hookIsNeverCalled() public {
        drop.setPhase(Mint.Phase.Public);
        HookMinter h = new HookMinter(drop);
        h.go{value: PRICE * 3}(3);
        assertEq(h.hooks(), 0);
        assertEq(drop.balanceOf(address(h)), 3);
        // A safe transfer does call it, and a free mint from there still fails.
        vm.startPrank(ana);
        drop.mint{value: PRICE}(1);
        vm.expectRevert(Mint.WrongPrice.selector);
        drop.safeTransferFrom(ana, address(h), 4);
        vm.stopPrank();
    }

    function test_withdrawReentryGetsNothingMore() public {
        GreedyOwner g = new GreedyOwner();
        g.make(config(333, 5, address(0xdead)));
        Mint d = g.drop();
        vm.prank(ana);
        d.mint{value: PRICE * 5}(5);
        g.pull();
        assertGt(g.wins(), 0);
        assertEq(address(g).balance, PRICE * 5);
        assertEq(address(d).balance, 0);
    }

    /// An owner that can't receive coins can still send them somewhere else.
    function test_ownerThatCannotReceiveCanPayOthers() public {
        PlainOwner o = new PlainOwner();
        Mint d = new Mint(config(333, 5, address(o)));
        vm.deal(address(d), 1 ether);
        vm.expectRevert();
        o.pull(d, payable(address(o)));
        assertEq(address(d).balance, 1 ether);
        uint256 before = bo.balance;
        o.pull(d, payable(bo));
        assertEq(bo.balance - before, 1 ether);
    }

    function test_forcedCoinsComeOutAndPlainSendsBounce() public {
        new ForceSend{value: 1 ether}(payable(address(drop)));
        (bool ok,) = address(drop).call{value: 1 ether}("");
        assertFalse(ok);
        drop.withdraw(payable(bo));
        assertEq(bo.balance, 1001 ether);
    }

    /// A 4337 account, and a 7702 account: code at the minter's address. Neither needs a receiver hook.
    function test_smartAccountsMintAndMoveTokens() public {
        (bytes32 root, bytes32[][4] memory proofs) = tree([ana, bo, cy, dee]);
        vm.etch(ana, address(new PlainAccount()).code);
        drop.setMerkleRoot(root);
        drop.setPhase(Mint.Phase.Allowlist);
        PlainAccount a = PlainAccount(payable(ana));
        a.run(address(drop), LIST_PRICE * 2, abi.encodeCall(Mint.allowlistMint, (2, proofs[0])));
        drop.setPhase(Mint.Phase.Public);
        a.run(address(drop), PRICE * 3, abi.encodeCall(Mint.mint, (3)));
        vm.expectRevert("call failed");
        a.run(address(drop), PRICE, abi.encodeCall(Mint.mint, (1)));
        a.run(address(drop), 0, abi.encodeWithSignature("transferFrom(address,address,uint256)", ana, bo, 1));
        assertEq(drop.ownerOf(1), bo);
        vm.expectRevert("call failed");
        a.run(address(drop), PRICE, abi.encodeCall(Mint.mint, (1)));
    }

    function test_proofsOnlyWorkForTheirOwnAddress() public {
        (bytes32 root, bytes32[][4] memory proofs) = tree([ana, bo, cy, dee]);
        drop.setMerkleRoot(root);
        drop.setPhase(Mint.Phase.Allowlist);
        for (uint256 i = 1; i < 4; ++i) {
            vm.prank(ana);
            vm.expectRevert(Mint.NotOnAllowlist.selector);
            drop.allowlistMint{value: LIST_PRICE}(1, proofs[i]);
        }
        // A middle node given as if it were a leaf's path.
        bytes32[] memory short = new bytes32[](1);
        short[0] = proofs[0][1];
        vm.prank(ana);
        vm.expectRevert(Mint.NotOnAllowlist.selector);
        drop.allowlistMint{value: LIST_PRICE}(1, short);
        vm.prank(ana);
        drop.allowlistMint{value: LIST_PRICE}(1, proofs[0]);
    }

    function testFuzz_emptyRootLetsNobodyIn(address who, bytes32[] calldata proof) public {
        vm.assume(who != address(0));
        drop.setPhase(Mint.Phase.Allowlist);
        vm.deal(who, 1 ether);
        vm.prank(who);
        vm.expectRevert(Mint.NotOnAllowlist.selector);
        drop.allowlistMint{value: LIST_PRICE}(1, proof);
    }

    function testFuzz_strangersNeverPassTheList(address who, bytes32[] calldata proof) public {
        (bytes32 root,) = tree([ana, bo, cy, dee]);
        vm.assume(who != ana && who != bo && who != cy && who != dee && who != address(0));
        drop.setMerkleRoot(root);
        drop.setPhase(Mint.Phase.Allowlist);
        vm.deal(who, 1 ether);
        vm.prank(who);
        vm.expectRevert(Mint.NotOnAllowlist.selector);
        drop.allowlistMint{value: LIST_PRICE}(1, proof);
    }

    /// Any price, count and payment: it goes through only when the payment is the exact product.
    function testFuzz_onlyTheExactPaymentMints(uint256 each, uint256 n, uint256 paid) public {
        Mint d = new Mint(config(40, 20, address(this)));
        d.setPhase(Mint.Phase.Public);
        n = bound(n, 0, 25);
        if (each % 3 != 0) each = bound(each, 0, 50 ether);
        if (paid % 2 == 0 && n != 0 && each <= 50 ether) paid = each * n;
        else paid = bound(paid, 0, 1000 ether);
        d.setPrices(each, 0);
        vm.deal(ana, paid);
        vm.prank(ana);
        try d.mint{value: paid}(n) {
            assertGt(n, 0);
            assertLe(n, 20);
            assertEq(paid / n, each);
            assertEq(paid % n, 0);
            assertEq(address(d).balance, paid);
            assertEq(d.balanceOf(ana), n);
        } catch {
            assertTrue(n == 0 || n > 20 || each > type(uint256).max / n || paid != each * n);
            assertEq(address(d).balance, 0);
        }
    }

    /// A price change in front of a buyer stops the buyer, whichever way it goes.
    function testFuzz_priceChangeNeverOvercharges(uint96 next) public {
        vm.assume(next != PRICE);
        drop.setPhase(Mint.Phase.Public);
        drop.setPrices(next, 0);
        uint256 before = ana.balance;
        vm.prank(ana);
        vm.expectRevert(Mint.WrongPrice.selector);
        drop.mint{value: PRICE}(1);
        assertEq(ana.balance, before);
    }

    function test_eachPhaseHasItsOwnDoor() public {
        drop.setMerkleRoot(leaf(ana));
        bytes32[] memory none = new bytes32[](0);
        vm.startPrank(ana);
        vm.expectRevert(Mint.PhaseClosed.selector);
        drop.allowlistMint{value: LIST_PRICE}(1, none);
        vm.stopPrank();
        drop.setPhase(Mint.Phase.Allowlist);
        vm.prank(ana);
        vm.expectRevert(Mint.PhaseClosed.selector);
        drop.mint{value: PRICE}(1);
        drop.setPhase(Mint.Phase.Public);
        vm.prank(ana);
        vm.expectRevert(Mint.PhaseClosed.selector);
        drop.allowlistMint{value: LIST_PRICE}(1, none);
        (bool ok,) = address(drop).call(abi.encodeWithSelector(Mint.setPhase.selector, uint256(3)));
        assertFalse(ok);
    }

    function test_hugeNumbersDoNotBreakIt() public {
        Mint d = new Mint(config(type(uint256).max, type(uint256).max, address(this)));
        d.setPhase(Mint.Phase.Public);
        vm.startPrank(ana);
        d.mint{value: PRICE * 2}(2);
        vm.expectRevert(Mint.SoldOut.selector);
        d.mint(type(uint256).max);
        vm.stopPrank();
        // A limit above the supply just means no limit.
        Mint e = new Mint(config(3, 100, address(this)));
        e.setPhase(Mint.Phase.Public);
        vm.startPrank(ana);
        vm.expectRevert(Mint.SoldOut.selector);
        e.mint{value: PRICE * 4}(4);
        e.mint{value: PRICE * 3}(3);
        vm.stopPrank();
    }

    function test_badSetupsAreRefused() public {
        Mint.Setup memory s = config(10, 1, address(0));
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableInvalidOwner.selector, address(0)));
        new Mint(s);
        s = config(10, 1, address(this));
        s.royaltyTo = address(0);
        vm.expectRevert(abi.encodeWithSelector(ERC2981.ERC2981InvalidDefaultRoyaltyReceiver.selector, address(0)));
        new Mint(s);
        s.royaltyTo = ana;
        s.royaltyTo = address(0);
        s.royalty = 0;
        new Mint(s);
    }

    function test_ownershipTakesTwoSteps() public {
        drop.transferOwnership(bo);
        assertEq(drop.owner(), address(this));
        vm.prank(ana);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, ana));
        drop.acceptOwnership();
        drop.transferOwnership(address(0));
        vm.prank(bo);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, bo));
        drop.acceptOwnership();
        drop.transferOwnership(bo);
        vm.prank(bo);
        drop.acceptOwnership();
        assertEq(drop.owner(), bo);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        drop.setPhase(Mint.Phase.Public);
    }

    function test_tokensThatDoNotExistStayQuiet() public {
        drop.setBaseURI("ipfs://cid/");
        vm.expectRevert();
        drop.tokenURI(1);
        vm.expectRevert();
        drop.tokenURI(0);
        (, uint256 cut) = drop.royaltyInfo(999, 1 ether);
        assertEq(cut, 0.05 ether);
        assertTrue(drop.supportsInterface(0x01ffc9a7));
        assertFalse(drop.supportsInterface(0xffffffff));
    }

    /// New storage slots per mint. EIP-8037 prices each one at 97,920 state gas.
    function test_newSlotsPerMint() public {
        drop.setPhase(Mint.Phase.Public);
        assertEq(slots(ana, 1), 4); // supply, minted, balance, owner of 1
        assertEq(slots(bo, 1), 3);
        assertEq(slots(bo, 4), 4);
        vm.deal(cy, 1 ether);
        assertEq(slots(cy, 5), 7);
    }

    function slots(address who, uint256 n) internal returns (uint256 fresh) {
        vm.startStateDiffRecording();
        vm.prank(who);
        drop.mint{value: PRICE * n}(n);
        Vm.AccountAccess[] memory all = vm.stopAndReturnStateDiff();
        for (uint256 i = 0; i < all.length; ++i) {
            for (uint256 j = 0; j < all[i].storageAccesses.length; ++j) {
                Vm.StorageAccess memory x = all[i].storageAccesses[j];
                if (x.isWrite && x.previousValue == 0 && x.newValue != 0) ++fresh;
            }
        }
    }

    function test_reserveOfAHundredFits() public {
        uint256 g = gasleft();
        drop.reserve(bo, 100);
        uint256 used = g - gasleft();
        emit log_named_uint("gas to reserve 100", used);
        assertLt(used, 4_000_000);
    }
}

contract PlainOwner {
    function pull(Mint d, address payable to) external {
        d.withdraw(to);
    }
}

/// Random owners' and buyers' actions, with the books kept on the side.
contract Crowd is AuditBase {
    Mint public immutable drop;
    address[4] public who;
    address public constant OUT = address(0xBEEF);
    bytes32[][4] proofs;
    bytes32 immutable root;

    uint256 public paid;
    uint256 public sold;
    uint256 public given;
    uint256 public taken;
    uint256 public mints;
    uint256 public listMints;
    uint256 public wrong;
    mapping(address => uint256) public bought;

    constructor() {
        drop = new Mint(config(60, 7, address(this)));
        who = [makeAddr("w0"), makeAddr("w1"), makeAddr("w2"), makeAddr("w3")];
        bytes32[][4] memory p;
        (root, p) = tree(who);
        for (uint256 i = 0; i < 4; ++i) proofs[i] = p[i];
        drop.setMerkleRoot(root);
    }

    function buy(uint256 w, uint256 n, uint256 off) external {
        address a = who[w % 4];
        n = bound(n, 0, 9);
        bool cheat = off % 5 == 0;
        Mint.Phase ph = drop.phase();
        uint256 due = n * (ph == Mint.Phase.Allowlist ? drop.allowlistPrice() : drop.price());
        uint256 value = cheat ? bound(off, 0, due + 1 ether) : due;
        vm.deal(a, value);
        vm.prank(a);
        bool ok;
        if (ph == Mint.Phase.Allowlist) {
            try drop.allowlistMint{value: value}(n, proofs[w % 4]) { ok = true; ++listMints; } catch {}
        } else {
            try drop.mint{value: value}(n) { ok = true; ++mints; } catch {}
        }
        if (!ok) return;
        if (value != due || ph == Mint.Phase.Closed || n == 0) ++wrong;
        paid += value;
        sold += n;
        bought[a] += n;
    }

    function borrowProof(uint256 w, uint256 n) external {
        address a = address(uint160(0x9000 + w % 50));
        vm.deal(a, 10 ether);
        uint256 due = drop.allowlistPrice() * (n % 3 + 1);
        vm.deal(a, due);
        vm.prank(a);
        try drop.allowlistMint{value: due}(n % 3 + 1, proofs[w % 4]) { ++wrong; } catch {}
    }

    function move(uint256 id, uint256 to) external {
        id = bound(id, 1, 60);
        try drop.ownerOf(id) returns (address from) {
            vm.prank(from);
            drop.transferFrom(from, who[to % 4], id);
        } catch {}
    }

    function phase(uint256 p) external { drop.setPhase(Mint.Phase(p % 3)); }
    function prices(uint256 a, uint256 b) external { drop.setPrices(bound(a, 0, 1 ether), bound(b, 0, 1 ether)); }

    function reserve(uint256 w, uint256 n) external {
        n = bound(n, 0, 4);
        try drop.reserve(who[w % 4], n) { given += n; } catch {}
    }

    function withdraw() external {
        taken += address(drop).balance;
        drop.withdraw(payable(OUT));
    }
}

contract MintInvariants is AuditBase {
    Crowd crowd;
    Mint drop;

    function setUp() public {
        crowd = new Crowd();
        drop = crowd.drop();
        targetContract(address(crowd));
    }

    /// forge-config: default.invariant.runs = 1000
    /// forge-config: default.invariant.depth = 150
    function invariant_theBooksBalance() public view {
        assertEq(crowd.wrong(), 0);
        assertEq(drop.totalSupply(), crowd.sold() + crowd.given());
        assertLe(drop.totalSupply(), drop.maxSupply());
        assertEq(address(drop).balance + crowd.taken(), crowd.paid());
        assertEq(crowd.OUT().balance, crowd.taken());
        uint256 held;
        for (uint256 i = 0; i < 4; ++i) {
            address a = crowd.who(i);
            held += drop.balanceOf(a);
            assertEq(drop.minted(a), crowd.bought(a));
            assertLe(drop.minted(a), drop.maxPerWallet());
        }
        assertEq(held, drop.totalSupply());
        for (uint256 id = 1; id <= drop.totalSupply(); ++id) assertTrue(drop.ownerOf(id) != address(0));
    }

    function test_theCrowdReachesEveryDoor() public {
        crowd.phase(1);
        crowd.buy(0, 2, 1);
        crowd.phase(2);
        crowd.buy(1, 3, 1);
        crowd.reserve(2, 4);
        crowd.withdraw();
        assertEq(crowd.listMints(), 1);
        assertEq(crowd.mints(), 1);
        assertEq(drop.totalSupply(), 9);
        invariant_theBooksBalance();
    }
}
