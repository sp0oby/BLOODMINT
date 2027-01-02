# Connecting your own contract

The mint page and the owner page ask one file each about the contract: `contract.blood` and `owner/contract.blood`. Nothing else in the page knows what your functions are called.

## The shortest way

1. Set `chain` in `drop.blood`.
2. Run this, with your contract's address:

   ```sh
   blood run connect.main -- 0xYOUR_CONTRACT
   ```

3. Put the address in `drop.blood` as `contract`, and finish whatever the command says it couldn't work out.
4. Run `blood check`, then `blood run -- serve`. Try a mint on a testnet before the real one.

If you have an agent, tell it:

```text
Run `blood run connect.main -- 0xYOUR_CONTRACT`, put the address in drop.blood, and read what the command lists.
For each thing it couldn't work out, read the contract's verified source and finish it in contract.blood.
questions.blood and owner/controls.blood explain each answer. Never guess a price or what a mint function takes: ask me.
Empty `unfinished` only when nothing is left. Then run `blood check`, `blood test` and `blood run -- check`.
Don't send any transaction.
```

## Ready-made connections

To choose one by hand, change the last line of `contract.blood`: what it returns, and its type.

| Contract | The line |
| --- | --- |
| The sample contract, old or new | `pub fn yours() -> known.Ours { known.Ours {} }` |
| HashLips on ERC721A | `pub fn yours() -> known.Erc721a { known.hashlips() }` |
| Another ERC721A style contract | `pub fn yours() -> known.Erc721a { known.Erc721a { mint: "publicMint", price: "mintPrice", supply: "MAX_SUPPLY", paused: "", active: "saleActive", per_wallet: "MAX_PER_WALLET", first: .Some(0) } }` |
| An OpenSea drop (ERC721SeaDrop) | `pub fn yours() -> known.SeaDrop { known.SeaDrop {} }` |

They live in `contracts-known/`, and their owner side in `owner/known/`. ERC721A has no mint function or price of its own, so every project names them. An empty name means your contract doesn't have it. For the owner page, name the owner's functions too, under `own`.

**SeaDrop.** The price, times, limit and fee come from the chain. If the drop takes a fee and doesn't clearly say who gets it, the page refuses to mint and says so. Write the address as `fee_to`. For an allowlist you make yourself, fill in the terms, and press "Use this list" on the owner page:

```blood
pub fn yours() -> known.SeaDrop { known.SeaDrop { list: .Some(known.Terms { price: "0.005", limit: 2, opens: 1803319200, closes: 1803405600 }) } }
```

The terms are part of the list's root, so changing one needs the button again. Lists made on OpenSea's site, token-gated mints and signed mints aren't supported.

## What the command does

- Takes the chain and RPCs from `drop.blood`, and follows EIP-1967, beacon and EIP-1167 proxies to the real code.
- Gets the verified ABI from Sourcify. With `ETHERSCAN_API_KEY` set, it tries Etherscan next. It never prints or saves the key. `--abi FILE` uses a file you have.
- Recognises the sample contract, HashLips and SeaDrop. For anything else it writes `contract.blood`, `owner/contract.blood` and `abi/abi.blood`.
- Asks the contract each thing it found, and shows you the answers.
- Lists what it couldn't work out, with the functions it might be. It never picks between two prices or two mint functions. Until you finish, the page shows but won't mint, and `blood run -- build` stops.
- Asks before it writes over anything, and refuses if you've changed the files. `--force` skips both.
- Lets only plain Solidity names and types through, so an ABI can't put code in your files or codes in your terminal.

## What hides itself

| The contract has no | On the mint page | On the owner page |
| --- | --- | --- |
| Supply | The bar and "of 333" | The supply, and the limit on how many to keep back |
| Limit per wallet | The "Per wallet" line | The limit |
| Allowlist | The "Allowlist" line | The list, its button and its price |
| Count | "Minted" and the bar | "Minted" |
| Known first number | "Last minted" and "Just minted" | |
| Switch, setter, reveal, lock, royalty, reserve or withdraw | | That button or part |

A contract with opening times gets an "Opens" line.

## Limits

- The live Sourcify and Etherscan sites weren't reachable from the test machine. The command was tested against local servers that answer the way their docs say.
- The command's HTTPS is Blood's own, which isn't audited. It refuses certificates nobody vouches for. Read `contract.blood` before you go live.
- The command goes by names and types. It can't see that a contract charges a hidden extra. The page tries every mint against the chain first, so a wrong price fails without costing anything, except on contracts that accept too much.
- ERC-721 only. Mints that need a token id, a signature or an ERC-20 payment have to be written by hand.
- An allowlist is only connected when `allowlist.txt` already matches the root on the contract. Until then the page shows the public phase. Contracts hash addresses in one of two ways, and the command shows the root for each: check `keccak256` in the source to see which is yours.
- HashLips lets each listed wallet mint once. The page only finds out when it tries.
- On a SeaDrop where the allowlist and the public phase are open together, the page shows both and mints at the public price. Close one before you open the other.
- SeaDrop's opening times go by the visitor's clock.
- `mint` in `questions.blood` has to return the exact transaction. The button shows that transaction's value, so the two can't differ.
