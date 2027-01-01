<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.svg">
  <img alt="" src="docs/logo.svg" width="130">
</picture>

<img alt="BloodMint" src="docs/bloodmint.svg" width="440">

**An NFT mint page you fork and make yours, written in [Blood](https://github.com/anomalyco/blood).**

[Quick start](#quick-start) · [Make it yours](#make-it-yours) · [Go live](#go-live) · [How it works](#how-it-works) · [Limits](#limits) · [Credits](#credits)

</div>

> [!WARNING]
> **BloodMint is early (`0.6.3`) and will change, with no backward compatibility before `1.0`.**
> It targets Blood `0.0.30`, which is pre-alpha. Neither the page nor the sample contract is audited. Try your whole mint on a testnet first.

Fork it, edit one file, and get a static mint page you can host anywhere. The page, its style and its settings are all Blood: no HTML, CSS or JavaScript files, and no npm.

![The test art as an uncut sheet, next to the mint panel](docs/page.png)

## What's inside

- **The whole page in Blood.** What it shows, what its buttons do and how it looks. It compiles to a WebAssembly file of about 245 KB compressed.
- **Allowlist and public phases.** The page follows the contract, so it opens by itself when you change the phase.
- **A rehearsal before every mint.** The page runs the mint against the chain first. If it would fail, the wallet never opens and the page says why.
- **The reveal.** After a mint, the pieces you got take over the sheet, with their traits. If the art is still hidden, they appear by themselves once you reveal it.
- **Backup RPCs.** If the one you use goes down in the middle of a mint, the page moves to the next and carries on.
- **Video, sound and 3D.** Videos play and sound gets a player. A 3D model or a page shows its picture, with a link to open it.
- **Any browser wallet.** It finds installed wallets through EIP-6963, and switches or adds the network when needed.
- **Wallets on a phone.** Add a free WalletConnect project ID and people can scan a code, or jump to their wallet app.
- **A live wall.** "Just minted" shows the newest nine pieces and who holds them, and new ones land as they're minted.
- **Your pieces.** Anyone who connects can see every piece they own, not just the ones they minted a moment ago.
- **No surprises on price.** The network fee shows before the wallet opens, and ENS names show in place of addresses.
- **A locked-down page.** Its security policy lets it contact your RPC, your IPFS gateways, and WalletConnect if you turn it on. Nothing else.
- **No keys.** The wallet does all the signing.
- **The art is the design.** Your pieces sit edge to edge like an uncut sheet of prints. Move over one and the panel takes its strongest color. Click it and it fills the sheet. The progress bar is a printer's strip made from the same colors, so when you swap the images, the whole page changes.
- **Room for your story.** A few lines people can open, for what they get, who you are, or the license.
- **Ready for marketplaces.** The sample contract gives them your collection's details and royalty, and tells them to look again when you reveal the art.
- **Any EVM chain.** Ethereum is the default. Another chain is one line.

## The kit

| | |
| --- | --- |
| [BloodLips](https://github.com/sp0oby/BLOODLIPS) | Turns your layers into the collection: images, metadata, rarity |
| **BloodMint** (this one) | The contract, and the page people mint from |
| [Blood3](https://github.com/sp0oby/BLOOD3) | The library underneath, for building any other page that talks to a chain |

Art already done? Start here. If not, start with BloodLips and come back at [Go live](#go-live).

You also need an IPFS service for the art, [Foundry](https://getfoundry.sh) to deploy the contract, and any static web host.

## Quick start

1. Install Clang and `wasm-ld`, then Blood `0.0.30`:

   | You're on | First |
   | --- | --- |
   | Ubuntu 24.04 or newer | `sudo apt install clang lld` |
   | Mac with Apple silicon, macOS 15 or newer | `xcode-select --install`, then `brew install lld` |
   | Windows | Blood's own Windows version is experimental. Install Ubuntu with `wsl --install`, then follow the Ubuntu line inside it |

   ```sh
   curl -fsSL https://blood-lang.org/install.sh | sh
   export PATH="$HOME/.blood/bin:$PATH"
   ```

   If you get a newer Blood than `0.0.30`, that's fine. This repo asks for `0.0.30`, and Blood offers to download it. Say yes, or run `blood toolchain install 0.0.30`.

2. Fork this repo, clone your fork, and start it:

   ```sh
   git clone https://github.com/YOUR_NAME/BLOODMINT
   cd BLOODMINT
   blood run -- serve
   ```

3. Open `http://localhost:4173`. It starts as a demo with a pretend chain and wallet, so you can click through a whole mint.

| Command | |
| --- | --- |
| `blood run -- serve` | Build it and serve it on your computer |
| `blood run -- build` | Write the finished site to `dist/` |
| `blood run -- check` | Look over your settings and show the allowlist root |
| `blood test` | Run the tests |

## Make it yours

### With an agent

Put your images in `art/`, open your fork in your coding agent, and paste this. Fill in the brackets first:

```text
Read AGENTS.md, then make this mint page look like my collection. My images are in art/.

Name: [name]
What it is: [one or two sentences]
Links: [X, Discord, website]
Chain: [Ethereum, Base, ...]
The feel I want: [a few words, or a site or poster you like]

Leave contract as "demo". Show me the page on a wide window and at phone width before you call it done.
```

[`AGENTS.md`](AGENTS.md) tells the agent where things are, what not to break and how to check its work. Then ask for changes the way you'd ask a person:

```text
Put the art on the left and make the buttons round.
Use the font in ~/Downloads/MyFont.woff2 for the name.
Show one big piece instead of the sheet.
Add a line under the price that says the art is fully on chain.
Make the panel plain white and let only the art have color.
```

### By hand

**1. Your drop.** Everything is in [`drop.blood`](drop.blood):

```blood
name: "My Collection",
description: "One sentence about it.",
art: ["cover.png", "blue.png", "gold.png"],   // files in art/
color: "art",                                 // or "paper", or a color like "#ffffff"
notes: [Note { title: "What do I get?", text: "..." }],
```

**2. Your look.** The quick changes are at the top of [`look.blood`](look.blood):

| | |
| --- | --- |
| `NAME_FONT`, `TEXT_FONT`, `TEXT_SIZE` | The type |
| `CORNERS` | `"0"` is square, `"99px"` makes pills |
| `EDGE`, `GAP` | Space around the words, and between pieces |
| `WALL` | The color behind minted pieces |
| `SHEET_SIDE` | `"left"` or `"right"` |
| `COLUMNS` | Pieces per row, or `0` for the squarest sheet |

The rest of that file is ordinary CSS. `--panel` and `--ink` hold the current piece's color and the black or white that reads best on it.

**3. Your font.** Put a `.woff2` file in `fonts/`, add a line for it in `fonts()`, and use its name:

```blood
const NAME_FONT: str = "\"My Font\", sans-serif"

Font { family: "My Font", file: "my-font.woff2" },
```

If the name comes out too big or too small, change the two numbers in `name_size`. Check that the font's license lets you put it on a website.

**4. Your words and layout.** In [`page.blood`](page.blood), `view` is the page, `button` is what the button says, and `help` is the line above it. Move or rewrite anything, but keep the `data-on` and `data-key` attributes.

Stop the server and run `blood run -- serve` again to see a change. For a different kind of page, such as a single image, set `art` to one file. The sheet takes care of itself.

![One piece opened, with the panel in its color](docs/open.png)

It doesn't have to look like ours. This is the same page with other art, a system font, round corners, a dark `WALL`, no `notes`, and a dozen lines added after the rest of the CSS in `look.blood`. Nothing about how it mints was touched:

![A different collection: one centered column on a dark background](docs/another.png)

<details>
<summary><b>The CSS for that</b></summary>

```css
main { display: block; max-width: 620px; margin: 0 auto; padding: 48px 20px; }
.stage { position: static; width: 100%; }
.sheet { border-radius: 28px; }
.tabs { justify-content: center; margin-bottom: 12px; }
.tabs button { border-radius: 99px; }
.words, .words > section { position: static; min-height: 0; padding: 0; background: none; }
.words { padding-top: 28px; text-align: center; }
.facts dt { text-align: left; }
header p { margin: 0 auto; }
.bar { display: none; }
.slot, .links { justify-content: center; }
```

</details>

If you need art first, [BloodLips](https://github.com/sp0oby/BLOODLIPS) turns layers into a collection with metadata that fits this contract.

## Go live

### 1. Deploy a contract

`contracts/` has a small ERC-721 built on OpenZeppelin, with an allowlist phase, a public phase and a limit per wallet. Edit the name, supply, prices, limit and royalty in `contracts/script/Deploy.s.sol`. If your art came from BloodLips, paste the hash from `build/provenance.txt` there too, with `0x` in front. Then, with [Foundry](https://getfoundry.sh):

```sh
cd contracts
forge install OpenZeppelin/openzeppelin-contracts@v5.6.1 foundry-rs/forge-std --no-git
forge test
cast wallet import deployer --interactive
forge script script/Deploy.s.sol --rpc-url YOUR_RPC --account deployer --sender YOUR_ADDRESS --broadcast -g 900 --slow
```

`cast wallet import` asks for your private key and a password, and keeps the key encrypted on your computer. Later commands ask for that password.

`-g 900` raises the gas limit. Ethereum's Glamsterdam upgrade charges more for new storage, and Foundry 1.7.1 still guesses by the old rules, so without it a deploy can run out of gas. You pay for the gas that's used, not the limit. On Sepolia, which has the upgrade, this contract used 14.3 million gas. Under the old rules it used 2.1 million.

`--slow` waits for each step before sending the next. Without it, an account that's been upgraded to a smart account, as MetaMask offers to do, gets "in-flight transaction limit reached". If that happens, the contract is there but its prices aren't set, and a price of 0 means free. Before you open the mint, set them with [the owner commands](#other-things-the-owner-can-do) below.

Use a testnet first. To use a contract of your own, see [Bring your own contract](#bring-your-own-contract).

### 2. Point the page at it

In `drop.blood`, set `contract` to the address and `chain` to your network:

```blood
contract: "0x...",
chain: blood3.Chain { id: 8453, name: "Base", rpc: "https://your-rpc.example", explorer: "https://basescan.org", symbol: "ETH" }
    .backed_by(["https://another-rpc.example"]),
```

Use your own RPC for a real mint, because the public ones are rate limited. Add at least one backup from a different company: the page switches when the first stops answering or says to slow down. Its address is visible to visitors, so restrict the key to your domain. The sample contract needs a chain with Ethereum's Cancun upgrade.

The deploy prints a `first_block`. Put that in `drop.blood` too, and people can open "Yours" to see everything they own.

**Phone wallets.** Get a free project ID at [dashboard.walletconnect.com](https://dashboard.walletconnect.com), allow only your own domain there, and put the ID in `walletconnect`. Without it, phone users open your page in their wallet app's own browser.

### 3. Give it the art

Your contract needs the address of your metadata folder. In BloodLips, `blood run -- metadata` gets that folder ready. Upload it to IPFS, then:

```sh
cast send CONTRACT "setBaseURI(string)" "ipfs://YOUR_JSON_FOLDER/" --rpc-url YOUR_RPC --account deployer
```

Keep the `/` at the end. The contract adds the token's number and `.json`. It also finds `collection.json` there, which BloodLips makes, so marketplaces get your collection's name, picture and links.

**When to do it is up to you.** Set it before the mint and people see their piece right away, but anyone can also look through the whole collection first and pick their moment. Set it after the mint and it's a reveal: until then, the page says the art is still under wraps. When you set it, the contract tells marketplaces to refresh.

**While the art is hidden,** you can give every piece the same stand-in. Upload a picture, then a small file like this, and pass its address to `setHiddenURI`:

```json
{ "name": "Still at the printer", "description": "The art is revealed after the mint.", "image": "ipfs://YOUR_PICTURE" }
```

`lockMetadata()` stops the art from ever changing again.

The page reads the art through the `gateways` in `drop.blood`, and moves on when one doesn't answer. Those are public and can be slow or turn visitors away, so put your IPFS service's own gateway first for a real mint.

### 4. Set the allowlist

Put one address per line in `allowlist.txt` and run `blood run -- check`. Store the root it prints:

```sh
cast send CONTRACT "setMerkleRoot(bytes32)" ROOT --rpc-url YOUR_RPC --account deployer
```

If you change the list, do both again. The list is published with the page, so visitors can read it.

### 5. Upload

Run `blood run -- build` and upload `dist/` to any static host. If your host lets you set headers, add `Content-Security-Policy: frame-ancestors 'none'` so other sites can't embed the page.

### 6. Open the mint

```sh
cast send CONTRACT "setPhase(uint8)" 2 --rpc-url YOUR_RPC --account deployer
```

`1` opens it for the allowlist, `2` for everyone, and `0` closes it. The page follows within seconds.

### 7. Take out the money

What people pay stays in the contract until the owner moves it:

```sh
cast send CONTRACT "withdraw(address)" YOUR_ADDRESS --rpc-url YOUR_RPC --account deployer
```

It sends everything to that address. Check the address first, because it can't be undone.

### Other things the owner can do

They all go through `cast send CONTRACT ... --rpc-url YOUR_RPC --account deployer`:

| | |
| --- | --- |
| `"reserve(address,uint256)" ADDRESS 10` | Mint some to yourself or your team for free |
| `"setPrices(uint256,uint256)" $(cast to-wei 0.02) $(cast to-wei 0.01)` | Change the public and allowlist price |
| `"setRoyalty(address,uint96)" ADDRESS 500` | Ask marketplaces for 5% of each sale. It's up to them to pay it |
| `"setHiddenURI(string)" "ipfs://..."` | Show one stand-in for every piece until you set the real art |
| `"setContractURI(string)" "ipfs://..."` | Use a different file for your collection's details |
| `"lockMetadata()"` | Fix the art's address for good |

### Bring your own contract

Make typed functions from your contract's ABI:

```sh
blood run binder.main -- path/to/YourContract.json bloodmint.nft nft/nft.blood
```

Then run `blood check`. If a name differs from the sample contract, it points at each call to change: most are in `sale` near the top of `page.blood`, and a few in `demo.blood`.

## How it works

| | |
| --- | --- |
| `drop.blood` | Your settings |
| `page.blood` | The page: what it shows and what the buttons do |
| `look.blood` | The style |
| `AGENTS.md` | What a coding agent needs to know |
| `demo.blood` | The pretend chain and wallet, also used by the tests |
| `nft/nft.blood` | The contract as typed Blood functions, made from its ABI |
| `main.blood`, `settings.blood`, `color.blood` | The commands, the checks, and the colors picked from the art |
| `blood3/` | A copy of [Blood3](https://github.com/sp0oby/BLOOD3) `0.4.1`, the library that talks to wallets and the chain |

Browsers only let JavaScript talk to wallets, so the finished site has one script of about 150 lines. It comes from Blood3, carries messages and makes no decisions.

`blood3/` is in the repo so a fork works right away. To fetch it from GitHub instead, delete the folder and `workspace.blood`, and copy the `deps` and `grants` from Blood3's README into `package.blood`. The ABI command stays in Blood3, so run it from a clone of that repo.

## Limits

- **WalletConnect hasn't met every wallet.** It has connected a real phone through WalletConnect's own relay, and it's tested against an older release of their wallet library. Try it with the wallets your people use before you launch.
- **The page trusts your RPCs** for what it shows. The wallet still shows the real transaction before signing.
- **Minting costs gas.** On Ethereum the sample contract used about 118,000 gas for a first mint of one and 151,000 for three, before the Glamsterdam upgrade. Expect more on a chain that has it.
- **The allowlist is a list of addresses** with one shared limit, not an amount per address.

## Credits

- **[Blood](https://github.com/anomalyco/blood)** by Anomaly (MIT). BloodMint depends on its `html`, `http`, `image` and `uint` packages.
- **[Blood3](https://github.com/sp0oby/BLOOD3)** (MIT), included in `blood3/`.
- **[OpenZeppelin Contracts](https://github.com/OpenZeppelin/openzeppelin-contracts)** (MIT). The sample contract is built on them.
- **[League Gothic](https://github.com/theleagueof/league-gothic)** and **[Special Gothic](https://github.com/AlistairMcCready/Special-Gothic)** are the typefaces, both under the SIL Open Font License ([one](fonts/league-gothic-LICENSE.txt), [two](fonts/special-gothic-LICENSE.txt)). The wordmark is drawn from [DM Sans](https://github.com/googlefonts/dm-fonts), under the same license.

No code is copied from other Blood projects.

## Changelog

**0.6.3**

- Blood3 0.4.1: art with accents or emoji in its address can't stop the page anymore.
- The repo now names the Blood version it needs, so a newer Blood still builds it.

**0.6.2**

- `WALL` in `look.blood` sets the color behind minted pieces.
- A second look in the README.

**0.6.1**

- A smaller code for phone wallets.

**0.6.0**

- Backup RPCs, with `backed_by` in `drop.blood`. A mint survives an RPC going down.
- Videos and sound play, and 3D pieces link to their file.

**0.5.0**

- "Just minted": a live wall of the newest pieces.
- Above the art, you switch between the art, the newest mints, and your own. What you mint opens by itself.
- The panel no longer moves while you mint or when the art arrives. Traits sit under the piece.
- The name, notes and numbers fit shorter screens.

**0.4.1**

- The deploy command works from smart accounts.

**0.4.0**

- The contract supports royalties (ERC-2981), collection details (ERC-7572), and a stand-in while the art is hidden. It tells marketplaces to refresh after a reveal (ERC-4906).
- The numbers are laid out like a job ticket: what each phase costs, which one is open, and the last mint.
- The progress bar inks up in your art's own colors, and runs while a mint is on its way.
- Moving over a piece tries its color on.
- `notes` in `drop.blood`: lines people can open to read more.
- On a computer, the mint button stays in view.
- Contracts deployed before this version still work with the page.

**0.3.2**

- The art loads through several IPFS gateways, so one that's slow or blocks visitors doesn't leave blanks. `gateway` in `drop.blood` is now the list `gateways`.

**0.3.1**

- The code for phone wallets fills the big side of the page.
- People using their phone's camera can pick their wallet, and get a code that opens that app.
- Pieces whose art isn't out yet show their number instead of a blank space.

**0.3.0**

- Connect a wallet on a phone with WalletConnect.
- "Your pieces" shows everything a wallet owns.
- After a mint, the pieces you got take over the sheet. If the art is hidden, they appear when you reveal it.
- The network fee shows before you mint, and ENS names show on Ethereum.
- Wallet logos show up.
- The deploy step raises the gas limit for Ethereum's Glamsterdam upgrade, and every owner command is written out.

**0.2.0**

- First release: a mint page written in Blood, with an allowlist, a demo mode and a sample contract.

## License

[MIT](LICENSE), including the placeholder art. Not affiliated with Anomaly.
