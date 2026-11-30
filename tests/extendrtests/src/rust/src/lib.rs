use extendr_api::prelude::*;

mod altrep;
mod attributes;
mod conditions;
mod custom_errors;
mod dataframe;
mod errors;
mod externalptr;
mod field_errors;
mod hashmap;
mod hashset;
mod into_list_derive;
mod leak;
mod matrix;
mod memory_leaks;
mod optional_either;
mod optional_faer;
mod optional_ndarray;
mod optional_vctrs;
mod raw_identifiers;
mod submodule;
mod to_unique_character;
mod tuple_conversions;
mod typedsliceargs;

// Return string `"Hello world!"` to R.
#[extendr]
fn hello_world() -> &'static str {
    "Hello world!"
}

// Do nothing.
#[extendr]
fn do_nothing() {}

/// Return a string but invisibly
#[extendr(invisible)]
fn invisible_string() -> &'static str {
    "This should be invisible"
}

// TryFrom: conversions

// Atomic types

// Convert a double scalar to itself
// x a number
#[extendr]
fn double_scalar(x: f64) -> f64 {
    x
}

// Convert an int scalar to itself
// x a number
#[extendr]
fn int_scalar(x: i32) -> i32 {
    x
}

// Convert a bool scalar to itself
// x a number
#[extendr]
fn bool_scalar(x: bool) -> bool {
    x
}

// Convert a string to itself
// x a string
#[extendr]
fn char_scalar(x: String) -> String {
    x
}

// Convert a vector of strings to itself
// x a vector of strings
#[extendr]
fn char_vec(x: Vec<String>) -> Vec<String> {
    x
}

// Convert a numeric vector to itself
// x a numeric vector
#[extendr]
fn double_vec(x: Vec<f64>) -> Vec<f64> {
    x
}

// NA-related tests
#[extendr]
fn try_rfloat_na() -> Rfloat {
    Rfloat::na()
}

#[extendr]
fn try_rint_na() -> Rint {
    Rint::na()
}

#[extendr]
fn check_rfloat_na(x: Rfloat) -> bool {
    x.is_na()
}

#[extendr]
fn check_rint_na(x: Rint) -> bool {
    x.is_na()
}

// Non-atomic types
// TOD
// Atomic types

// Non-atomic types
// TODO

// Vector wrappers
#[extendr]
fn get_doubles_element(x: Doubles, i: i32) -> Rfloat {
    x.elt(i as usize)
}

#[extendr]
fn get_integers_element(x: Integers, i: i32) -> Rint {
    x.elt(i as usize)
}

#[extendr]
fn get_logicals_element(x: Logicals, i: i32) -> Rbool {
    x.elt(i as usize)
}

#[extendr]
fn doubles_square(input: Doubles) -> Doubles {
    let mut result = Doubles::new(input.len());

    for (x, y) in result.iter_mut().zip(input.iter()) {
        *x = y * y;
    }

    result
}

#[extendr]
fn complexes_square(input: Complexes) -> Complexes {
    let mut result = Complexes::new(input.len());

    for (x, y) in result.iter_mut().zip(input.iter()) {
        *x = Rcplx::new((y.re() * y.re()).0, 0.0);
    }

    result
}

#[extendr]
fn integers_square(input: Integers) -> Integers {
    let mut result = Integers::new(input.len());

    for (x, y) in result.iter_mut().zip(input.iter()) {
        *x = y * y;
    }

    result
}

#[extendr]
fn logicals_not(input: Logicals) -> Logicals {
    let mut result = Logicals::new(input.len());

    for (x, y) in result.iter_mut().zip(input.iter()) {
        *x = !y;
    }

    result
}

// Parsing

// Deprecated default syntax
//#[extendr]
//fn check_default_deprecated(#[default = "NULL"] x: Robj) -> bool {
//    x.is_null()
//}

// New default syntax
#[extendr]
fn check_default(#[extendr(default = "NULL")] x: Robj) -> bool {
    x.is_null()
}

// Option arguments default to NULL
#[extendr]
fn check_option_default_int(x: Option<i32>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_default_str(x: Option<&str>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_default_vec(x: Option<Vec<String>>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_strings(x: Option<Strings>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_integers(x: Option<Integers>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_doubles(x: Option<Doubles>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_logicals(x: Option<Logicals>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_complexes(x: Option<Complexes>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_raw(x: Option<Raw>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_list(x: Option<List>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_pairlist(x: Option<Pairlist>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_expressions(x: Option<Expressions>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_language(x: Option<Language>) -> i32 {
    x.map_or(-1, |x| x.len() as i32)
}

#[extendr]
fn check_option_symbol(x: Option<Symbol>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_function(x: Option<Function>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_environment(x: Option<Environment>) -> bool {
    x.is_none()
}

#[extendr]
fn check_option_default_after_required(x: i32, y: Option<i32>) -> i32 {
    x + y.unwrap_or(0)
}

#[extendr]
fn check_option_default_override(#[extendr(default = "1L")] x: Option<i32>) -> bool {
    x.is_none()
}

// Weird behavior of parameter descriptions:
// first passes tests as is, second -- only in backquotes.
/// Test whether `_arg` parameters are treated correctly in R
/// Executes \code{`_x` - `_y`}
/// @rawRd \arguments{\item{_x}{an integer scalar, ignored}\item{`_y`}{an integer scalar, ignored}}
/// @export
#[extendr]
fn special_param_names(_x: i32, _y: i32) -> i32 {
    _x - _y
}

/// Test wrapping of special function name
/// @name f__00__special_function_name
/// @export
#[extendr]
#[allow(non_snake_case)]
fn __00__special_function_name() {}

#[extendr(r_name = "test.rename.rlike", mod_name = "test_rename_mymod")]
fn test_rename() -> i32 {
    1
}

#[extendr]
fn get_default_value(#[extendr(default = "42")] x: i32) -> i32 {
    x
}

#[extendr]
fn add_5_if_not_null(x: Nullable<Rint>) -> Nullable<Rint> {
    x.map(|y| y + 5)
}

// Class for testing
#[derive(Default, Debug)]
#[extendr]
struct MyClass {
    a: i32,
}

/// Class for testing (exported)
/// @examples
/// x <- MyClass$new()
/// x$a()
/// x$set_a(10)
/// x$a()
/// @export
#[extendr]
impl MyClass {
    /// Method for making a new object.
    fn new() -> Self {
        Self { a: 0 }
    }

    /// Method for setting stuff.
    /// @param x a number
    fn set_a(&mut self, x: i32) {
        self.a = x;
    }

    /// Method for getting stuff.
    fn a(&self) -> i32 {
        self.a
    }

    /// Method for getting one's self.
    fn me(&self) -> &Self {
        self
    }

    // https://github.com/extendr/extendr/issues/431
    fn restore_from_robj(robj: Robj) -> Self {
        let res: ExternalPtr<MyClass> = robj.try_into().unwrap();
        Self { a: res.a }
    }

    // https://github.com/extendr/extendr/issues/435
    fn get_default_value(#[extendr(default = "42")] x: i32) -> i32 {
        x
    }
}

// Class for testing special names
#[derive(Default, Debug)]
#[extendr]
struct __MyClass {}

// Class for testing special names
// Unexported because of documentation conflict
#[extendr]
impl __MyClass {
    /// Method for making a new object.
    fn new() -> Self {
        Self {}
    }
    /// Method with special name unsupported by R
    fn __name_test(&self) {}
}

// Class for testing (unexported)
#[derive(Default, Debug)]
#[extendr]
struct MyClassUnexported {
    a: i32,
}

/// Class for testing (unexported)
#[extendr]
impl MyClassUnexported {
    /// Method for making a new object.
    fn new() -> Self {
        Self { a: 22 }
    }

    /// Method for getting stuff.
    fn a(&self) -> i32 {
        self.a
    }
}

// Macro to generate exports
extendr_module! {
    mod extendrtests;
    fn hello_world;
    fn do_nothing;
    fn invisible_string;

    fn double_scalar;
    fn int_scalar;
    fn bool_scalar;
    fn char_scalar;

    fn char_vec;
    fn double_vec;

    fn get_doubles_element;
    fn get_integers_element;
    fn get_logicals_element;

    fn doubles_square;
    fn complexes_square;
    fn integers_square;
    fn logicals_not;

    fn check_default;
    fn check_option_default_int;
    fn check_option_default_str;
    fn check_option_default_vec;
    fn check_option_strings;
    fn check_option_integers;
    fn check_option_doubles;
    fn check_option_logicals;
    fn check_option_complexes;
    fn check_option_raw;
    fn check_option_list;
    fn check_option_pairlist;
    fn check_option_expressions;
    fn check_option_language;
    fn check_option_symbol;
    fn check_option_function;
    fn check_option_environment;
    fn check_option_default_after_required;
    fn check_option_default_override;

    fn try_rfloat_na;
    fn try_rint_na;

    fn check_rfloat_na;
    fn check_rint_na;

    fn special_param_names;
    fn __00__special_function_name;

    // Note that this uses an alternative name.
    fn test_rename_mymod;

    fn get_default_value;

    fn add_5_if_not_null;

    impl MyClass;
    impl __MyClass;
    impl MyClassUnexported;

    use altrep;
    use attributes;
    use dataframe;
    use errors;
    use hashmap;
    use hashset;
    use into_list_derive;
    use memory_leaks;
    use optional_either;
    use optional_vctrs;
    use optional_ndarray;
    use optional_faer;
    use raw_identifiers;
    use submodule;
    use tuple_conversions;
    use typedsliceargs;
    use externalptr;
    use matrix;
    use to_unique_character;
    use custom_errors;
    use leak;
    use conditions;
    use field_errors;
}
