// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC2981} from "@openzeppelin/contracts/token/common/ERC2981.sol";
import {IERC165} from "@openzeppelin/contracts/interfaces/IERC165.sol";
import {IERC4906} from "@openzeppelin/contracts/interfaces/IERC4906.sol";
import {Ownable, Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";

/// Sample contract for the mint page: an allowlist phase, a public phase and a limit per wallet.
/// Marketplaces get the collection's details (ERC-7572), its royalty (ERC-2981) and a nudge to look again when
/// the art is revealed (ERC-4906). It is not audited.
contract Mint is ERC721, ERC2981, IERC4906, Ownable2Step {
    enum Phase { Closed, Allowlist, Public }

    error PhaseClosed();
    error NotOnAllowlist();
    error SoldOut();
    error OverWalletLimit();
    error WrongPrice();
    error ZeroQuantity();
    error Locked();
    error NothingToLock();
    error BadSetup();
    error ZeroAddress();
    error RoyaltyTooHigh();
    error CannotRenounce();

    /// The most the royalty can ever be: 10%.
    uint96 public constant MAX_ROYALTY = 1000;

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
    string private hidden;
    string private collection;

    event PhaseSet(Phase phase);
    event ContractURIUpdated();
    event MetadataLocked();

    /// Everything the collection starts with, set in the transaction that deploys it. Minting starts closed.
    struct Setup {
        string name;
        string symbol;
        uint256 maxSupply;
        uint256 maxPerWallet;
        bytes32 provenance;
        address owner;
        uint256 price;
        uint256 allowlistPrice;
        bytes32 merkleRoot;
        address royaltyTo;
        uint96 royalty;
    }

    constructor(Setup memory s) ERC721(s.name, s.symbol) Ownable(s.owner) {
        if (s.maxSupply == 0 || s.maxPerWallet == 0) revert BadSetup();
        if (s.royalty > MAX_ROYALTY) revert RoyaltyTooHigh();
        maxSupply = s.maxSupply;
        maxPerWallet = s.maxPerWallet;
        provenance = s.provenance;
        price = s.price;
        allowlistPrice = s.allowlistPrice;
        merkleRoot = s.merkleRoot;
        if (s.royalty != 0) _setDefaultRoyalty(s.royaltyTo, s.royalty);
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
        return bytes(uri).length == 0 ? hidden : string.concat(uri, ".json");
    }

    /// The collection's name, picture and links. BloodLips puts collection.json next to the tokens' files.
    function contractURI() external view returns (string memory) {
        if (bytes(collection).length != 0) return collection;
        return bytes(base).length == 0 ? "" : string.concat(base, "collection.json");
    }

    function supportsInterface(bytes4 id) public view override(ERC721, ERC2981, IERC165) returns (bool) {
        return id == bytes4(0x49064906) || super.supportsInterface(id);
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
        emit BatchMetadataUpdate(0, type(uint256).max);
        emit ContractURIUpdated();
    }

    /// One file every token points at until the base URI is set.
    function setHiddenURI(string calldata uri) external onlyOwner {
        if (metadataLocked) revert Locked();
        hidden = uri;
        emit BatchMetadataUpdate(0, type(uint256).max);
    }

    /// Only needed if collection.json isn't in the base folder, or you want it up before the reveal.
    function setContractURI(string calldata uri) external onlyOwner {
        collection = uri;
        emit ContractURIUpdated();
    }

    /// What marketplaces are asked to pay on each sale: 500 is 5%. They decide whether to.
    function setRoyalty(address to, uint96 hundredths) external onlyOwner {
        if (hundredths > MAX_ROYALTY) revert RoyaltyTooHigh();
        if (hundredths == 0) _deleteDefaultRoyalty();
        else _setDefaultRoyalty(to, hundredths);
    }

    /// Fixes where the pieces' files are, for good. The collection's own page can still change.
    function lockMetadata() external onlyOwner {
        if (bytes(base).length == 0) revert NothingToLock();
        metadataLocked = true;
        emit MetadataLocked();
    }

    function reserve(address to, uint256 quantity) external onlyOwner {
        if (quantity > maxSupply - totalSupply) revert SoldOut();
        _issue(to, quantity);
    }

    function withdraw(address payable to) external onlyOwner {
        if (to == address(0)) revert ZeroAddress();
        Address.sendValue(to, address(this).balance);
    }

    /// Without an owner, nobody could take out the money. Hand it to someone else with `transferOwnership`.
    function renounceOwnership() public view override onlyOwner {
        revert CannotRenounce();
    }
}
