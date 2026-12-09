# Modular Emacs configuration

The source is your attached `init.el`, divided into feature modules **without changing its behavior intentionally**. All existing functions, hooks, package settings and bindings were kept. The original is included as `original-init.el.bak` for reference.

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
│   ├── my-projects.el         project.el + Unreal roots and start screen
│   ├── my-treemacs.el         Explorer, icons and Evil integration
│   ├── my-editing.el          Indentation and Tab/Return handling
│   ├── my-treesitter.el       Native Tree-sitter and grammar installer
│   ├── my-lsp.el              Eglot/clangd, xref, code actions
│   ├── my-languages.el        Rust, CMake, lsp-mode
│   ├── my-windows.el          Splits, navigation, Zen toggle
│   ├── my-clipboard.el        System clipboard
│   ├── my-keybindings.el      Shared shortcuts
│   └── my-eaf.el              EAF and commented PDF setup
└── site-lisp/...              Your existing EAF installation, if any
```

## Install on Linux (Arch / Hyprland)

1. **Back up the current config first**, including your `elpa/`, EAF, history and any existing `custom.el`:

   ```bash
   cp -a ~/.emacs.d ~/.emacs.d.backup-$(date +%Y%m%d-%H%M%S)
   ```

2. Extract the archive somewhere. Then copy `init.el` and the `lisp/` folder into `~/.emacs.d/`.

   ```bash
   cp init.el ~/.emacs.d/init.el
   cp -a lisp ~/.emacs.d/
   ```

3. If you **do not already have** a `~/.emacs.d/custom.el`, copy the supplied `custom.el` there. If it exists, keep it and add the original `package-selected-packages` setting only if needed. Do not overwrite it blindly.

4. Restart Emacs, or open it with `emacs --debug-init` to reveal startup errors. Check Evil, Treemacs, completion, clangd and Rust.

This package does **not** include or modify downloaded ELPA packages, existing EAF files, or saved project history. `user-emacs-directory` is used so it works with a nonstandard Emacs config location as well.

## Known issues preserved from the original

- `C-c a`: `my/code-actions` sets it first, but the later `my-keybindings.el` assigns `my/project-add`, which is the effective binding in the original. Evil Normal `g a` remains available for code actions.
- `C-p` is the actual clipboard-paste shortcut. In Evil Normal state `C-v` is still bound to `evil-visual-block`; the nearby original comment that calls it paste is misleading.
- The original source enables Emacs electric indentation, including mode-specific indentation. No formatting/indentation policies were changed during modularization.
- `lsp-mode` remains responsible for Rust and CMake, including their new `-ts-mode` buffers. Eglot remains responsible for C/C++; those LSP systems are still distinct.
- Tree-sitter modes use their own indentation algorithms. We set 4-column indentation and `k&r` for C/C++, but it may differ from the classic `c++-mode` indent on some constructs.
- `package-refresh-contents` still runs if archive content is absent, just like the source. First startup may need network connectivity if the package catalog is missing.

If you'd like to clean these up, modify the relevant module after confirming the modularized config launches.

## New: Native Tree-sitter for C, C++, Rust, CMake

This is **Emacs built-in `treesit`**, not the older MELPA `tree-sitter` plugin.
The new module is `lisp/my-treesitter.el`, loaded before LSP/languages.
Syntax highlighting uses `treesit-font-lock-level` 4.

1. Check support: inside Emacs, `M-: (treesit-available-p) RET` must return `t`.
2. On Arch, install prerequisites if needed: `sudo pacman -S --needed git base-devel`.
3. Install grammars **once** using `M-x my/treesit-install-grammars` (requires network).
4. Restart Emacs or reopen affected source buffers; `M-x normal-mode` also reselects the appropriate mode for the current file.
5. Confirm `M-: major-mode RET` in the source buffer shows `c-ts-mode`, `c++-ts-mode`, `rust-ts-mode` or `cmake-ts-mode`. Check grammar availability with `M-: (treesit-language-available-p 'cpp) RET` for C++.

The built-in parser grammars are installed under the user's Emacs tree-sitter directory. The config checks what grammars are present at startup, and **falls back** to the original modes when missing.

- C/C++ Tree-sitter buffers retain Eglot + clangd with the existing server profiles.
- Rust Tree-sitter buffers retain rust-analyzer via lsp-mode, inlay hints and font-lock refresh.
- CMake Tree-sitter buffers retain lsp-mode, the existing language-server command and 4-column indentation.
- `.inl` files remain associated with C++ and are remapped to Tree-sitter when its grammar is installed.
- The default selection for ambiguous `.h` headers is not changed; this avoids making C headers C++ globally.
- No automatic compilation or network calls are done at startup.
