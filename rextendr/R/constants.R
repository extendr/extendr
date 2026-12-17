# Minimum supported Rust version for generated packages
MSRV <- "1.65.0"

# Minimum R version for generated packages
R_MIN <- "4.2"

# Default Rust edition for generated crates
RUST_EDITION <- "2021"

# SystemRequirements template for generated packages
SYSREQ <- "Cargo (Rust's package manager), rustc >= {msrv}, xz"

# Environment variables set when R runs inside VS Code or Positron
IDE_ENVVARS <- c(
  "VSCODE_PID",
  "VSCODE_CWD",
  "VSCODE_IPC_HOOK_CLI",
  "POSITRON",
  "POSITRON_LONG_VERSION",
  "POSITRON_MODE",
  "POSITRON_VERSION"
)

# Optional extendr-api features supported by rust_source()
EXTENDR_FEATURES <- c("ndarray", "faer", "serde", "either", "num-complex")

# Options accepted by the #[extendr] macro in rust_source()
EXTENDR_FN_OPTIONS <- c("r_name", "mod_name", "use_rng", "invisible")
