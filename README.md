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
> **BloodMint is early (`0.8.0`) and will change, with no backward compatibility before `1.0`.**
> It targets Blood `0.0.30`, which is pre-alpha. No professional has audited the pages or the sample contract: see [Security](docs/security.md). Try your whole mint on a testnet first.

Fork it, edit one file, and get a static mint page you can host anywhere. The page, its style and its settings are all Blood: no HTML, CSS or JavaScript files, and no npm.

![Someone connects a wallet, mints four pieces, and sees them take over the page](docs/mint.gif)

| The gallery, for visitors | The owner page, for you |
| --- | --- |
| ![Every piece, with a filter for each trait](docs/gallery.png) | ![Open the sale, set prices, reveal the art](docs/running.png) |

![The page on a phone: the art, the mint button, and the piece that was minted](docs/phone.png)

## What's inside

- **The whole page in Blood.** What it shows, what its buttons do and how it looks. It compiles to a WebAssembly file of about 281 KB compressed.
- **A page to run it from.** Deploy the contract, open the mint, set prices, reveal the art and withdraw, all with your wallet. No Foundry, and no keys in a terminal.
- **A gallery.** After the reveal, people can filter the collection by trait and sort it by rarity.
- **Your own contract, if you have one.** One command connects the page to it. HashLips, other ERC721A contracts and OpenSea drops are ready made.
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

You also need an IPFS service for the art, a browser wallet, and any static web host.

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

You run your mint from a page of its own. It opens on your computer, and visitors never see it:

```sh
blood run owner.main     # then open http://localhost:4174
```

![The owner's page, filled in and ready to deploy](docs/owner.png)

Your wallet confirms everything, so no key ever goes into a file or a terminal. Before each step, the page tries it against the chain and says so if it would fail. Do the whole thing on a testnet first: in `drop.blood`, use the Sepolia line for `chain`.

### 1. Deploy your contract

`contracts/` has a small ERC-721 built on OpenZeppelin, with an allowlist phase, a public phase and a limit per wallet. It's already compiled, so there's nothing else to install.

1. In `drop.blood`, set your collection's `name` and the `chain` it goes on:

   ```blood
   chain: blood3.base("https://your-rpc.example").backed_by(["https://another-rpc.example"]),
   ```

   [40 networks](https://github.com/sp0oby/BLOOD3/blob/main/docs/tokens.md#networks) have a name like that, and any other works too. Use your own RPC for a real mint, because the public ones are rate limited. Add at least one backup from a different company. Visitors can see the address, so restrict the key to your domain. The contract needs a chain with Ethereum's Cancun upgrade.

2. Start the owner page, connect your wallet, and fill in the supply, prices and royalty. If your art came from BloodLips, paste the hash from `build/provenance.txt`. The wallet you connect becomes the owner.
3. Press Deploy. It's one transaction, and the page shows what it costs first. Minting stays closed until you open it.
4. The page gives you two lines, `contract` and `first_block`. Put them in `drop.blood`. They connect your mint page to the contract, and let people see everything they own.

**Show the code on Etherscan.** People like to see it before they mint. On your contract's page, choose Contract, then Verify. Pick "Solidity (Standard-Json-Input)" and compiler `v0.8.30+commit.73712a01`, then upload `contracts/Mint.json`.

If you change `Mint.sol`, [`contracts/README.md`](contracts/README.md) says how to compile it again. To use a contract of your own, see [Bring your own contract](#bring-your-own-contract).

### 2. Set the allowlist, if you want one

Put one address per line in `allowlist.txt` before you deploy, and it's included. To change it later, edit the file, start the owner page again and press "Use this list". Then build and upload your mint page again, because it carries the same file. Visitors can read the list.

### 3. Put the page online

Run `blood run -- build` and upload `dist/` to any static host. Don't upload `dist-owner/`: that one is yours. If your host lets you set headers, add `Content-Security-Policy: frame-ancestors 'none'` so other sites can't embed the page.

**Phone wallets.** Get a free project ID at [dashboard.walletconnect.com](https://dashboard.walletconnect.com), allow only your own domain there, and put the ID in `walletconnect`. Without it, phone users open your page in their wallet app's own browser.

### 4. Open the mint

On the owner page, press "Open to the allowlist" or "Open to everyone". "Close" stops it again. The mint page follows within seconds.

### 5. Give it the art

Your contract needs the address of your metadata folder. In BloodLips, `blood run -- metadata` gets that folder ready. Upload it to IPFS, paste its address under Art, and check the first and last piece the page shows you. Then press "Reveal the art".

**When to do it is up to you.** Do it before the mint and people see their piece right away, but anyone can also look through the whole collection first and pick their moment. Do it after the mint and it's a reveal: until then, the page says the art is still under wraps. The contract tells marketplaces to refresh.

**While the art is hidden,** you can give every piece the same stand-in. Upload a picture, then a small file like this, and give its address to the owner page:

```json
{ "name": "Still at the printer", "description": "The art is revealed after the mint.", "image": "ipfs://YOUR_PICTURE" }
```

"Lock the art" fixes the address of your pieces' files for good, and nobody can undo that. It only means something on `ipfs://` or `ar://`, so the page doesn't offer it anywhere else. Your collection's own name and picture can still change.

The page reads the art through the `gateways` in `drop.blood`, and moves on when one doesn't answer. Those are public and can be slow or turn visitors away, so put your IPFS service's own gateway first for a real mint.

### 6. Add the gallery

Once the art is revealed, people can look through the whole collection, filter it by trait, and sort it by rarity. Copy `build/gallery.json` from BloodLips next to `drop.blood`, write its name there, then build and upload again:

```blood
gallery: "gallery.json",
```

> [!IMPORTANT]
> Not before the reveal. The file says which piece is which, and anyone can open it.

### 7. Take out the money

What people pay stays in the contract until you move it. The owner page shows how much there is, and "Withdraw" sends all of it to the address you choose. Check the address first, because it can't be undone.

The owner page also changes prices and the royalty, which is 10% at most, and mints pieces for you or your team for free.

<details>
<summary><b>The same from a terminal</b></summary>

With [Foundry](https://getfoundry.sh), edit the values in `contracts/script/Deploy.s.sol`, then:

```sh
cd contracts
forge install OpenZeppelin/openzeppelin-contracts@v5.6.1 foundry-rs/forge-std --no-git
cast wallet import deployer --interactive
forge script script/Deploy.s.sol --rpc-url YOUR_RPC --account deployer --sender YOUR_ADDRESS --broadcast -g 750
```

`-g 750` raises the gas limit, and stays under the most Ethereum allows for one transaction. Ethereum's Glamsterdam upgrade charges more for new storage, and Foundry 1.7.1 still guesses by the old rules. You pay for the gas that's used, not the limit.

Everything after that is `cast send CONTRACT ... --rpc-url YOUR_RPC --account deployer`:

| | |
| --- | --- |
| `"setPhase(uint8)" 2` | Open to everyone. `1` is the allowlist and `0` is closed |
| `"setPrices(uint256,uint256)" $(cast to-wei 0.02) $(cast to-wei 0.01)` | The public and the allowlist price |
| `"setMerkleRoot(bytes32)" ROOT` | The allowlist. `blood run -- check` prints the root |
| `"setBaseURI(string)" "ipfs://YOUR_JSON_FOLDER/"` | The art. Keep the `/` at the end |
| `"setHiddenURI(string)" "ipfs://..."` | One stand-in for every piece until then |
| `"setContractURI(string)" "ipfs://..."` | Another file for your collection's details |
| `"lockMetadata()"` | Fix the art's address for good |
| `"setRoyalty(address,uint96)" ADDRESS 500` | Ask marketplaces for 5% of each sale. `1000` is the most |
| `"reserve(address,uint256)" ADDRESS 10` | Mint some for free |
| `"withdraw(address)" YOUR_ADDRESS` | Take out the money |

</details>

### Bring your own contract

Already have a contract? Set `chain` in `drop.blood`, then:

```sh
blood run connect.main -- 0xYOUR_CONTRACT
```

It gets your contract's verified functions, works out which one mints and what it costs, asks the contract to check, and writes `contract.blood`. It knows HashLips and OpenSea drops by itself. Anything it can't work out it lists, and the page won't mint until you've filled that in. It never guesses a price.

Parts your contract doesn't have, such as an allowlist or a limit, disappear from both pages. [Connecting your own contract](docs/contracts.md) has the ready-made connections, what to tell an agent, and the limits.

Read `contract.blood` before you go live, and mint once on a testnet.

## How it works

| | |
| --- | --- |
| `drop.blood` | Your settings |
| `page.blood` | The page: what it shows and what the buttons do |
| `look.blood` | The style |
| `gallery.blood` | The gallery |
| `contract.blood`, `owner/contract.blood` | Which contract the pages talk to, and how |
| `contracts-known/`, `owner/known/` | The ready-made connections |
| `questions.blood` | What the page asks a contract |
| `connect/` | The command that connects yours |
| `owner/` | The owner's page |
| `contracts/` | The sample contract, its tests, and the compiled code the owner page deploys |
| `AGENTS.md` | What a coding agent needs to know |
| `demo.blood` | The pretend chain and wallet, also used by the tests |
| `nft/nft.blood` | The contract as typed Blood functions, made from its ABI |
| `main.blood`, `settings.blood`, `color.blood` | The commands, the checks, and the colors picked from the art |
| `blood3/` | A copy of [Blood3](https://github.com/sp0oby/BLOOD3) `0.6.0`, the library that talks to wallets and the chain |

Browsers only let JavaScript talk to wallets, so the finished site has one script of about 150 lines. It comes from Blood3, carries messages and makes no decisions.

`blood3/` is in the repo so a fork works right away.

## Limits

- **WalletConnect hasn't met every wallet.** It has connected a real phone through WalletConnect's own relay, and it's tested against an older release of their wallet library. Try it with the wallets your people use before you launch.
- **The page trusts your RPCs** for what it shows. The wallet still shows the real transaction before signing.
- **Minting costs gas.** On Ethereum the sample contract used about 118,000 gas for a first mint of one and 151,000 for three, before the Glamsterdam upgrade. Expect more on a chain that has it.
- **Other contracts:** ERC-721 only. Mints that need a signature, a token id or an ERC-20 payment have to be written by hand, and allowlists made on OpenSea's own site don't work here.
- **The allowlist is a list of addresses** with one shared limit, not an amount per address.

## Credits

- **[Blood](https://github.com/anomalyco/blood)** by Anomaly (MIT). BloodMint depends on its `html`, `http`, `image` and `uint` packages.
- **[Blood3](https://github.com/sp0oby/BLOOD3)** (MIT), included in `blood3/`.
- **[OpenZeppelin Contracts](https://github.com/OpenZeppelin/openzeppelin-contracts)** (MIT). The sample contract is built on them.
- **HashLips'** NFT ERC721 Collection, **[ERC721A](https://github.com/chiru-labs/ERC721A)** and **[SeaDrop](https://github.com/ProjectOpenSea/seadrop)**, whose public functions the ready-made connections call. Only the lists of those functions are here, none of their code.
- **[League Gothic](https://github.com/theleagueof/league-gothic)** and **[Special Gothic](https://github.com/AlistairMcCready/Special-Gothic)** are the typefaces, both under the SIL Open Font License ([one](fonts/league-gothic-LICENSE.txt), [two](fonts/special-gothic-LICENSE.txt)). The wordmark is drawn from [DM Sans](https://github.com/googlefonts/dm-fonts), under the same license.

No code is copied from other Blood projects.

## Changelog

**0.8.0**

- Use the page with a contract you already have: `blood run connect.main -- 0xYOUR_CONTRACT`. HashLips, ERC721A style contracts and OpenSea drops are ready made.
- The contract and the pages went through a security review. What it found is fixed, and listed in [Security](docs/security.md).
- **The contract:** ownership can't be given up with money inside, a withdrawal needs a real address, zero supply or limit is refused, and the royalty stops at 10%. Collections you've already deployed keep working, and can't be changed: read [Security](docs/security.md) for what to avoid with them.
- "Lock the art" says what it really locks, and is only offered for `ipfs://` and `ar://`.
- Blood3 0.6.0: quicker loading, named networks, and pages that follow a mint someone sped up or cancelled.
- The deploy command from a terminal no longer asks for more gas than Ethereum allows.

**0.7.1**

- Fixed: in a short window, a piece's details in the gallery were cut off on the right.

**0.7.0**

- The owner page, `blood run owner.main`: deploy and run the whole mint with your wallet.
- A gallery with trait filters and rarity, from BloodLips' `gallery.json`.
- The contract takes its whole setup in the transaction that deploys it, so a deploy can't stop halfway with the price at 0. Contracts you've already deployed keep working.
- The compiled contract and a file for verifying it on Etherscan are in `contracts/`.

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
