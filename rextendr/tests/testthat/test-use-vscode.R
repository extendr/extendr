test_that("use_vscode() creates .vscode/settings.json", {
  local_package("testpkg")

  use_vscode(quiet = TRUE, overwrite = TRUE)
  settings <- jsonlite::read_json(file.path(".vscode", "settings.json"))

  expect_true(dir.exists(".vscode"))
  expect_identical(
    settings[["rust-analyzer.linkedProjects"]],
    list("${workspaceFolder}/src/rust/Cargo.toml")
  )
})

test_that("use_vscode() does not duplicate entries when updating", {
  local_package("testpkg")

  use_vscode(quiet = TRUE, overwrite = TRUE)
  use_vscode(quiet = TRUE, overwrite = FALSE)
  settings <- jsonlite::read_json(file.path(".vscode", "settings.json"))

  expect_length(settings[["rust-analyzer.linkedProjects"]], 1)
})

test_that("use_vscode() keeps existing settings when overwrite = FALSE", {
  local_package("testpkg")
  dir.create(".vscode")
  settings_path <- file.path(".vscode", "settings.json")
  jsonlite::write_json(list(foo = "bar"), settings_path, auto_unbox = TRUE)

  use_vscode(quiet = TRUE, overwrite = FALSE)
  settings <- jsonlite::read_json(settings_path)

  expect_identical(settings[["foo"]], "bar")
  expect_identical(
    settings[["rust-analyzer.linkedProjects"]],
    list("${workspaceFolder}/src/rust/Cargo.toml")
  )
})

test_that("use_vscode() replaces existing settings when overwrite = TRUE", {
  local_package("testpkg")
  dir.create(".vscode")
  settings_path <- file.path(".vscode", "settings.json")
  jsonlite::write_json(list(foo = "bar"), settings_path, auto_unbox = TRUE)

  use_vscode(quiet = TRUE, overwrite = TRUE)
  settings <- jsonlite::read_json(settings_path)

  expect_null(settings[["foo"]])
  expect_identical(
    settings[["rust-analyzer.linkedProjects"]],
    list("${workspaceFolder}/src/rust/Cargo.toml")
  )
})
