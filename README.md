<h1 align="center">tyr</h1>

<h1 align="center">
<a href='#'><img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" width="600px"/></a>
  <br> <br>
  <div>
    <a href="https://github.com/IogaMaster/tyr/issues">
        <img src="https://img.shields.io/github/issues/IogaMaster/tyr?color=fab387&labelColor=303446&style=for-the-badge">
    </a>
    <a href="https://github.com/IogaMaster/tyr/stargazers">
        <img src="https://img.shields.io/github/stars/IogaMaster/tyr?color=ca9ee6&labelColor=303446&style=for-the-badge">
    </a>
    <a href="https://github.com/IogaMaster/tyr">
        <img src="https://img.shields.io/github/repo-size/IogaMaster/tyr?color=ea999c&labelColor=303446&style=for-the-badge">
    </a>
    <a href="https://github.com/IogaMaster/tyr/blob/main/.github/LICENCE">
        <img src="https://img.shields.io/static/v1.svg?style=for-the-badge&label=License&message=MIT&logoColor=ca9ee6&colorA=313244&colorB=cba6f7"/>
    </a>
    <br>
    </div>
        <img href="https://builtwithnix.org" src="https://builtwithnix.org/badge.svg"/>
   </h1>
   <br>

With tyr you can write build scripts in odin.

- 🏗️ Package Manager
    - Git Based
    - Simple to use
    - Configurable subdirs
    - Clean linking as a collection
    - Uses a lockfile for pinned git dependencies
- ⚙️ Simple Build System
    - 🏭 Provides utilies for `git`, `logging`, `build flags` and more!
    - 🌐 Builtin Run Task!
<!-- - 📦 Allows -->
<!--     - [mcman](https://github.com/ParadigmMC/mcman) -->
<!--     - [playit](https://playit.gg/) -->

#### Why?

I was using `zig` as a package manager and build system for odin. Which kind of sucks because you need two languages tooling.
Also the package manager doesn't make working with non `zig` deps simple.

So I built my own, inspired by `odpkg` and `nob.h`, as an all in one tool for building odin code.

## 📦 Installation and Usage

#### Installation:
<details>
<summary>🪟 Windows</summary>

The listed installation script will copy `tyr` into the `shared` collection of odin.
Allowing all your projects to use it.
After that, any new packages should be managed by tyr.
```bash
irm https://raw.githubusercontent.com/IogaMaster/tyr/refs/heads/main/scripts/install.ps1 | iex
```

</details>

<details>
<summary>🐧🍎 Unix</summary>

The listed installation script will copy `tyr` into the `shared` collection of odin.
Allowing all your projects to use it.
After that, any new packages should be managed by tyr.
```bash
curl -fsSL https://raw.githubusercontent.com/IogaMaster/tyr/refs/heads/main/scripts/install.sh | sh
```

</details>


<details>
<summary>❄️ Nix</summary>

Just add as an input to your flake, and replace the `ODIN_ROOT` env var with the `mkOdinRoot` function.
This will add tyr to the `shared` collection, allowing it to be used like any other `tyr` installation.
```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    tyr.url = "github:iogamaster/tyr";
  };

  outputs = { nixpkgs, tyr, ... }: {
    devShells.x86_64-linux.default =
      let
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      in
      pkgs.mkShell {
        nativeBuildInputs = [ pkgs.odin pkgs.ols ];
        ODIN_ROOT = tyr.lib.mkOdinRoot pkgs;
      };
  };
}
```

</details>

#### Usage:

Take a look at the examples to get a good idea of using it.

##### Dependencies & `tyr.lock`

`tyr.resolve(DEPS)` pins each dependency to a Git commit hash in `tyr.lock` and keeps `.tyr/cache/remote/` synced to those commits.

- Update one dependency: delete its line from `tyr.lock` and run `./build`.
- Update all dependencies: delete `tyr.lock` and run `./build`.
- Pin a specific commit: replace the hash in `tyr.lock` and run `./build`.

## 🔨 TODO

There is still a lot to do:

- [ ] Better CLI handling
- [ ] C library compilation using `zig`
- [ ] Bindings generation helpers (`odin-c-bindgen`)
- [ ] Test runner
- [ ] Incremental build helpers (`needs_rebuild` and caching)
- [ ] Process and file utilities (`cmd`, async execution, `clean`, `watch`)

## ❤️ Contributing

Contributions are whole-heartedly welcome! Please feel free to suggest new features,
implement additional builders, helpers, or generally assist if you'd like. We'd be happy to have you.
There's more information in [CONTRIBUTING.md](CONTRIBUTING.md).

## 📜 License

Licensed under the MIT license ([LICENSE](LICENSE) or <https://opensource.org/licenses/MIT>).
Unless you explicitly state otherwise, any contribution intentionally
submitted for inclusion in this project by you, shall be licensed as above, without any additional terms or conditions.

