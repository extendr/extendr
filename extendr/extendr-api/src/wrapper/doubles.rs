use super::scalar::Rfloat;
use super::*;
use extendr_ffi::{
    dataptr, R_xlen_t, REAL_GET_REGION, REAL_IS_SORTED, REAL_NO_NA, SET_REAL_ELT, SEXPTYPE::REALSXP,
};
use std::iter::FromIterator;

/// An obscure `NA`-aware wrapper for R's double vectors.
/// Can be used to iterate over vectors obtained from R
/// or to create new vectors that can be returned back to R.
/// ```
/// use extendr_api::prelude::*;
/// test! {
///     let mut vec = (0..5).map(|i| (i as f64)).collect::<Doubles>();
///     vec.iter_mut().for_each(|v| *v = *v + 10.0);
///     assert_eq!(vec.elt(0), 10.0);
///     let sum = vec.iter().sum::<Rfloat>();
///     assert_eq!(sum, 60.0);
/// }
/// ```
#[derive(PartialEq, Clone)]
pub struct Doubles {
    pub(crate) robj: Robj,
}

macros::gen_vector_wrapper_impl!(
    vector_type: Doubles,
    scalar_type: Rfloat,
    primitive_type: f64,
    r_prefix: REAL,
    SEXP: REALSXP,
    doc_name: double,
    altrep_constructor: make_altreal_from_iterator,
);

macros::gen_from_iterator_impl!(
    vector_type: Doubles,
    collect_from_type: f64,
    underlying_type: f64,
    r_prefix: REAL,
    SEXP: REALSXP
);

macros::gen_from_iterator_map!(
    vector_type: Doubles,
    underlying_type: f64,
    r_prefix: REAL,
    SEXP: REALSXP,
    owned: [
        f32 => f64::from,
        u32 => f64::from,
        Option<f32> => |v: Option<f32>| v.map_or(f64::na(), f64::from),
        Option<u32> => |v: Option<u32>| v.map_or(f64::na(), f64::from),
        Option<f64> => |v: Option<f64>| v.unwrap_or(f64::na()),
    ],
    borrowed: [
        f32 => |v: &f32| f64::from(*v),
        u32 => |v: &u32| f64::from(*v),
        Rfloat => |v: &Rfloat| f64::from(*v),
    ],
);

impl Doubles {
    /// Get a region of elements from the vector.
    pub fn get_region(&self, index: usize, dest: &mut [Rfloat]) -> usize {
        if index >= self.len() {
            return 0;
        }
        unsafe {
            let ptr: *mut f64 = dest.as_mut_ptr() as *mut f64;
            REAL_GET_REGION(self.get(), index as R_xlen_t, dest.len() as R_xlen_t, ptr) as usize
        }
    }

    /// Return `TRUE` if the vector is sorted, `FALSE` if not, or `NA_BOOL` if unknown.
    pub fn is_sorted(&self) -> Rbool {
        unsafe { REAL_IS_SORTED(self.get()).into() }
    }

    /// Return `TRUE` if the vector has no `NA`s, `FALSE` if any, or `NA_BOOL` if unknown.
    pub fn no_na(&self) -> Rbool {
        unsafe { REAL_NO_NA(self.get()).into() }
    }
}

// TODO: this should be a trait.
impl Doubles {
    pub fn set_elt(&mut self, index: usize, val: Rfloat) -> Result<()> {
        if index >= self.len() {
            return Err(Error::OutOfRange(self.robj.clone()));
        }
        unsafe { SET_REAL_ELT(self.get_mut(), index as R_xlen_t, val.0) };
        Ok(())
    }
}

impl Deref for Doubles {
    type Target = [Rfloat];

    /// Treat Doubles as if it is a slice, like `Vec<Rfloat>`
    fn deref(&self) -> &Self::Target {
        unsafe {
            let ptr = dataptr(self.get()) as *const Rfloat;
            crate::robj::vector_slice(ptr, self.len())
        }
    }
}

impl DerefMut for Doubles {
    /// Treat Doubles as if it is a mutable slice, like `Vec<Rfloat>`
    fn deref_mut(&mut self) -> &mut Self::Target {
        unsafe {
            let ptr = dataptr(self.get_mut()) as *mut Rfloat;
            crate::robj::vector_slice_mut(ptr, self.len())
        }
    }
}

impl std::fmt::Debug for Doubles {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        if self.len() == 1 {
            write!(f, "{:?}", self.elt(0))
        } else {
            f.debug_list().entries(self.iter()).finish()
        }
    }
}

impl TryFrom<Vec<f64>> for Doubles {
    type Error = Error;

    fn try_from(value: Vec<f64>) -> Result<Self> {
        Ok(Self { robj: value.into() })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn from_iterator_converts() {
        test! {
            let expected = Doubles::from_values([1.0, 2.0, 3.0]);
            assert_eq!([1_f32, 2.0, 3.0].into_iter().collect::<Doubles>(), expected);
            assert_eq!([1_f32, 2.0, 3.0].iter().collect::<Doubles>(), expected);
            assert_eq!([1_u32, 2, 3].into_iter().collect::<Doubles>(), expected);
            assert_eq!([1_u32, 2, 3].iter().collect::<Doubles>(), expected);

            let rfloats = [Rfloat::from(1.0), Rfloat::from(2.0), Rfloat::from(3.0)];
            assert_eq!(rfloats.iter().collect::<Doubles>(), expected);

            let with_na = [Some(1.0), None].into_iter().collect::<Doubles>();
            assert_eq!(with_na.elt(0), 1.0);
            assert!(with_na.elt(1).is_na());
            assert!([Some(1_f32), None].into_iter().collect::<Doubles>().elt(1).is_na());
            assert!([Some(1_u32), None].into_iter().collect::<Doubles>().elt(1).is_na());
        }
    }

    #[test]
    fn new() {
        test! {
            let vec = Doubles::new(10);
            assert_eq!(vec.is_number(), true);
            assert_eq!(vec.len(), 10);
        }
    }

    #[test]
    fn new_with_na() {
        use crate::na::CanBeNA;
        test! {
            let vec = Doubles::new_with_na(10);
            let manual_vec = (0..10).map(|_| Rfloat::na()).collect::<Doubles>();
            assert_eq!(vec, manual_vec);
            assert_eq!(vec.len(), manual_vec.len());
        }
    }

    #[test]
    fn iter_cycles_and_reverses() {
        test! {
            let vec = Doubles::from_values([1.0, 2.0, 3.0]);
            let iter = vec.iter();
            assert_eq!(iter.len(), 3);

            let cycled: Vec<Rfloat> = iter.clone().cycle().take(5).collect();
            assert_eq!(cycled, [1.0, 2.0, 3.0, 1.0, 2.0].map(Rfloat::from));

            let reversed: Vec<Rfloat> = iter.rev().collect();
            assert_eq!(reversed, [3.0, 2.0, 1.0].map(Rfloat::from));
        }
    }

    #[test]
    fn test_vec_f64_doubles_conversion() {
        test! {
            let test_vec = vec![0., 1., std::f64::consts::PI, -1.];
            let test_doubles: Doubles = test_vec.clone().try_into().unwrap();
            let test_doubles_slice = <&[f64]>::try_from(&test_doubles.robj).unwrap();
            assert_eq!(test_doubles_slice, test_vec);
        }
    }
}
