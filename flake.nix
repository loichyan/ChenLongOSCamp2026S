{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      rust-overlay,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ rust-overlay.overlays.default ];
        };
        inherit (pkgs)
          stdenv
          mkShellNoCC
          fetchCrate
          fetchurl
          rust-bin
          makeRustPlatform
          ;

        # Rust toolchain for development
        rust-dev = (rust-bin.fromRustupToolchainFile ./rust-toolchain.toml).override {
          targets = [ "riscv64gc-unknown-none-elf" ];
        };
        rust-dev-with-rust-analyzer = rust-dev.override (prev: {
          extensions = prev.extensions ++ [
            "rust-src"
            "rust-analyzer"
          ];
        });
        rustDevPlatform = makeRustPlatform {
          cargo = rust-dev;
          rustc = rust-dev;
        };

        riscv64-linux-musl-cross = stdenv.mkDerivation {
          pname = "riscv64-linux-musl-cross";
          version = "11.2.1";
          src = fetchurl {
            url = "https://musl.cc/riscv64-linux-musl-cross.tgz";
            hash = "sha256-2wvEE71Kk/IBLMdLm6DErynYvBi4jpxhmYc4zLkYYEs=";
          };
          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          sourceRoot = "riscv64-linux-musl-cross";
          installPhase = ''
            runHook preInstall
            cp -r . $out
            runHook postInstall
          '';
        };
        axconfig-gen = rustDevPlatform.buildRustPackage (finalAttrs: {
          pname = "axconfig-gen";
          version = "0.2.1";

          src = fetchCrate {
            inherit (finalAttrs) pname version;
            hash = "sha256-ZqP59NRpDQRyqtaIRRBRWDWH822AVjFXzBvGZbOISUM=";
          };
          doCheck = false;

          cargoDepsName = finalAttrs.pname;
          cargoHash = "sha256-7x0SHz40s2p0qI5MOq3bDnaD29oil/2zHZ4VC9Arp/k=";
        });
        cargo-axplat = rustDevPlatform.buildRustPackage (finalAttrs: {
          pname = "cargo-axplat";
          version = "0.3.0";

          src = fetchCrate {
            inherit (finalAttrs) pname version;
            hash = "sha256-Qn1pHD64yJm/sPtCDF3cP6MEk3XzTl7NAbXWeXXFZKw=";
          };
          doCheck = false;

          cargoDepsName = finalAttrs.pname;
          cargoHash = "sha256-nSF7UMAWSgndC/hIRO2LTT4JD6ZbhykpD1hmviELBp4=";
        });
      in
      {
        packages.axconfig-gen = axconfig-gen;
        packages.cargo-axplat = cargo-axplat;
        packages.riscv64-linux-musl-cross = riscv64-linux-musl-cross;

        devShells.default = mkShellNoCC {
          packages = with pkgs; [
            axconfig-gen
            cargo-binutils
            cargo-axplat
            picocom
            qemu
            riscv64-linux-musl-cross
            rust-dev-with-rust-analyzer
            tinyxxd
          ];
          shellHook = ''
            # Let makefiles choose rust-{objcopy,objdump}
            unset OBJCOPY
            unset OBJDUMP
            export LIBCLANG_PATH="${pkgs.libclang.lib}/lib"
          '';
        };
      }
    );
}
