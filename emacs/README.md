# Modular Emacs configuration

Modular Emacs setup for C and C++ on Ubuntu and Arch. Eglot and clangd handle
the generic workflow. STM32 and Unreal support are opt-in for the current
project and are reset when Emacs exits.

## Layout

```text
~/.emacs.d/
├── init.el                    Entry point, package bootstrapping, module loading
├── custom.el                  Customize-managed settings (moved out of init.el)
├── lisp/
│   ├── my-core.el             Core editor behavior
│   ├── my-ui.el               Font, transparency, modeline / visual tweaks
│   ├── my-theme.el            Cyberdream palette and Treemacs faces
│   ├── my-evil.el             Evil and comment shortcuts
│   ├── my-completion.el       Corfu/Cape/Vertico/Consult
│   ├── my-debug.el            Dape debugger
│   ├── my-cmake-debug.el      CMake build and debug workflow
│   ├── my-projects.el         project.el and start screen
│   ├── my-treemacs.el         Explorer, icons and Evil integration
│   ├── my-editing.el          Indentation and Tab/Return handling
│   ├── my-treesitter.el       Native Tree-sitter and grammar installer
│   ├── my-lsp.el              Eglot/clangd, xref, code actions
│   ├── my-stm32.el            Optional STM32 project support
│   ├── my-unreal.el           Optional Unreal Engine project support
│   ├── my-languages.el        Rust, CMake, lsp-mode
│   ├── my-windows.el          Splits, navigation, Zen toggle
│   ├── my-clipboard.el        System clipboard
│   ├── my-keybindings.el      Shared shortcuts
│   ├── my-search.el           Persistent Deadgrep panel
│   └── my-eaf.el              EAF and commented PDF setup
└── site-lisp/...              Your existing EAF installation, if any
```

## Linux requirements

On Ubuntu 24.04, use Emacs 29.3 from `emacs` or `emacs-nox`. The C/C++ workflow
uses `clangd`, `git`, `ripgrep`, `build-essential`, and `cmake`. Install
`ninja-build` if your project uses Ninja. On Arch, use the equivalent packages
(`clang` supplies clangd and `base-devel` supplies the build tools).

Keep your existing `custom.el` and copy `init.el`, `early-init.el`, and `lisp/`
into your Emacs configuration directory. First startup may fetch Emacs
packages from GNU ELPA and MELPA. On Emacs 29, let the package manager install
the required `compat` and `jsonrpc` dependencies. ELPA packages and native
compilation caches copied from a newer Emacs should be reinstalled or rebuilt
for the older Emacs.

Optional tools include `gdb` for Dape, `kitty` for the existing interactive CMake
debug terminal, `python3` for Treemacs features and EAF, and `wl-clipboard` or
`xclip` for clipboard access in terminal Emacs. Install CMake's language server
separately if wanted. Run `M-x my/cmake-install-integration` once if you want
the existing automatic CMake build/debug commands and the package is missing.

## Enable a project profile

- **STM32:** `M-x my/stm32-enable`, `my/stm32-disable`, or `my/stm32-toggle`.
  Visit your project first. For a non-Git directory without a known project
  root, Emacs asks you to choose it.
- **Unreal:** `M-x my/unreal-enable`, `my/unreal-disable`, or `my/unreal-toggle`.
  Enable from a project buffer, including an unregistered project with a
  `.uproject` file. This restores the Unreal clangd arguments, project discovery,
  CMake routing, and generated-directory search exclusions for that project.
  The old clangd profile commands remain aliases. Previously saved profile
  roots have no effect.

Use the commands again after restarting Emacs. Changing a profile shuts down
affected C/C++ Eglot servers and queues a fresh connection when the buffers are
next used. Each module is independent of the other.

### STM32 compiler, build and debugger

- Put `arm-none-eabi-gcc` and `arm-none-eabi-g++` on Emacs's PATH. Ubuntu's
  `gcc-arm-none-eabi` package provides the compilers. Depending on the project,
  the toolchain's C and C++ libraries may also be needed, such as
  `libnewlib-arm-none-eabi` or the ARM libstdc++ packages. To use another
  toolchain, set `my/stm32-c-compiler` and `my/stm32-c++-compiler` to trusted
  absolute executable paths before enabling. Re-run enable to refresh the
  allowlist after changing paths.
- Provide `compile_commands.json` from the existing build. Use compiler paths
  in the database that match the configured executables. For an out-of-tree
  database such as `build/compile_commands.json`, use a root-level symlink or
  set `CompileFlags: {CompilationDatabase: build}` in your local `.clangd`.
  clangd reads the project's flags and queries only the configured driver paths
  for cross-toolchain headers. The build owns processor flags, defines and
  HAL/CMSIS includes.
- Run `M-x my/stm32-build` to use normal Emacs compilation at the project
  root. Enter your existing `make` or `cmake --build build` command. This
  workflow uses your existing build files.
- Start your GDB server separately. Configure `my/stm32-debugger`,
  `my/stm32-elf`, `my/stm32-gdb-host` and `my/stm32-gdb-port`, then run
  `M-x my/stm32-debug`. The command prompts for an ELF if unset and defaults to
  `localhost:3333`. Ubuntu's `gdb-multiarch` is the packaged ARM option.
  GDB needs its DAP interpreter and remote attach support. With a compatible
  cross-GDB that lacks DAP, use Emacs `M-x gud-gdb` and
  `target remote HOST:PORT` in the GDB console.

## Compatibility notes

- `C-c a`: `my/code-actions` sets it first, but the later `my-keybindings.el` assigns `my/project-add`, which is the effective binding in the original. Evil Normal `g a` remains available for code actions.
- `C-p` is the actual clipboard-paste shortcut. In Evil Normal state `C-v` is still bound to `evil-visual-block`; the nearby original comment that calls it paste is misleading.
- The original source enables Emacs electric indentation, including mode-specific indentation. No formatting/indentation policies were changed during modularization.
- `lsp-mode` remains responsible for Rust and CMake, including their new `-ts-mode` buffers. Eglot remains responsible for C/C++; those LSP systems are still distinct.
- Tree-sitter modes use their own indentation algorithms. We set 4-column indentation and `k&r` for C/C++, but it may differ from the classic `c++-mode` indent on some constructs.
- `package-refresh-contents` runs if the package catalog is missing.
- Emacs 29’s bundled Eglot may offer less breadcrumb scope detail than newer
  Eglot versions. C/C++ completion and navigation use the installed Eglot API.
- Native compilation is disabled if GCC is unavailable. Keep the package
  dependency versions compatible with your installed Emacs.

## New: Native Tree-sitter for C, C++, Rust, CMake

This is **Emacs built-in `treesit`**, not the older MELPA `tree-sitter` plugin.
The new module is `lisp/my-treesitter.el`, loaded before LSP/languages.
Syntax highlighting uses `treesit-font-lock-level` 4.

1. Check support: inside Emacs, `M-: (treesit-available-p) RET` must return `t`.
2. Install Git and a C compiler if needed. Use grammars built for the
   Tree-sitter ABI supported by this Emacs, especially on Ubuntu 24.04.
3. Install grammars **once** using `M-x my/treesit-install-grammars` (requires network).
4. Restart Emacs or reopen affected source buffers; `M-x normal-mode` also reselects the appropriate mode for the current file.
5. Confirm `M-: major-mode RET` in the source buffer shows `c-ts-mode`, `c++-ts-mode`, `rust-ts-mode` or `cmake-ts-mode`. Check grammar availability with `M-: (treesit-language-available-p 'cpp) RET` for C++.

The built-in parser grammars are installed under the user's Emacs tree-sitter directory. The config checks what grammars are present at startup, and **falls back** to the original modes when missing.

- C/C++ Tree-sitter buffers retain Eglot + clangd with the existing server profiles.
- Rust Tree-sitter buffers retain rust-analyzer via lsp-mode, inlay hints and font-lock refresh.
- CMake Tree-sitter buffers retain lsp-mode, the existing language-server command and 4-column indentation.
- `.inl` files remain associated with C++ and are remapped to Tree-sitter when its grammar is installed.
- The default selection for ambiguous `.h` headers is not changed; this avoids making C headers C++ globally.
- Grammar installation is manual.
