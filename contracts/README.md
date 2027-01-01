# The sample contract

`src/Mint.sol` is the contract, and `test/` tests it. The owner page deploys `Mint.bin`, which is that contract already compiled, so you don't need any of this unless you change the contract.

`Mint.json` is for [verifying it on Etherscan](../README.md#1-deploy-your-contract).

## If you change Mint.sol

With [Foundry](https://getfoundry.sh), in this folder:

```sh
forge install OpenZeppelin/openzeppelin-contracts@v5.6.1 foundry-rs/forge-std --no-git
forge inspect Mint bytecode > Mint.bin
forge verify-contract 0x0000000000000000000000000000000000000000 src/Mint.sol:Mint --show-standard-json-input > Mint.json
forge test
```

Then, in the main folder, write the contract's functions in Blood again:

```sh
blood run binder.main -- contracts/out/Mint.sol/Mint.json bloodmint.nft nft/nft.blood
```
