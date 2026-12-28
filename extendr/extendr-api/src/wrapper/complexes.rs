use super::scalar::{c64, Rcplx};
use super::*;
use extendr_ffi::{dataptr, R_xlen_t, Rcomplex, COMPLEX_GET_REGION, SEXPTYPE::CPLXSXP};
use std::iter::FromIterator;

/// An obscure `NA`-aware wrapper for R's complex vectors.
/// Can be used to iterate over vectors obtained from R
/// or to create new vectors that can be returned back to R.
/// ```
/// use extendr_api::prelude::*;
/// test! {
///     let mut vec = (0..5).map(|i| c64::from(i as f64)).collect::<Complexes>();
///     assert_eq!(vec.len(), 5);
/// }
/// ```
#[derive(PartialEq, Clone)]
pub struct Complexes {
    pub(crate) robj: Robj,
}

macros::gen_vector_wrapper_impl!(
    vector_type: Complexes,
    scalar_type: Rcplx,
    primitive_type: c64,
    r_prefix: COMPLEX,
    SEXP: CPLXSXP,
    doc_name: complex,
    altrep_constructor: make_altcomplex_from_iterator,
);

macros::gen_from_iterator_impl!(
    vector_type: Complexes,
    collect_from_type: c64,
    underlying_type: Rcplx,
    r_prefix: COMPLEX,
    SEXP: CPLXSXP
);

macros::gen_from_iterator_map!(
    vector_type: Complexes,
    underlying_type: Rcplx,
    r_prefix: COMPLEX,
    SEXP: CPLXSXP,
    owned: [
        (f64, f64) => Rcplx::from,
        Option<c64> => |v: Option<c64>| v.map_or(Rcplx::na(), Rcplx::from),
    ],
    borrowed: [
        Rcplx => |v: &Rcplx| *v,
        (f64, f64) => |v: &(f64, f64)| Rcplx::from(*v),
    ],
);

impl Complexes {
    /// Get a region of elements from the vector.
    pub fn get_region(&self, index: usize, dest: &mut [Rcplx]) -> usize {
        if index >= self.len() {
            return 0;
        }
        unsafe {
            let ptr: *mut Rcomplex = dest.as_mut_ptr() as *mut Rcomplex;
            COMPLEX_GET_REGION(self.get(), index as R_xlen_t, dest.len() as R_xlen_t, ptr) as usize
        }
    }
}

// There is no SET_COMPLEX_ELT
//
// impl Complexes {
//     pub fn set_elt(&mut self, index: usize, val: Rcplx) {
//         unsafe {
//             SET_COMPLEX_ELT(self.get(), index as R_xlen_t, val.inner());
//         }
//     }
// }

impl Deref for Complexes {
    type Target = [Rcplx];

    /// Treat Complexes as if it is a slice, like `Vec<Rcplx>`
    fn deref(&self) -> &Self::Target {
        unsafe {
            let ptr = dataptr(self.get()) as *const Rcplx;
            crate::robj::vector_slice(ptr, self.len())
        }
    }
}

impl DerefMut for Complexes {
    /// Treat Complexes as if it is a mutable slice, like `Vec<Rcplx>`
    fn deref_mut(&mut self) -> &mut Self::Target {
        unsafe {
            let ptr = dataptr(self.get_mut()) as *mut Rcplx;
            crate::robj::vector_slice_mut(ptr, self.len())
        }
    }
}

impl std::fmt::Debug for Complexes {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        if self.len() == 1 {
            write!(f, "{:?}", self.elt(0))
        } else {
            f.debug_list().entries(self.iter()).finish()
        }
    }
}

impl TryFrom<Vec<c64>> for Complexes {
    type Error = Error;

    fn try_from(value: Vec<c64>) -> Result<Self> {
        Ok(Self { robj: value.into() })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn from_iterator_converts() {
        test! {
            let expected = Complexes::from_values([c64::new(1.0, 2.0), c64::new(3.0, 4.0)]);

            let tuples = [(1.0, 2.0), (3.0, 4.0)];
            assert_eq!(tuples.iter().collect::<Complexes>(), expected);
            assert_eq!(tuples.into_iter().collect::<Complexes>(), expected);

            let rcplxs = [Rcplx::new(1.0, 2.0), Rcplx::new(3.0, 4.0)];
            assert_eq!(rcplxs.iter().collect::<Complexes>(), expected);

            let with_na = [Some(c64::new(1.0, 2.0)), None]
                .into_iter()
                .collect::<Complexes>();
            assert_eq!(with_na.elt(0), Rcplx::new(1.0, 2.0));
            assert!(with_na.elt(1).is_na());
        }
    }

    #[test]
    fn new() {
        test! {
            let vec = Complexes::new(10);
            assert_eq!(vec.is_complex(), true);
            assert_eq!(vec.len(), 10);
        }
    }

    #[test]
    fn new_with_na() {
        use crate::na::CanBeNA;
        test! {
            let vec = Complexes::new_with_na(10);
            let manual_vec = (0..10).map(|_| Rcplx::na()).collect::<Complexes>();
            assert_eq!(vec, manual_vec);
            assert_eq!(vec.len(), manual_vec.len());
        }
    }

    #[test]
    fn test_try_from_vec_c64_conversion() {
        test! {
            let vec = vec![c64::new(0., 0.), c64::new(1., 1.), c64::new(0., 1.)];
            let vec_rob: Complexes = vec.clone().try_into().unwrap();
            let vec_rob_slice: &[c64] = vec_rob.robj.as_typed_slice().unwrap();
            assert_eq!(vec_rob_slice, vec.as_slice());
        }
    }
}
