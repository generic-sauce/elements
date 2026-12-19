{
  description = "Elements - a competitive 1 vs 1 arena game";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        lib = pkgs.lib;

        # needed at build time (linked by -sys crates)
        buildLibs = with pkgs; [
          openssl
          alsa-lib
          udev
          libx11
        ];

        # loaded at runtime via dlopen (graphics, windowing)
        runtimeLibs = with pkgs; [
          vulkan-loader
          libGL
          libxkbcommon
          wayland
          libxcursor
          libxrandr
          libxi
        ];

        elements = pkgs.rustPlatform.buildRustPackage {
          pname = "elements";
          version = "0.1.0";
          src = ./.;
          cargoLock.lockFile = ./Cargo.lock;

          cargoBuildFlags = [ "--package" "native_client" ];
          doCheck = false;

          nativeBuildInputs = with pkgs; [ pkg-config glslang ];
          buildInputs = buildLibs;

          # The game finds its resources relative to the binary
          # (<binary>/../../../res), so mirror the target/release layout.
          postInstall = ''
            share=$out/share/elements
            mkdir -p $share/target/release
            mv $out/bin/native_client $share/target/release/native_client
            cp -r res $share/res

            cat > $out/bin/elements <<EOF
            #!${pkgs.runtimeShell}
            export LD_LIBRARY_PATH="${lib.makeLibraryPath (buildLibs ++ runtimeLibs)}\''${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
            # winit 0.26 crashes on modern wayland compositors, use X11 (XWayland)
            export WINIT_UNIX_BACKEND=x11
            exec $share/target/release/native_client "\$@"
            EOF
            chmod +x $out/bin/elements
          '';

          meta.mainProgram = "elements";
        };
      in
      {
        packages.default = elements;
        packages.elements = elements;

        apps.default = flake-utils.lib.mkApp { drv = elements; };

        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            cargo
            rustc
            rustfmt
            clippy
            rust-analyzer
            pkg-config
            glslang
          ] ++ buildLibs;

          LD_LIBRARY_PATH = lib.makeLibraryPath (buildLibs ++ runtimeLibs);
          WINIT_UNIX_BACKEND = "x11";
          RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
        };
      });
}
