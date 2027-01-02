# Security

**No professional has audited BloodMint or its contract.** Before `0.8.0`, automated auditors that hadn't written the code went through the contract, the pages and [Blood3](https://github.com/sp0oby/BLOOD3/blob/main/docs/security.md), tried to break them, and proved what they found with tests. That finds real mistakes, but it isn't what a security firm does.

Found a problem that could cost someone money? Open an issue that says so, without the details, and ask for a private way to send them.

## The sample contract

Nothing found lets a stranger take money, pay too little, mint past the supply or get around the allowlist. These were fixed in `0.8.0`:

| What | How bad | Already deployed the old one? |
| --- | --- | --- |
| Giving up ownership left the money in the contract for good | Medium | Never call `renounceOwnership` |
| Withdrawing to the zero address destroyed the money | Low | Check the address |
| A supply or limit of zero could be deployed and never corrected | Low | Nothing to do |
| The royalty could be raised to 100% at any time. Now 10% is the most | Low | Keep it where you said it would be |
| "Lock the art" promised more than it did | Low | See below |

The contract has 42 tests, including random crowds of buyers and owners, and one that makes sure `Mint.bin` is the code in `Mint.sol`.

## The pages and the connect command

With the sample contract, HashLips and OpenSea drops, people paid exactly what the button said, in both phases. Nothing critical or serious was found. These were fixed before `0.8.0` came out, and most are about contracts other than the sample one:

| What | How bad |
| --- | --- |
| A HashLips copy with its own allowlist price was taken for the original, so listed people would have paid the public price | Medium |
| With an unusual ABI, the connect command could write a call to the wrong mint function | Medium |
| The owner page sent money, free pieces or a smaller supply on one press. Those ask again now | Medium |
| "You minted" could show when no piece arrived | Low |
| On contracts with both a pause and a sale switch, "Open to everyone" said "Done" while the sale stayed closed | Low |
| The lock could be offered before the page knew where the art was | Low |
| Smaller things: an allowlist shown as over while open, the wrong root in the steps for some contracts, a button that stayed off, and names that broke the project | Low |

## What buyers have to trust you with

You can close the mint, change prices, mint the rest for yourself, change the art until you lock it, and hand the contract to someone else. So for a big mint:

- Use a multisig as the owner. One stolen key is enough otherwise.
- Say how many pieces you'll keep, and mint them before you open.
- Publish the hash from BloodLips' `provenance.txt` before the sale.
- Reveal after the mint closes. Anyone who sees the art during the sale can pick.
- Lock the art after the reveal, on `ipfs://` or `ar://`. The lock fixes the address, so on a normal web server whoever runs it can still swap the files. The collection's own name and picture can still change.
- Run the whole thing on a testnet first, with the wallets you'll use.

The limit per wallet counts addresses. Someone with ten wallets gets ten times as many.
