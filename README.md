# gtnh-oc-auto-alchemy

[简体中文](README.zh-CN.md)

An OpenComputers controller for Blood Magic's **Ballad of Alchemy** in GTNH 2.9.x. It automates the recipe sample on the Blood Altar, so you can keep the ritual running without swapping samples by hand. The runtime screen shows only the current status and product.

## Requirements

- GTNH 2.9.x with Blood Magic; the included recipe data targets GTNH 2.9.3.
- An OpenComputers computer with Transposers; a Redstone I/O port is optional.
- An Internet Card and network access for online install/update.
- A working Ballad of Alchemy setup (see **Layout**).

## Layout

```text
[OC computer / network]
  |
  +-- [Altar Transposer] -- [Blood Altar] (feature-detected)
  |        |
  |        +-- [Sample container] (choose a side)
  |        +-- [Ritual input container] (choose a side)
  |        +-- [External input chest] (choose a side)
  |
  +-- [Table Transposer] -- [Alchemy Table] (feature-detected)
  |
  +-- [Redstone I/O port] (optional; active-batch signal)
```

Transposers may be reused; the three containers are selected from the Altar Transposer's sides.

## Quick start

1. Online install or update: in the OpenComputers shell, run
   ```sh
   wget -f https://raw.githubusercontent.com/751less/gtnh-oc-auto-alchemy/main/alchemy-update.lua /home/alchemy-update.lua && alchemy-update
   ```
   The updater downloads only `alchemy.lua`, `diagnose.lua`, and `src/`; it keeps your existing `alchemy.cfg`.
2. Run `alchemy` from `/home` and follow the on-screen setup:
   ```sh
   alchemy
   ```
3. Put one recipe's ingredients in the external input chest and the matching sample in the sample container. Do not add the next batch until the chest is empty; while the program waits for a missing sample or has stopped on an error, leave the chest alone.

### Manual installation

Without Internet access, download the latest release zip from [Releases](https://github.com/751less/gtnh-oc-auto-alchemy/releases/latest) and extract `alchemy.lua`, `diagnose.lua`, and `src/` to `/home`. The entry point must remain `/home/alchemy.lua`. The same files can also be copied from the repository.

## Documentation

- Full behavior, placement rules, and failure handling: [docs/MATCHING.md](docs/MATCHING.md) (Chinese)
- Setup, config, diagnostics, and tests: [docs/USAGE.md](docs/USAGE.md) (Chinese)
- Recipe data, versions, and audit: [docs/README.md](docs/README.md) (Chinese)

## License

MIT License. See [LICENSE](LICENSE).
