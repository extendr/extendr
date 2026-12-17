test_that("rust_eval() returns visible results and invisible statements", {
  skip_on_cran()

  expect_identical(rust_eval("2 + 2"), 4L)
  expect_visible(rust_eval("2 + 2"))

  expect_null(rust_eval("let _ = 2 + 2;"))
  expect_invisible(rust_eval("let _ = 2 + 2;"))
})

test_that("rust_eval_deferred() runs chunks in order of compilation", {
  skip_on_cran()

  values <- seq_len(5)
  handles <- map(values, \(x) rust_eval_deferred(glue::glue("{x}i32")))

  expect_identical(map_int(handles, rlang::exec), values)
})

test_that("rust_eval_deferred() runs chunks in reverse order of compilation", {
  skip_on_cran()

  values <- seq_len(5)
  handles <- map(values, \(x) rust_eval_deferred(glue::glue("{x}i32")))

  expect_identical(map_int(rev(handles), rlang::exec), rev(values))
})

test_that("rust_eval_deferred() runs a chunk only once", {
  skip_on_cran()

  handle <- rust_eval_deferred("5i32 + 6i32")

  expect_identical(handle(), 11L)
  expect_error(handle(), "no longer available for execution")
})

test_that("rust_eval_deferred() cleans up its function and library", {
  skip_on_cran()

  handle <- rust_eval_deferred("42i32")
  fn_name <- attr(handle, "function_name")
  dll_path <- attr(handle, "dll_path")
  is_loaded <- function() {
    any(map_lgl(getLoadedDLLs(), \(dll) dll[["path"]] == dll_path))
  }

  expect_true(exists(fn_name))
  expect_true(is_loaded())

  expect_identical(handle(), 42L)

  expect_false(exists(fn_name))
  expect_false(is_loaded())
})

test_that("rust_eval_deferred() generates unique names for identical code", {
  skip_on_cran()

  handle_1 <- rust_eval_deferred("42f64")
  handle_2 <- rust_eval_deferred("42f64")

  expect_false(
    attr(handle_1, "function_name") == attr(handle_2, "function_name")
  )
  expect_false(attr(handle_1, "dll_path") == attr(handle_2, "dll_path"))
  expect_identical(handle_1(), handle_2())
})
