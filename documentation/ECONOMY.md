# Harbor coins

A new traveler starts with **15 coins** and a cup of mint tea. Your balance appears beside the gold coin in the upper right. A green number shows income and a coral number shows spending.

Open the satchel with **I**, then press **Left** or **Right** to open the wallet. On a controller, use the north face button and the D-pad. The wallet lists the six latest transactions, newest first. Each row shows the reason, the change and the balance immediately afterward. Press an arrow or **Esc** to return to the satchel. **Enter** closes the wallet.

## Buy a cap on your first evening

1. Walk to a glint between buildings and press **F**. You receive a district find and 2 coins.
2. Press **E** at a shop counter and select **Sell all finds**. One find brings in 5 more coins, so you now have 22.
3. Talk to the shopkeeper again and buy a **Copper cap** for 20. The cap goes into your satchel and unlocks a wardrobe option. Your remaining balance is 2.

Sales include every district find you carry. Food, clothing, tools and the Core prism stay in your bag. The satchel holds 24 items. A full bag or insufficient funds leaves your balance untouched.

## Counter prices

Press **E** near a counter to browse both products. Use **Up / Down** and **Enter** to choose. **F** performs the quick action shown in the lower-left prompt. Owned clothing and tools can be equipped or used again free of charge.

| Counter | Quick purchase | Second offer |
| --- | --- | --- |
| Ramen | Miso bowl · 4 | Mint tea · 3 |
| Shop | Copper cap · 20 | Star apple · 2 |
| Café | Mint tea · 3 | Miso bowl · 4 |
| Greenhouse | Star apple · 2 | Indigo flower · 10 |
| Workshop | Brass bell · 6 | Copper cap · 20 |
| Laundry | Indigo flower · 10 | Brass bell · 6 |
| Library | Sky atlas · 5 | Mint tea · 3 |

## Earning coins

| Activity | Coins |
| --- | --- |
| Collect a street find, then sell it | 2 on pickup, 5 on sale |
| Complete a delivery | 12 solo, 18 each with a nearby partner on the same errand |
| Restore a district relay for the first time | 6 solo, 12 each as a duet |
| Claim the Core prism after restoring all eight relays | 24 |
| Win a round of Pulse | 5 |
| Dance at the festival | 3 solo, 5 alongside another dancer |
| Discover a floor keepsake | 4 |
| Read a new street plaque or find a secret relay | 8 |
| Discover Reed's storm song | 9 |
| First win against each Tide Choir pirate | 8 |
| First win against each Lantern Admiral | 14 |
| First win against each Sea Emperor | 22 |

The [Bellwake Bay](PLAY.md#bellwake-bay) deck has 17 challengers worth 210 coins in total. Each first win belongs to your profile on this host. A rematch is free. Losses never cost coins.

## Changing the rules

The [economy module](../server-rs/src/world/economy.rs) defines starting funds, bag capacity, prices, item effects, stock, reward amounts and receipt retention. To add a product, define it once, add it to `CATALOGUE` and place it in a counter's `stock` pair. The first entry is the quick purchase. Add the matching satchel icon and use label to the client. The [counter service](../server-rs/src/world/actions/services.rs) builds labels and executes typed actions. Clients send the current dialogue ID and choice index. The server checks the speaker, floor, distance and expiration and consumes each choice once.

Balances, items, unlocks and receipts share a single SQLite profile checkpoint. They follow the same profile between rooms on one server. Existing saves keep their coin balances and start with no prior receipts. The server sends only the requesting player their history when the wallet opens. Ordinary snapshots include the owner's balance and the sale price of a find. Other travelers cannot request someone else's wallet.

Run the focused tests from the repository root.

```sh
cargo test --manifest-path server-rs/Cargo.toml --locked --release wallet
npm run build:server
node --test --test-name-pattern=wallet tests/server-rust.test.mjs
node --test tests/wallet.mjs
```

The network test starts a temporary server, buys an item, verifies that another traveler cannot read the receipt, restarts the server and checks the purchase in a new room. The client tests run the GML for the wallet, satchel labels and balance changes. Use `bash tests/gallery.sh` after a native build to inspect the wallet with and without receipts.
