use super::*;
// NOTE all of these symbol constants should be in their own module
use extendr_ffi::{
    R_BaseSymbol, R_BraceSymbol, R_Bracket2Symbol, R_BracketSymbol, R_ClassSymbol, R_DeviceSymbol,
    R_DimNamesSymbol, R_DimSymbol, R_DollarSymbol, R_DotsSymbol, R_DoubleColonSymbol,
    R_LastvalueSymbol, R_LevelsSymbol, R_MissingArg, R_ModeSymbol, R_NaRmSymbol, R_NameSymbol,
    R_NamesSymbol, R_NamespaceEnvSymbol, R_PackageSymbol, R_PreviousSymbol, R_QuoteSymbol,
    R_RowNamesSymbol, R_SeedsSymbol, R_SortListSymbol, R_SourceSymbol, R_SpecSymbol,
    R_TripleColonSymbol, R_TspSymbol, R_dot_Generic, R_dot_Method, R_dot_defined,
    R_dot_packageName, R_dot_target, PRINTNAME, TYPEOF,
};
/// Wrapper for creating symbol objects.
///
/// ```
/// use extendr_api::prelude::*;
/// test! {
///     let chr = r!(Symbol::from_string("xyz"));
///     assert_eq!(Symbol::try_from(&chr).unwrap().as_str(), "xyz");
/// }
/// ```
///
#[derive(PartialEq, Clone)]
pub struct Symbol {
    pub(crate) robj: Robj,
}

impl Symbol {
    /// Make a symbol object from a string.
    ///
    /// ```
    /// use extendr_api::prelude::*;
    /// test! {
    ///     let chr = r!(Symbol::from_string("xyz"));
    ///     assert_eq!(chr, sym!(xyz));
    /// }
    /// ```
    pub fn from_string<S: AsRef<str>>(val: S) -> Self {
        let val = val.as_ref();
        Symbol {
            robj: unsafe { Robj::from_sexp(make_symbol(val)) },
        }
    }

    // Internal conversion for constant symbols.
    pub(crate) fn from_sexp(sexp: SEXP) -> Symbol {
        unsafe {
            assert!(TYPEOF(sexp) == SEXPTYPE::SYMSXP);
        }
        Symbol {
            robj: unsafe { Robj::from_sexp(sexp) },
        }
    }

    /// Get the string from a symbol object.
    /// ```
    /// use extendr_api::prelude::*;
    /// test! {
    ///     assert_eq!(Symbol::try_from(sym!(xyz)).unwrap().as_str(), "xyz");
    /// }
    /// ```
    pub fn as_str(&self) -> &str {
        unsafe {
            let sexp = self.robj.get();
            let printname = PRINTNAME(sexp);
            rstr::charsxp_to_str(printname).unwrap()
        }
    }
}

impl From<&str> for Symbol {
    /// Convert a string to a symbol.
    fn from(name: &str) -> Self {
        Symbol::from_string(name)
    }
}

impl Symbol {
    /// Missing argument marker
    pub fn missing_arg() -> Symbol {
        unsafe { Symbol::from_sexp(R_MissingArg) }
    }

    /// "base"
    pub fn base() -> Symbol {
        unsafe { Symbol::from_sexp(R_BaseSymbol) }
    }

    /// "{"
    pub fn brace() -> Symbol {
        unsafe { Symbol::from_sexp(R_BraceSymbol) }
    }

    /// "[["
    pub fn bracket_2() -> Symbol {
        unsafe { Symbol::from_sexp(R_Bracket2Symbol) }
    }

    /// "["
    pub fn bracket() -> Symbol {
        unsafe { Symbol::from_sexp(R_BracketSymbol) }
    }

    /// "class"
    pub fn class() -> Symbol {
        unsafe { Symbol::from_sexp(R_ClassSymbol) }
    }

    /// ".Device"
    pub fn device() -> Symbol {
        unsafe { Symbol::from_sexp(R_DeviceSymbol) }
    }

    /// "dimnames"
    pub fn dimnames() -> Symbol {
        unsafe { Symbol::from_sexp(R_DimNamesSymbol) }
    }

    /// "dim"
    pub fn dim() -> Symbol {
        unsafe { Symbol::from_sexp(R_DimSymbol) }
    }

    /// "$"
    pub fn dollar() -> Symbol {
        unsafe { Symbol::from_sexp(R_DollarSymbol) }
    }

    /// "..."
    pub fn dots() -> Symbol {
        unsafe { Symbol::from_sexp(R_DotsSymbol) }
    }

    /// "::"
    pub fn double_colon() -> Symbol {
        unsafe { Symbol::from_sexp(R_DoubleColonSymbol) }
    }

    /// ".Last.value"
    pub fn lastvalue() -> Symbol {
        unsafe { Symbol::from_sexp(R_LastvalueSymbol) }
    }

    /// "levels"
    pub fn levels() -> Symbol {
        unsafe { Symbol::from_sexp(R_LevelsSymbol) }
    }

    /// "mode"
    pub fn mode() -> Symbol {
        unsafe { Symbol::from_sexp(R_ModeSymbol) }
    }

    /// "na.rm"
    pub fn na_rm() -> Symbol {
        unsafe { Symbol::from_sexp(R_NaRmSymbol) }
    }

    /// "name"
    pub fn name() -> Symbol {
        unsafe { Symbol::from_sexp(R_NameSymbol) }
    }

    /// "names"
    pub fn names() -> Symbol {
        unsafe { Symbol::from_sexp(R_NamesSymbol) }
    }

    /// ".__NAMESPACE__."
    pub fn namespace_env() -> Symbol {
        unsafe { Symbol::from_sexp(R_NamespaceEnvSymbol) }
    }

    /// "package"
    pub fn package() -> Symbol {
        unsafe { Symbol::from_sexp(R_PackageSymbol) }
    }

    /// "previous"
    pub fn previous() -> Symbol {
        unsafe { Symbol::from_sexp(R_PreviousSymbol) }
    }

    /// "quote"
    pub fn quote() -> Symbol {
        unsafe { Symbol::from_sexp(R_QuoteSymbol) }
    }

    /// "row.names"
    pub fn row_names() -> Symbol {
        unsafe { Symbol::from_sexp(R_RowNamesSymbol) }
    }

    /// ".Random.seed"
    pub fn seeds() -> Symbol {
        unsafe { Symbol::from_sexp(R_SeedsSymbol) }
    }

    /// "sort.list"
    pub fn sort_list() -> Symbol {
        unsafe { Symbol::from_sexp(R_SortListSymbol) }
    }

    /// "source"
    pub fn source() -> Symbol {
        unsafe { Symbol::from_sexp(R_SourceSymbol) }
    }

    /// "spec"
    pub fn spec() -> Symbol {
        unsafe { Symbol::from_sexp(R_SpecSymbol) }
    }

    /// "tsp"
    pub fn tsp() -> Symbol {
        unsafe { Symbol::from_sexp(R_TspSymbol) }
    }

    /// ":::"
    pub fn triple_colon() -> Symbol {
        unsafe { Symbol::from_sexp(R_TripleColonSymbol) }
    }

    /// ".defined"
    pub fn dot_defined() -> Symbol {
        unsafe { Symbol::from_sexp(R_dot_defined) }
    }

    /// ".Method"
    pub fn dot_method() -> Symbol {
        unsafe { Symbol::from_sexp(R_dot_Method) }
    }

    /// ".packageName"
    pub fn dot_package_name() -> Symbol {
        unsafe { Symbol::from_sexp(R_dot_packageName) }
    }

    /// ".target"
    pub fn dot_target() -> Symbol {
        unsafe { Symbol::from_sexp(R_dot_target) }
    }

    /// ".Generic"
    pub fn dot_generic() -> Symbol {
        unsafe { Symbol::from_sexp(R_dot_Generic) }
    }
}

/// Missing argument marker
#[deprecated(since = "0.10.0", note = "Use `Symbol::missing_arg()` instead")]
pub fn missing_arg() -> Symbol {
    Symbol::missing_arg()
}

/// "base"
#[deprecated(since = "0.10.0", note = "Use `Symbol::base()` instead")]
pub fn base_symbol() -> Symbol {
    Symbol::base()
}

/// "{"
#[deprecated(since = "0.10.0", note = "Use `Symbol::brace()` instead")]
pub fn brace_symbol() -> Symbol {
    Symbol::brace()
}

/// "[["
#[deprecated(since = "0.10.0", note = "Use `Symbol::bracket_2()` instead")]
pub fn bracket_2_symbol() -> Symbol {
    Symbol::bracket_2()
}

/// "["
#[deprecated(since = "0.10.0", note = "Use `Symbol::bracket()` instead")]
pub fn bracket_symbol() -> Symbol {
    Symbol::bracket()
}

/// "class"
#[deprecated(since = "0.10.0", note = "Use `Symbol::class()` instead")]
pub fn class_symbol() -> Symbol {
    Symbol::class()
}

/// ".Device"
#[deprecated(since = "0.10.0", note = "Use `Symbol::device()` instead")]
pub fn device_symbol() -> Symbol {
    Symbol::device()
}

/// "dimnames"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dimnames()` instead")]
pub fn dimnames_symbol() -> Symbol {
    Symbol::dimnames()
}

/// "dim"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dim()` instead")]
pub fn dim_symbol() -> Symbol {
    Symbol::dim()
}

/// "$"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dollar()` instead")]
pub fn dollar_symbol() -> Symbol {
    Symbol::dollar()
}

/// "..."
#[deprecated(since = "0.10.0", note = "Use `Symbol::dots()` instead")]
pub fn dots_symbol() -> Symbol {
    Symbol::dots()
}

/// "::"
#[deprecated(since = "0.10.0", note = "Use `Symbol::double_colon()` instead")]
pub fn double_colon_symbol() -> Symbol {
    Symbol::double_colon()
}

/// ".Last.value"
#[deprecated(since = "0.10.0", note = "Use `Symbol::lastvalue()` instead")]
pub fn lastvalue_symbol() -> Symbol {
    Symbol::lastvalue()
}

/// "levels"
#[deprecated(since = "0.10.0", note = "Use `Symbol::levels()` instead")]
pub fn levels_symbol() -> Symbol {
    Symbol::levels()
}

/// "mode"
#[deprecated(since = "0.10.0", note = "Use `Symbol::mode()` instead")]
pub fn mode_symbol() -> Symbol {
    Symbol::mode()
}

/// "na.rm"
#[deprecated(since = "0.10.0", note = "Use `Symbol::na_rm()` instead")]
pub fn na_rm_symbol() -> Symbol {
    Symbol::na_rm()
}

/// "name"
#[deprecated(since = "0.10.0", note = "Use `Symbol::name()` instead")]
pub fn name_symbol() -> Symbol {
    Symbol::name()
}

/// "names"
#[deprecated(since = "0.10.0", note = "Use `Symbol::names()` instead")]
pub fn names_symbol() -> Symbol {
    Symbol::names()
}

/// ".__NAMESPACE__."
#[deprecated(since = "0.10.0", note = "Use `Symbol::namespace_env()` instead")]
pub fn namespace_env_symbol() -> Symbol {
    Symbol::namespace_env()
}

/// "package"
#[deprecated(since = "0.10.0", note = "Use `Symbol::package()` instead")]
pub fn package_symbol() -> Symbol {
    Symbol::package()
}

/// "previous"
#[deprecated(since = "0.10.0", note = "Use `Symbol::previous()` instead")]
pub fn previous_symbol() -> Symbol {
    Symbol::previous()
}

/// "quote"
#[deprecated(since = "0.10.0", note = "Use `Symbol::quote()` instead")]
pub fn quote_symbol() -> Symbol {
    Symbol::quote()
}

/// "row.names"
#[deprecated(since = "0.10.0", note = "Use `Symbol::row_names()` instead")]
pub fn row_names_symbol() -> Symbol {
    Symbol::row_names()
}

/// ".Random.seed"
#[deprecated(since = "0.10.0", note = "Use `Symbol::seeds()` instead")]
pub fn seeds_symbol() -> Symbol {
    Symbol::seeds()
}

/// "sort.list"
#[deprecated(since = "0.10.0", note = "Use `Symbol::sort_list()` instead")]
pub fn sort_list_symbol() -> Symbol {
    Symbol::sort_list()
}

/// "source"
#[deprecated(since = "0.10.0", note = "Use `Symbol::source()` instead")]
pub fn source_symbol() -> Symbol {
    Symbol::source()
}

/// "spec"
#[deprecated(since = "0.10.0", note = "Use `Symbol::spec()` instead")]
pub fn spec_symbol() -> Symbol {
    Symbol::spec()
}

/// "tsp"
#[deprecated(since = "0.10.0", note = "Use `Symbol::tsp()` instead")]
pub fn tsp_symbol() -> Symbol {
    Symbol::tsp()
}

/// ":::"
#[deprecated(since = "0.10.0", note = "Use `Symbol::triple_colon()` instead")]
pub fn triple_colon_symbol() -> Symbol {
    Symbol::triple_colon()
}

/// ".defined"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dot_defined()` instead")]
pub fn dot_defined() -> Symbol {
    Symbol::dot_defined()
}

/// ".Method"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dot_method()` instead")]
pub fn dot_method() -> Symbol {
    Symbol::dot_method()
}

/// ".packageName"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dot_package_name()` instead")]
pub fn dot_package_name() -> Symbol {
    Symbol::dot_package_name()
}

/// ".target"
#[deprecated(since = "0.10.0", note = "Use `Symbol::dot_target()` instead")]
pub fn dot_target() -> Symbol {
    Symbol::dot_target()
}

#[cfg(test)]
mod test {
    use super::*;

    #[test]
    fn test_constant_symbol_names() {
        test! {
            assert_eq!(Symbol::base().as_str(), "base");
            assert_eq!(Symbol::brace().as_str(), "{");
            assert_eq!(Symbol::bracket_2().as_str(), "[[");
            assert_eq!(Symbol::bracket().as_str(), "[");
            assert_eq!(Symbol::class().as_str(), "class");
            assert_eq!(Symbol::device().as_str(), ".Device");
            assert_eq!(Symbol::dimnames().as_str(), "dimnames");
            assert_eq!(Symbol::dim().as_str(), "dim");
            assert_eq!(Symbol::dollar().as_str(), "$");
            assert_eq!(Symbol::dots().as_str(), "...");
            assert_eq!(Symbol::double_colon().as_str(), "::");
            assert_eq!(Symbol::lastvalue().as_str(), ".Last.value");
            assert_eq!(Symbol::levels().as_str(), "levels");
            assert_eq!(Symbol::mode().as_str(), "mode");
            assert_eq!(Symbol::na_rm().as_str(), "na.rm");
            assert_eq!(Symbol::name().as_str(), "name");
            assert_eq!(Symbol::names().as_str(), "names");
            assert_eq!(Symbol::namespace_env().as_str(), ".__NAMESPACE__.");
            assert_eq!(Symbol::package().as_str(), "package");
            assert_eq!(Symbol::previous().as_str(), "previous");
            assert_eq!(Symbol::quote().as_str(), "quote");
            assert_eq!(Symbol::row_names().as_str(), "row.names");
            assert_eq!(Symbol::seeds().as_str(), ".Random.seed");
            assert_eq!(Symbol::sort_list().as_str(), "sort.list");
            assert_eq!(Symbol::source().as_str(), "source");
            assert_eq!(Symbol::spec().as_str(), "spec");
            assert_eq!(Symbol::tsp().as_str(), "tsp");
            assert_eq!(Symbol::triple_colon().as_str(), ":::");
            assert_eq!(Symbol::dot_defined().as_str(), ".defined");
            assert_eq!(Symbol::dot_method().as_str(), ".Method");
            assert_eq!(Symbol::dot_package_name().as_str(), ".packageName");
            assert_eq!(Symbol::dot_target().as_str(), ".target");
            assert_eq!(Symbol::dot_generic().as_str(), ".Generic");
            assert_eq!(Symbol::missing_arg().as_str(), "");
        }
    }

    #[test]
    #[allow(deprecated)]
    fn test_deprecated_symbol_functions() {
        test! {
            assert_eq!(missing_arg(), Symbol::missing_arg());
            assert_eq!(base_symbol(), Symbol::base());
            assert_eq!(brace_symbol(), Symbol::brace());
            assert_eq!(bracket_2_symbol(), Symbol::bracket_2());
            assert_eq!(bracket_symbol(), Symbol::bracket());
            assert_eq!(class_symbol(), Symbol::class());
            assert_eq!(device_symbol(), Symbol::device());
            assert_eq!(dimnames_symbol(), Symbol::dimnames());
            assert_eq!(dim_symbol(), Symbol::dim());
            assert_eq!(dollar_symbol(), Symbol::dollar());
            assert_eq!(dots_symbol(), Symbol::dots());
            assert_eq!(double_colon_symbol(), Symbol::double_colon());
            assert_eq!(lastvalue_symbol(), Symbol::lastvalue());
            assert_eq!(levels_symbol(), Symbol::levels());
            assert_eq!(mode_symbol(), Symbol::mode());
            assert_eq!(na_rm_symbol(), Symbol::na_rm());
            assert_eq!(name_symbol(), Symbol::name());
            assert_eq!(names_symbol(), Symbol::names());
            assert_eq!(namespace_env_symbol(), Symbol::namespace_env());
            assert_eq!(package_symbol(), Symbol::package());
            assert_eq!(previous_symbol(), Symbol::previous());
            assert_eq!(quote_symbol(), Symbol::quote());
            assert_eq!(row_names_symbol(), Symbol::row_names());
            assert_eq!(seeds_symbol(), Symbol::seeds());
            assert_eq!(sort_list_symbol(), Symbol::sort_list());
            assert_eq!(source_symbol(), Symbol::source());
            assert_eq!(spec_symbol(), Symbol::spec());
            assert_eq!(tsp_symbol(), Symbol::tsp());
            assert_eq!(triple_colon_symbol(), Symbol::triple_colon());
            assert_eq!(dot_defined(), Symbol::dot_defined());
            assert_eq!(dot_method(), Symbol::dot_method());
            assert_eq!(dot_package_name(), Symbol::dot_package_name());
            assert_eq!(dot_target(), Symbol::dot_target());
            assert_eq!(crate::functions::dot_generic(), Robj::from(Symbol::dot_generic()));
        }
    }

    #[test]
    fn test_constant_symbols() {
        test! {
            assert!(Symbol::missing_arg().is_symbol());
            assert!(Symbol::base().is_symbol());
            assert!(Symbol::brace().is_symbol());
            assert!(Symbol::bracket_2().is_symbol());
            assert!(Symbol::bracket().is_symbol());
            assert!(Symbol::class().is_symbol());
            assert!(Symbol::device().is_symbol());
            assert!(Symbol::dimnames().is_symbol());
            assert!(Symbol::dim().is_symbol());
            assert!(Symbol::dollar().is_symbol());
            assert!(Symbol::dots().is_symbol());
            assert!(Symbol::lastvalue().is_symbol());
            assert!(Symbol::levels().is_symbol());
            assert!(Symbol::mode().is_symbol());
            assert!(Symbol::na_rm().is_symbol());
            assert!(Symbol::name().is_symbol());
            assert!(Symbol::names().is_symbol());
            assert!(Symbol::namespace_env().is_symbol());
            assert!(Symbol::package().is_symbol());
            assert!(Symbol::previous().is_symbol());
            assert!(Symbol::quote().is_symbol());
            assert!(Symbol::row_names().is_symbol());
            assert!(Symbol::seeds().is_symbol());
            assert!(Symbol::sort_list().is_symbol());
            assert!(Symbol::source().is_symbol());
            assert!(Symbol::spec().is_symbol());
            assert!(Symbol::tsp().is_symbol());
            assert!(Symbol::triple_colon().is_symbol());
            assert!(Symbol::dot_defined().is_symbol());
            assert!(Symbol::dot_method().is_symbol());
            assert!(Symbol::dot_package_name().is_symbol());
            assert!(Symbol::dot_target().is_symbol());
            assert!(Symbol::dot_generic().is_symbol());
        }
    }
}
