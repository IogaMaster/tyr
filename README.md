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
    - Uses a lockfile for pinned dependencies
- ⚙️ Simple Build System
    - 🏭 Write build scripts for Odin, in Odin!
    - 🌐 Highly configurable, has enums and bitsets for all compiler options
    - 🔄 Has `watch` functionality
    - 🗑️ Incremental builds (won't rebuild unchanged files)

#### Why?

I was using `zig` as a package manager and build system for odin. Which kind of sucks because you need two languages tooling.
Also the package manager doesn't make working with non `zig` deps simple.

So I built my own, inspired by `odpkg` and `nob.h`, as an all in one tool for building odin code.

##### Why no transitive dependencies?


[gingerBill wrote an article](https://www.gingerbill.org/article/2025/09/08/package-managers-are-evil/) about why package managers and build systems are a bad idea. However, programs sometimes need a few extra steps before compilation can begin (like resource packing or shader compilation for game engines). This usually means writing complicated scripts from the ground up with no language-specific features.

His main point was about *package managers* specifically, and the blind trust developers place in other libraries. [He recommends vendoring](https://odin-lang.org/docs/faq/#how-do-i-manage-my-code-without-a-package-manager), which is a simple and reliable approach. As much as I respect those ideas, sometimes you just want to pull in a package and start programming.

Thus `tyr` was written, with a couple of specific restrictions:
- Don't run arbitrary build scripts.
- Don't automatically pull in sub-dependencies.

This forces users to explicitly list all sub-dependencies—which is less work than vendoring, while avoiding pulling in hundreds of hidden dependencies with no hope of auditing the code.

When someone uses `tyr` in a library, they are expected to list any required sub-dependencies in their installation guide:
```odin
DEPS := []tyr.Dependency {
	//...
	tyr.make_github_dep("mylib", "foobar/mylib", subdir = "mylib"),
	tyr.make_github_dep("subdep1", "safecode/subdep1"), // required by mylib
	tyr.make_github_dep("subdep2", "otherguy/subdep2"), // required by mylib
	tyr.make_github_dep("subdep3", "otherguysalt/subdep3"), // required by subdep2
	//...
}
```

This forces developers to see package bloat explicitly and think twice about whether adding another package is worth it. More importantly, it keeps all source code easy to inspect and audit yourself.

I feel this aligns `tyr` with the Odin spirit while still making development easier. (The dependency management code is also a lot simpler, and I am lazy :p)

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

My bindings packages with a `build.odin` written with `tyr`:
 - [mpack-odin](https://github.com/iogamaster/mpack-odin)
 - [ckdl-odin](https://github.com/iogamaster/ckdl-odin)

##### Dependencies & `tyr.lock`

`tyr.resolve(DEPS)` pins each dependency to a Git commit hash in `tyr.lock` and keeps `.tyr/cache/remote/` synced to those commits.

- Update one dependency: delete its line from `tyr.lock` and run `./build`.
- Update all dependencies: delete `tyr.lock` and run `./build`.
- Pin a specific commit: replace the hash in `tyr.lock` and run `./build`.

<!-- ## 🔨 TODO -->
<!---->
<!-- There is still a lot to do: -->
<!---->
<!-- - [ ] Test runner -->

## ❤️ Contributing

Contributions are whole-heartedly welcome! Please feel free to suggest new features,
implement additional builders, helpers, or generally assist if you'd like. We'd be happy to have you.
There's more information in [CONTRIBUTING.md](CONTRIBUTING.md).

## 📜 License

Licensed under the MIT license ([LICENSE](LICENSE) or <https://opensource.org/licenses/MIT>).
Unless you explicitly state otherwise, any contribution intentionally
submitted for inclusion in this project by you, shall be licensed as above, without any additional terms or conditions.

