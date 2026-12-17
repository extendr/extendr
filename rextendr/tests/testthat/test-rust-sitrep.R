# try_exec_cmd ----------------------------------------------------------------
test_that("try_exec_cmd() returns NA when the command is not available", {
  expect_identical(try_exec_cmd("invalidcmdname"), NA_character_)
})

test_that("try_exec_cmd() returns stdout when the command is available", {
  rscript <- file.path(R.home("bin"), "Rscript")
  expect_identical(try_exec_cmd(rscript, c("-e", "cat('hello')")), "hello")
})

# rust_sitrep -----------------------------------------------------------------
test_that("rust_sitrep() reports missing cargo and rustup", {
  local_mocked_bindings(try_exec_cmd = function(...) NA_character_)

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "Cannot determine host, toolchain, and targets")
  expect_match(msg, "is required to build")
  expect_match(msg, "https://rustup.rs/", fixed = TRUE)
})

test_that("rust_sitrep() reports missing rustup when cargo is found", {
  local_mocked_bindings(try_exec_cmd = function(cmd, ...) {
    if (cmd == "cargo") "cargo 1.0.0 (0000000 0000-00-00)" else NA_character_
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "1.0.0 (0000000 0000-00-00)", fixed = TRUE)
  expect_match(msg, "Cannot determine host, toolchain, and targets")
  expect_no_match(msg, "is required to build")
})

test_that("rust_sitrep() reports a missing toolchain", {
  local_mocked_bindings(try_exec_cmd = function(cmd, args) {
    if (cmd == "cargo") {
      "cargo 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "--version")) {
      "rustup 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "show")) {
      "Default host: arch-pc-os-tool"
    } else if (identical(args, c("toolchain", "list"))) {
      character(0)
    } else {
      NA_character_
    }
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "host: arch-pc-os-tool")
  expect_match(msg, "stable-arch-pc-os-tool is required to be installed")
})

test_that("rust_sitrep() reports a toolchain that does not match the host", {
  local_mocked_bindings(try_exec_cmd = function(cmd, args) {
    if (cmd == "cargo") {
      "cargo 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "--version")) {
      "rustup 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "show")) {
      "Default host: arch-pc-os-tool"
    } else if (identical(args, c("toolchain", "list"))) {
      "not-a-valid-toolchain"
    } else {
      NA_character_
    }
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "not-a-valid-toolchain")
  expect_match(msg, "stable-arch-pc-os-tool is required to be installed")
})

test_that("rust_sitrep() suggests a default toolchain matching the host", {
  local_mocked_bindings(try_exec_cmd = function(cmd, args) {
    if (cmd == "cargo") {
      "cargo 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "--version")) {
      "rustup 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "show")) {
      "Default host: arch-pc-os-tool"
    } else if (identical(args, c("toolchain", "list"))) {
      c("not-a-valid-toolchain (default)", "stable-arch-pc-os-tool")
    } else {
      NA_character_
    }
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "should be default: stable-arch-pc-os-tool")
  expect_match(msg, "rustup default stable-arch-pc-os-tool", fixed = TRUE)
})

test_that("rust_sitrep() detects the host when no default toolchain is set", {
  local_mocked_bindings(try_exec_cmd = function(cmd, args) {
    if (cmd == "cargo") {
      NA_character_
    } else if (identical(args, "--version")) {
      "rustup 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "show")) {
      "Default host: arch-pc-os-tool"
    } else if (identical(args, c("toolchain", "list"))) {
      "stable-arch-pc-os-tool"
    } else {
      NA_character_
    }
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "host: arch-pc-os-tool")
  expect_match(msg, "should be default: stable-arch-pc-os-tool")
  expect_match(msg, "is required to build")
})

test_that("rust_sitrep() reports a missing target", {
  local_mocked_bindings(try_exec_cmd = function(cmd, args) {
    if (cmd == "cargo") {
      "cargo 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "--version")) {
      "rustup 1.0.0 (0000000 0000-00-00)"
    } else if (identical(args, "show")) {
      "Default host: x86_64-pc-linux-gnu"
    } else if (identical(args, c("toolchain", "list"))) {
      "stable-x86_64-pc-linux-gnu (default)"
    } else if (identical(args, c("target", "list", "--installed"))) {
      "wasm32-unknown-emscripten"
    } else {
      NA_character_
    }
  })

  msg <- conditionMessage(expect_message(rust_sitrep()))

  expect_match(msg, "Target x86_64-pc-linux-gnu is required")
})
