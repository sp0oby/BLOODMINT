# Working on this mint page

This is an NFT mint page written in Blood, forked from BloodMint. The person you're helping wants it to look like their own collection. It handles real money once it's live, so change how it looks freely and how it mints carefully.

## Before you start

1. Load the language first: read `~/.blood/toolchains/*/share/skill/SKILL.md`. Blood is new, so don't guess its syntax. If Blood says version `0.0.30` isn't installed, run `blood toolchain install 0.0.30`.
2. Read `drop.blood`, `look.blood` and `page.blood`. They're short.
3. Look at every image in `art/`. The page should come from the art: its colors, its mood, its period.
4. Ask for anything you can't see: the name, one or two sentences about the drop, links, and the contract address.

## Where things are

| To change | Edit |
| --- | --- |
| Name, words, links, chain, contract, which art shows, panel color | `drop.blood` |
| Fonts, text size, corners, gaps, which side the art is on, all CSS | `look.blood` |
| What's on the page, its order, button text, messages | `view`, `button` and `help` in `page.blood` |
| Which contract the page uses | `contract.blood`, and `owner/contract.blood` for the owner page. Start with `blood run connect.main -- 0xADDRESS`, then read `docs/contracts.md` |
| The sample contract's functions | Generated. Run `binder.main`, don't edit `nft/nft.blood` or `abi/abi.blood` |
| The lines people can open | `notes` in `drop.blood` |
| The numbers and the color strip | `facts`, `phases` and `latest` in `page.blood` |
| Connecting a phone | `walletconnect` in `drop.blood`, and where `link.pairing()` is used in `view` |
| The live wall, and people's own pieces | `live`, `pieces` and `look_at` in `page.blood`, and `.live`, `.own` and `.solo` in `look.blood` |
| The gallery | `gallery.blood`, and `.shelf` and `.closer` in `look.blood` |
| The owner's page | `owner/` |
| The library | Leave `blood3/` alone |

## Rules that keep it working

- Keep every `data-on`, `data-key` and `data-forget` in `page.blood`, `gallery.blood` and `owner/owner.blood`. They connect the buttons to the code.
- Keep the class names, or change them in both `look.blood` and `page.blood`.
- Nothing in the panel should move while someone mints. Messages go in `.slot`, which always takes one line.
- Keep the price on or next to the mint button, and keep the `.note` line. People need to see what they pay and why something failed.
- Use `--panel` and `--ink` for color. They're picked from the art, and `--ink` is always readable on `--panel`.
- No `style="..."` attributes, no scripts, and no fonts or images from other sites. The page's security policy blocks them. Put styles in `look.blood`, fonts in `fonts/` and images in `art/`.
- In HTML, `html"..."` escapes what you put in it. Don't use `raw_trusted`.
- Keep at least one backup RPC in `chain`, from a different provider than the first.
- Don't put secrets in any file. Everything here ends up public, the RPC address included.
- Don't set `gallery` until the art is revealed: the file tells everyone which piece is which.
- When you connect a contract, never guess a price, a limit or what a mint function takes. Read the verified source, and ask the person. Empty `unfinished` only when nothing is left.
- `mint` in `contract.blood` has to return the exact transaction, and the button shows what it costs. Don't show a price from anywhere else.
- After changing `Mint.sol`, follow `contracts/README.md`, or the owner page deploys the old one.
- `dist-owner/` is for the owner's computer. Never upload it.
- The person deploys and runs the mint from `blood run owner.main`, with their own wallet. Start it for them and say what to press.
- Never deploy a contract, send a transaction or change `contract` to a live address unless the person asks for exactly that.

## Design

- Start from this collection, not from what mint pages usually look like.
- Let the art be the loudest thing. One bold choice besides it is plenty.
- Skip the usual filler: gradient glows, glass cards, floating shapes, tiny capital labels, countdowns, and roadmaps nobody asked for.
- Write short, plain sentences. Don't invent numbers, partners or promises.

## Check your work

```sh
blood check
blood test
blood run -- serve     # then look at http://localhost:4173
```

Look at it on a wide window and at phone width. Click a piece, press the arrow keys and Escape, connect the demo wallet, and mint one and then three. What you minted should open by itself, and "Just minted" should show it first. Restart `serve` to see a change.
