use super::*;
use extendr_ffi::{
    R_NaString, R_xlen_t, SET_STRING_ELT, STRING_ELT, STRING_IS_SORTED, STRING_NO_NA, STRING_PTR_RO,
};
use std::borrow::Cow;
use std::collections::{BTreeSet, HashSet};
use std::convert::From;
use std::iter::FromIterator;

#[derive(PartialEq, Clone)]
pub struct Strings {
    pub(crate) robj: Robj,
}

impl Default for Strings {
    fn default() -> Self {
        Strings::new(0)
    }
}

impl Strings {
    /// Create a new, empty list.
    /// ```
    /// use extendr_api::prelude::*;
    /// test! {
    ///     let strings = Strings::new(10);
    ///     assert_eq!(strings.is_string(), true);
    ///     assert_eq!(strings.len(), 10);
    /// }
    /// ```
    pub fn new(size: usize) -> Strings {
        let robj = Robj::alloc_vector(SEXPTYPE::STRSXP, size);
        Self { robj }
    }

    /// Constructs a new vector of size `len` with `NA` values
    pub fn new_with_na(len: usize) -> Strings {
        let iter = (0..len).map(|_| Rstr::na());
        Strings::from_values(iter)
    }
    /// Wrapper for creating string vector (STRSXP) objects.
    /// ```
    /// use extendr_api::prelude::*;
    /// test! {
    ///     let list = r!(Strings::from_values(&["x", "y", "z"]));
    ///     assert_eq!(list.is_string(), true);
    ///     assert_eq!(list.len(), 3);
    /// }
    /// ```
    pub fn from_values<V>(values: V) -> Self
    where
        V: IntoIterator,
        V::IntoIter: ExactSizeIterator,
        V::Item: AsRef<str>,
    {
        single_threaded(|| unsafe {
            let values = values.into_iter();
            let maxlen = values.len();
            let mut robj = Robj::alloc_vector(SEXPTYPE::STRSXP, maxlen);
            let sexp = robj.get_mut();
            for (i, v) in values.into_iter().take(maxlen).enumerate() {
                let v = v.as_ref();
                let ch = str_to_character(v);
                SET_STRING_ELT(sexp, i as R_xlen_t, ch);
            }
            Self { robj }
        })
    }

    /// This is a relatively expensive operation, so use a variable if using this in a loop.
    pub fn as_slice<'a>(&self) -> &'a [Rstr] {
        unsafe {
            let data = STRING_PTR_RO(self.robj.get()) as *const Rstr;
            let len = self.robj.len();
            crate::robj::vector_slice(data, len)
        }
    }

    /// Get an element in a string vector.
    pub fn elt(&self, i: usize) -> Rstr {
        if i >= self.len() {
            Rstr::na()
        } else {
            unsafe {
                Robj::from_sexp(STRING_ELT(self.get(), i as R_xlen_t))
                    .try_into()
                    .unwrap()
            }
        }
    }

    /// Set a single element of this string vector.
    pub fn set_elt(&mut self, i: usize, e: Rstr) {
        single_threaded(|| unsafe {
            if i < self.len() {
                SET_STRING_ELT(self.robj.get_mut(), i as isize, e.get());
            }
        });
    }

    /// Get an iterator for this string vector.
    pub fn iter(&self) -> impl ExactSizeIterator<Item = &Rstr> + Clone + DoubleEndedIterator {
        self.as_slice().iter()
    }

    /// Return `TRUE` if the vector is sorted, `FALSE` if not, or `NA_BOOL` if unknown.
    pub fn is_sorted(&self) -> Rbool {
        unsafe { STRING_IS_SORTED(self.get()).into() }
    }

    /// Return `TRUE` if the vector has no `NA`s, `FALSE` if any, or `NA_BOOL` if unknown.
    pub fn no_na(&self) -> Rbool {
        unsafe { STRING_NO_NA(self.get()).into() }
    }
}

impl Attributes for Strings {}

fn collect_strings<T>(iter: impl Iterator<Item = T>, convert: impl Fn(&T) -> SEXP) -> Strings {
    let mut capacity = iter.size_hint().0;
    let mut robj = Strings::alloc_vector(SEXPTYPE::STRSXP, capacity);
    let mut n = 0;
    unsafe {
        for v in iter {
            if n == capacity {
                capacity = (capacity * 2).max(1);
                robj = Robj::from_sexp(Rf_xlengthgets(robj.get(), capacity as R_xlen_t));
            }
            SET_STRING_ELT(robj.get_mut(), n as R_xlen_t, convert(&v));
            n += 1;
        }
        if n < capacity {
            robj = Robj::from_sexp(Rf_xlengthgets(robj.get(), n as R_xlen_t));
        }
    }
    Strings { robj }
}

macro_rules! gen_strings_from_iterator {
    ($(<$($lt:lifetime),*> $type:ty),* $(,)?) => {
        $(
            impl<$($lt),*> FromIterator<$type> for Strings {
                fn from_iter<I: IntoIterator<Item = $type>>(iter: I) -> Self {
                    collect_strings(iter.into_iter(), |v| str_to_character(v.as_ref()))
                }
            }
        )*
    };
}

/// `None` becomes `NA`.
macro_rules! gen_strings_from_option_iterator {
    ($(<$($lt:lifetime),*> $type:ty),* $(,)?) => {
        $(
            impl<$($lt),*> FromIterator<Option<$type>> for Strings {
                fn from_iter<I: IntoIterator<Item = Option<$type>>>(iter: I) -> Self {
                    collect_strings(iter.into_iter(), |v| match v {
                        Some(v) => str_to_character(v.as_ref()),
                        None => unsafe { R_NaString },
                    })
                }
            }
        )*
    };
}

gen_strings_from_iterator!(
    <'a> &'a str,
    <'a, 'b> &'a &'b str,
    <> String,
    <'a> &'a String,
    <> Rstr,
    <'a> &'a Rstr,
    <'a> Cow<'a, str>,
);

gen_strings_from_option_iterator!(
    <'a> &'a str,
    <> String,
    <> Rstr,
);

impl<T> From<T> for Strings
where
    T: AsRef<str>,
{
    /// convert string-like objects into a Strings object.
    fn from(value: T) -> Self {
        Strings::from_values([value.as_ref()])
    }
}

impl Deref for Strings {
    type Target = [Rstr];

    fn deref(&self) -> &Self::Target {
        self.as_slice()
    }
}

impl std::fmt::Debug for Strings {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        if self.len() == 1 {
            write!(f, "{:?}", self.elt(0))
        } else {
            f.debug_list().entries(self.iter()).finish()
        }
    }
}

impl From<Option<Strings>> for Robj {
    fn from(value: Option<Strings>) -> Self {
        match value {
            Some(value_strings) => value_strings.into(),
            None => nil_value(),
        }
    }
}

impl TryFrom<&Robj> for HashSet<&str> {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        robj.as_str_iter()
            .ok_or_else(|| Error::ExpectedString(robj.clone()))?
            .map(|s| {
                if s.is_na() {
                    Err(Error::MustNotBeNA(robj.clone()))
                } else {
                    Ok(s)
                }
            })
            .collect()
    }
}

impl TryFrom<&Robj> for BTreeSet<&str> {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        robj.as_str_iter()
            .ok_or_else(|| Error::ExpectedString(robj.clone()))?
            .map(|s| {
                if s.is_na() {
                    Err(Error::MustNotBeNA(robj.clone()))
                } else {
                    Ok(s)
                }
            })
            .collect()
    }
}

impl TryFrom<&Robj> for HashSet<Option<&str>> {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        robj.as_str_iter()
            .ok_or_else(|| Error::ExpectedString(robj.clone()))
            .map(|iter| iter.map(|s| (!s.is_na()).then_some(s)).collect())
    }
}

impl TryFrom<&Robj> for BTreeSet<Option<&str>> {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        robj.as_str_iter()
            .ok_or_else(|| Error::ExpectedString(robj.clone()))
            .map(|iter| iter.map(|s| (!s.is_na()).then_some(s)).collect())
    }
}

impl TryFrom<&Strings> for HashSet<&str> {
    type Error = Error;

    fn try_from(value: &Strings) -> Result<Self> {
        Self::try_from(&value.robj)
    }
}

impl TryFrom<&Strings> for BTreeSet<&str> {
    type Error = Error;

    fn try_from(value: &Strings) -> Result<Self> {
        Self::try_from(&value.robj)
    }
}

impl TryFrom<&Strings> for HashSet<Option<&str>> {
    type Error = Error;

    fn try_from(value: &Strings) -> Result<Self> {
        Self::try_from(&value.robj)
    }
}

impl TryFrom<&Strings> for BTreeSet<Option<&str>> {
    type Error = Error;

    fn try_from(value: &Strings) -> Result<Self> {
        Self::try_from(&value.robj)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::{BTreeSet, HashSet};

    #[test]
    fn from_iterator_converts() {
        test! {
            let expected = Strings::from_values(["a", "b"]);
            let strs = ["a", "b"];
            let strings = strs.map(String::from);
            let rstrs = strs.map(Rstr::from);
            assert_eq!(strs.iter().collect::<Strings>(), expected);
            assert_eq!(strs.into_iter().collect::<Strings>(), expected);
            assert_eq!(strings.iter().collect::<Strings>(), expected);
            assert_eq!(strings.into_iter().collect::<Strings>(), expected);
            assert_eq!(rstrs.iter().collect::<Strings>(), expected);
            assert_eq!(rstrs.into_iter().collect::<Strings>(), expected);
            assert_eq!(strs.map(Cow::from).into_iter().collect::<Strings>(), expected);

            let with_na = Strings::from_values([Rstr::from("a"), Rstr::na()]);
            assert_eq!([Some("a"), None].into_iter().collect::<Strings>(), with_na);
            assert_eq!([Some(String::from("a")), None].into_iter().collect::<Strings>(), with_na);
            assert_eq!([Some(Rstr::from("a")), None].into_iter().collect::<Strings>(), with_na);
        }
    }

    #[test]
    fn new() {
        test! {
            let vec = Strings::new(10);
            assert_eq!(vec.is_string(), true);
            assert_eq!(vec.len(), 10);
        }
    }

    #[test]
    fn iter_cycles_and_reverses() {
        test! {
            let vec = Strings::from_values(["a", "b"]);
            let iter = vec.iter();
            assert_eq!(iter.len(), 2);

            let cycled: Vec<&str> = iter.clone().cycle().take(3).map(|s| s.as_ref()).collect();
            assert_eq!(cycled, ["a", "b", "a"]);

            let reversed: Vec<&str> = iter.rev().map(|s| s.as_ref()).collect();
            assert_eq!(reversed, ["b", "a"]);
        }
    }

    #[test]
    fn new_with_na() {
        use crate::na::CanBeNA;
        test! {
            let vec = Strings::new_with_na(10);
            let manual_vec = (0..10).map(|_| Rstr::na()).collect::<Strings>();
            assert_eq!(vec, manual_vec);
            assert_eq!(vec.len(), manual_vec.len());
        }
    }

    #[test]
    fn try_from_strings_to_hashset() {
        test! {
            let strings = Strings::from_values(["alpha", "beta", "alpha"]);
            let set = HashSet::<&str>::try_from(&strings).unwrap();

            assert_eq!(set.len(), 2);
            assert!(set.contains("alpha"));
            assert!(set.contains("beta"));
        }
    }

    #[test]
    fn try_from_strings_to_btreeset() {
        test! {
            let strings = Strings::from_values(["charlie", "bravo", "alpha"]);
            let set = BTreeSet::<&str>::try_from(&strings).unwrap();
            let ordered: Vec<_> = set.into_iter().collect();

            assert_eq!(ordered, vec!["alpha", "bravo", "charlie"]);
        }
    }

    #[test]
    fn try_from_strings_fails_on_na() {
        test! {
            let strings = Strings::from_values([Rstr::from("NA"), Rstr::na()]);

            assert!(matches!(HashSet::<&str>::try_from(&strings), Err(Error::MustNotBeNA(_))));
            assert!(matches!(BTreeSet::<&str>::try_from(&strings), Err(Error::MustNotBeNA(_))));
        }
    }

    #[test]
    fn try_from_strings_to_option_sets_keeps_na_distinct() {
        test! {
            let strings = Strings::from_values([Rstr::from("NA"), Rstr::na(), Rstr::na()]);

            let set = HashSet::<Option<&str>>::try_from(&strings).unwrap();
            assert_eq!(set, HashSet::from([Some("NA"), None]));

            let set = BTreeSet::<Option<&str>>::try_from(&strings).unwrap();
            assert_eq!(set.into_iter().collect::<Vec<_>>(), vec![None, Some("NA")]);
        }
    }

    #[test]
    fn try_from_strings_fails_on_non_strings() {
        test! {
            let not_strings = Strings { robj: r!(1) };
            let result = HashSet::<&str>::try_from(&not_strings);

            assert!(matches!(result, Err(Error::ExpectedString(robj)) if robj == r!(1)));
        }
    }
}
