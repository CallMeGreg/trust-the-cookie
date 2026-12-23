![Title screen: a fortune cookie cracked open on a diner table at night, its slip glowing](docs/screenshots/title.jpg)

# Trust the Cookie

An all-night corner diner serves cookies that come true. Make enough Luck each day to beat fate, and survive twelve days, four of
them cursed.

**Crack one. Box one. Leave the rest.**

| | | | |
|---|---|---|---|
| ![The table: three cookies on a plate, 23 picked and its result previewed](docs/screenshots/table.jpg) | ![A Lucky Break: five hits score 202,464](docs/screenshots/lucky-break.jpg) | ![The shop: sealed cookies, charms and special orders](docs/screenshots/shop.jpg) | ![Dawn of a cursed day in the fog](docs/screenshots/dawn.jpg) |

## How it plays

- A plate brings three fortune cookies. Crack one, keep one in your To-Go Box, and leave the rest.
- Five cracked cookies make a meal. Its Luck is **Base × Pattern × Ticket**: the cookies, the runs and pairs they form, and the
  lucky numbers they hit.
- Whatever wins the day gets stronger. Between days, the shop sells fortunes that change how you score.
- Nothing is rolled after you decide. The bag, the odds and the result of every choice are there to see.
- The first run teaches all of this at the table, one step at a time.

![The same table on a Mac, with fortunes on the left and patterns on the right](docs/screenshots/table-wide.jpg)

## Run it

Clone with [Git LFS](https://git-lfs.com) installed. On a Mac with Xcode:

```sh
tools/build/setup.sh                # downloads Godot 4.8 and its export templates (1.3 GB)
tools/build/ios.sh test sim         # iPhone simulator
tools/build/desktop.sh test macos   # Mac
```

Made with Godot for iPhone, iPad, Mac, Android and Steam. [Building and releasing](docs/RELEASING.md) covers the rest.
