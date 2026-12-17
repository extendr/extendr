use super::scalar::Rint;
use super::*;
use extendr_ffi::{
    dataptr, R_xlen_t, INTEGER_GET_REGION, INTEGER_IS_SORTED, INTEGER_NO_NA, SET_INTEGER_ELT,
};
use std::iter::FromIterator;

/// An obscure `NA`-aware wrapper for R's integer vectors.
/// Can be used to iterate over vectors obtained from R
/// or to create new vectors that can be returned back to R.
/// ```
/// use extendr_api::prelude::*;
/// test! {
///     let mut vec = (0..5).collect::<Integers>();
///     vec.iter_mut().for_each(|v| *v = *v + 10);
///     assert_eq!(vec.elt(0), 10);
///     let sum = vec.iter().sum::<Rint>();
///     assert_eq!(sum, 60);
/// }
/// ```
#[derive(PartialEq, Clone)]
pub struct Integers {
    pub(crate) robj: Robj,
}

use extendr_ffi::SEXPTYPE::INTSXP;
macros::gen_vector_wrapper_impl!(
    vector_type: Integers, // Implements for
    scalar_type: Rint,     // Element type
    primitive_type: i32,   // Raw element type
    r_prefix: INTEGER,     // `R` functions prefix
    SEXP: INTSXP,          // `SEXP`
    doc_name: integer,     // Singular type name used in docs
    altrep_constructor: make_altinteger_from_iterator,
);

macros::gen_from_iterator_impl!(
    vector_type: Integers,
    collect_from_type: i32,
    underlying_type: i32,
    r_prefix: INTEGER,
    SEXP: INTSXP
);

macros::gen_from_iterator_map!(
    vector_type: Integers,
    underlying_type: i32,
    r_prefix: INTEGER,
    SEXP: INTSXP,
    owned: [
        i8 => i32::from,
        i16 => i32::from,
        u16 => i32::from,
        Option<i8> => |v: Option<i8>| v.map_or(i32::na(), i32::from),
        Option<i16> => |v: Option<i16>| v.map_or(i32::na(), i32::from),
        Option<u16> => |v: Option<u16>| v.map_or(i32::na(), i32::from),
        Option<i32> => |v: Option<i32>| v.unwrap_or(i32::na()),
    ],
    borrowed: [
        i8 => |v: &i8| i32::from(*v),
        i16 => |v: &i16| i32::from(*v),
        u16 => |v: &u16| i32::from(*v),
        Rint => |v: &Rint| i32::from(*v),
    ],
);

impl Integers {
    /// Get a region of elements from the vector.
    pub fn get_region(&self, index: usize, dest: &mut [Rint]) -> usize {
        if index >= self.len() {
            return 0;
        }
        unsafe {
            let ptr: *mut i32 = dest.as_mut_ptr() as *mut i32;
            INTEGER_GET_REGION(self.get(), index as R_xlen_t, dest.len() as R_xlen_t, ptr) as usize
        }
    }

    /// Return `TRUE` if the vector is sorted, `FALSE` if not, or `NA_BOOL` if unknown.
    pub fn is_sorted(&self) -> Rbool {
        unsafe { INTEGER_IS_SORTED(self.get()).into() }
    }

    /// Return `TRUE` if the vector has no `NA`s, `FALSE` if any, or `NA_BOOL` if unknown.
    pub fn no_na(&self) -> Rbool {
        unsafe { INTEGER_NO_NA(self.get()).into() }
    }
}

// TODO: this should be a trait.
impl Integers {
    pub fn set_elt(&mut self, index: usize, val: Rint) -> Result<()> {
        if index >= self.len() {
            return Err(Error::OutOfRange(self.robj.clone()));
        }
        unsafe { SET_INTEGER_ELT(self.get_mut(), index as R_xlen_t, val.0) };
        Ok(())
    }
}

impl Deref for Integers {
    type Target = [Rint];

    /// Treat Integers as if it is a slice, like `Vec<Rint>`
    fn deref(&self) -> &Self::Target {
        unsafe {
            let ptr = dataptr(self.get()) as *const Rint;
            crate::robj::vector_slice(ptr, self.len())
        }
    }
}

impl DerefMut for Integers {
    /// Treat Integers as if it is a mutable slice, like `Vec<Rint>`
    fn deref_mut(&mut self) -> &mut Self::Target {
        unsafe {
            let ptr = dataptr(self.get_mut()) as *mut Rint;
            crate::robj::vector_slice_mut(ptr, self.len())
        }
    }
}

impl std::fmt::Debug for Integers {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        if self.len() == 1 {
            write!(f, "{:?}", self.elt(0))
        } else {
            f.debug_list().entries(self.iter()).finish()
        }
    }
}

impl TryFrom<Vec<i32>> for Integers {
    type Error = Error;

    fn try_from(value: Vec<i32>) -> Result<Self> {
        Ok(Self { robj: value.into() })
    }
}

#[cfg(test)]
mod tests {
    use crate::prelude::*;

    #[test]
    fn from_iterator() {
        test! {
            let vec : Integers = (0..3).collect();
            assert_eq!(vec, Integers::from_values([0, 1, 2]));
        }
    }

    #[test]
    fn from_iterator_converts() {
        test! {
            let expected = Integers::from_values([1, 2, 3]);
            assert_eq!([1_i8, 2, 3].into_iter().collect::<Integers>(), expected);
            assert_eq!([1_i8, 2, 3].iter().collect::<Integers>(), expected);
            assert_eq!([1_i16, 2, 3].into_iter().collect::<Integers>(), expected);
            assert_eq!([1_i16, 2, 3].iter().collect::<Integers>(), expected);
            assert_eq!([1_u16, 2, 3].into_iter().collect::<Integers>(), expected);
            assert_eq!([1_u16, 2, 3].iter().collect::<Integers>(), expected);

            let rints = [Rint::from(1), Rint::from(2), Rint::from(3)];
            assert_eq!(rints.iter().collect::<Integers>(), expected);

            let with_na = [Some(1), None].into_iter().collect::<Integers>();
            assert_eq!(with_na.elt(0), 1);
            assert!(with_na.elt(1).is_na());
            assert!([Some(1_i8), None].into_iter().collect::<Integers>().elt(1).is_na());
            assert!([Some(1_i16), None].into_iter().collect::<Integers>().elt(1).is_na());
            assert!([Some(1_u16), None].into_iter().collect::<Integers>().elt(1).is_na());
        }
    }

    #[test]
    fn iter_mut() {
        test! {
            let mut vec = Integers::from_values(0..3);
            vec.iter_mut().for_each(|v| *v += 1);
            assert_eq!(vec, Integers::from_values(1..4));
        }
    }

    #[test]
    fn iter() {
        test! {
            let vec = Integers::from_values(0..3);
            assert_eq!(vec.iter().sum::<Rint>(), 3);
        }
    }

    #[test]
    fn from_values_short() {
        test! {
            // Short (<64k) vectors are allocated.
            let vec = Integers::from_values((0..3).map(|i| 2-i));
            assert_eq!(vec.is_altrep(), false);
            assert_eq!(r!(vec.clone()), r!([2, 1, 0]));
            assert_eq!(vec.elt(1), 1);
            let mut dest = [0.into(); 2];
            vec.get_region(1, &mut dest);
            assert_eq!(dest, [1, 0]);
        }
    }

    #[test]
    fn from_values_altrep() {
        test! {
            let vec = Integers::from_values_altrep(0..1000000000);
            assert_eq!(vec.is_altrep(), true);
            assert_eq!(vec.elt(12345678), 12345678);
            let mut dest = [0.into(); 2];
            vec.get_region(12345678, &mut dest);
            assert_eq!(dest, [12345678, 12345679]);
        }
    }

    #[test]
    fn new() {
        test! {
            let vec = Integers::new(10);
            assert_eq!(vec.is_integer(), true);
            assert_eq!(vec.len(), 10);
        }
    }

    #[test]
    fn new_with_na() {
        test! {
            let vec = Integers::new_with_na(10);
            let manual_vec = (0..10).map(|_| Rint::na()).collect::<Integers>();
            assert_eq!(vec, manual_vec);
            assert_eq!(vec.len(), manual_vec.len());
        }
    }

    #[test]
    fn test_vec_i32_integers_conversion() {
        test! {
            let int_vec = vec![3,4,0,-2];
            let int_vec_robj: Robj = int_vec.clone().into();
            assert_eq!(<&[i32]>::try_from(&int_vec_robj).unwrap(), &int_vec);
        }
    }
}
