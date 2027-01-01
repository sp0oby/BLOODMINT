// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable, Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";

/// Sample contract for the mint page: an allowlist phase, a public phase and a limit per wallet.
/// It is not audited.
contract Mint is ERC721, Ownable2Step {
    enum Phase { Closed, Allowlist, Public }

    error PhaseClosed();
    error NotOnAllowlist();
    error SoldOut();
    error OverWalletLimit();
    error WrongPrice();
    error ZeroQuantity();
    error Locked();

    uint256 public immutable maxSupply;
    uint256 public immutable maxPerWallet;
    /// The hash in BloodLips' provenance.txt, fixed before the first mint.
    bytes32 public immutable provenance;

    uint256 public totalSupply;
    uint256 public price;
    uint256 public allowlistPrice;
    bytes32 public merkleRoot;
    Phase public phase;
    bool public metadataLocked;
    mapping(address => uint256) public minted;
    string private base;

    event PhaseSet(Phase phase);

    constructor(
        string memory name_,
        string memory symbol_,
        uint256 maxSupply_,
        uint256 maxPerWallet_,
        bytes32 provenance_,
        address owner_
    ) ERC721(name_, symbol_) Ownable(owner_) {
        maxSupply = maxSupply_;
        maxPerWallet = maxPerWallet_;
        provenance = provenance_;
    }

    function mint(uint256 quantity) external payable {
        if (phase != Phase.Public) revert PhaseClosed();
        _mintMany(quantity, price);
    }

    function allowlistMint(uint256 quantity, bytes32[] calldata proof) external payable {
        if (phase != Phase.Allowlist) revert PhaseClosed();
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(msg.sender))));
        if (!MerkleProof.verifyCalldata(proof, merkleRoot, leaf)) revert NotOnAllowlist();
        _mintMany(quantity, allowlistPrice);
    }

    function _mintMany(uint256 quantity, uint256 each) private {
        if (quantity == 0) revert ZeroQuantity();
        if (quantity > maxSupply - totalSupply) revert SoldOut();
        uint256 mine = minted[msg.sender];
        if (quantity > maxPerWallet - mine) revert OverWalletLimit();
        if (msg.value != each * quantity) revert WrongPrice();
        minted[msg.sender] = mine + quantity;
        _issue(msg.sender, quantity);
    }

    /// Ids start at 1, like BloodLips' files. `_mint` makes no call to the receiver.
    function _issue(address to, uint256 quantity) private {
        uint256 next = totalSupply + 1;
        totalSupply += quantity;
        for (uint256 i = 0; i < quantity; ++i) _mint(to, next + i);
    }

    function tokenURI(uint256 id) public view override returns (string memory) {
        string memory uri = super.tokenURI(id);
        return bytes(uri).length == 0 ? "" : string.concat(uri, ".json");
    }

    function _baseURI() internal view override returns (string memory) {
        return base;
    }

    function setPhase(Phase next) external onlyOwner {
        phase = next;
        emit PhaseSet(next);
    }

    function setPrices(uint256 publicPrice, uint256 listPrice) external onlyOwner {
        price = publicPrice;
        allowlistPrice = listPrice;
    }

    function setMerkleRoot(bytes32 root) external onlyOwner {
        merkleRoot = root;
    }

    /// The folder that holds 1.json, with a trailing slash.
    function setBaseURI(string calldata uri) external onlyOwner {
        if (metadataLocked) revert Locked();
        base = uri;
    }

    function lockMetadata() external onlyOwner {
        metadataLocked = true;
    }

    function reserve(address to, uint256 quantity) external onlyOwner {
        if (quantity > maxSupply - totalSupply) revert SoldOut();
        _issue(to, quantity);
    }

    function withdraw(address payable to) external onlyOwner {
        Address.sendValue(to, address(this).balance);
    }
}
