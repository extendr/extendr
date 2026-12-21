/// Generates `impl` block and required traits for a vector type.
macro_rules! gen_vector_wrapper_impl {
    (
        vector_type: $type : ident,
        scalar_type: $scalar_type : ty,
        primitive_type: $primitive_type : ty,
        r_prefix: $r_prefix : ident,
        SEXP: $sexp : ident,
        doc_name: $doc_name : ident,
        altrep_constructor: $altrep_constructor : ident,
    ) => {

        impl Attributes for $type {}

        impl Default for $type {
            fn default() -> Self {
                $type::new(0)
            }
        }

        impl From<Option<$type>> for Robj {
            fn from(value: Option<$type>) -> Self {
                match value {
                    None => nil_value(),
                    Some(value) => value.into(),
                }
            }
        }

        impl $type {
            paste::paste!{
                #[doc = "Create a new vector of " $type:lower "."]
                #[doc = "```"]
                #[doc = "use extendr_api::prelude::*;"]
                #[doc = "test! {"]
                #[doc = "   let vec = " $type "::new(10);"]
                #[doc = "   assert_eq!(vec.is_" $r_prefix:lower "(), true);"]
                #[doc = "   assert_eq!(vec.len(), 10);"]
                #[doc = "}"]
                #[doc = "```"]
                /// Constructs an empty vector of size `len` with default values
                pub fn new(len: usize) -> $type {
                    // TODO: Check if impacts performance.
                    let iter = (0..len).map(|_| <$primitive_type>::default());
                    <$type>::from_values(iter)
                }

                /// Constructs a new vector of size `len` with `NA` values
                pub fn new_with_na(len: usize) -> $type {
                    let iter = (0..len).map(|_| <$primitive_type>::na());
                    <$type>::from_values(iter)
                }
            }
            paste::paste!{
                #[doc = "Wrapper for creating non-ALTREP " $doc_name " (" $sexp ") vectors from iterators."]
                #[doc = "The iterator must be exact."]
                #[doc = "If you want a more generalised constructor, use `iter.collect::<" $type ">()`."]
                pub fn from_values<V>(values: V) -> Self
                where
                    V: IntoIterator,
                    V::IntoIter: ExactSizeIterator,
                    V::Item: Into<$scalar_type>,
                {
                    single_threaded(|| {
                        let values: V::IntoIter = values.into_iter();

                        let mut robj = Robj::alloc_vector($sexp, values.len());
                        let dest: &mut [$scalar_type] = robj.as_typed_slice_mut().unwrap();

                        for (d, v) in dest.iter_mut().zip(values) {
                            *d = v.into();
                        }
                        Self { robj }
                    })
                }
            }

            paste::paste!{
                #[doc = "Wrapper for creating ALTREP " $doc_name " (" $sexp ") vectors from iterators."]
                #[doc = "The iterator must be exact, cloneable and implement Debug."]
                #[doc = "If you want a more generalised constructor, use `iter.collect::<" $type ">()`."]
                pub fn from_values_altrep<V>(values: V) -> Self
                where
                    V: IntoIterator,
                    V::IntoIter: ExactSizeIterator + std::fmt::Debug + Clone + 'static + std::any::Any,
                    V::Item: Into<$scalar_type>,
                {
                    single_threaded(|| {
                        let values: V::IntoIter = values.into_iter();

                        let robj =
                                  Altrep::$altrep_constructor(values)
                                .try_into()
                                .unwrap();
                        Self { robj }
                    })
                }
            }

            paste::paste! {
                #[doc = "Get a single element from the vector."]
                #[doc = "Note that this is very inefficient in a tight loop."]
                #[doc = "```"]
                #[doc = "use extendr_api::prelude::*;"]
                #[doc = "test! {"]
                #[doc = "   let vec = " $type "::new(10);"]
                #[doc = "   assert_eq!(vec.elt(0), <"$scalar_type ">::default());"]
                #[doc = "   assert_eq!(vec.elt(9), <"$scalar_type ">::default());"]
                #[doc = "   assert!(vec.elt(10).is_na());"]
                #[doc = "}"]
                #[doc = "```"]
                pub fn elt(&self, index: usize) -> $scalar_type {
                    use extendr_ffi::{R_xlen_t};
                    // Defensive check for oob
                    // This check will not be needed in later releases of R
                    if(index >= self.len()) {
                        <$scalar_type>::na()
                    } else {
                        unsafe { extendr_ffi::[<$r_prefix _ELT>](self.get(), index as R_xlen_t).into() }
                    }
                }
            }

            paste::paste!{
                #[doc = "Return an iterator for a " $doc_name " object."]
                #[doc = "Forces ALTREP objects to manifest."]
                pub fn iter(
                    &self,
                ) -> impl ExactSizeIterator<Item = $scalar_type>
                       + Clone
                       + DoubleEndedIterator {
                    self.as_robj().as_typed_slice().unwrap().iter().cloned()
                }
            }

            paste::paste!{
                #[doc = "Return a writable iterator for a " $doc_name " object."]
                #[doc = "Forces ALTREP objects to manifest."]
                pub fn iter_mut(&mut self) -> impl Iterator<Item = &mut $scalar_type> {
                    self.as_robj_mut().as_typed_slice_mut().unwrap().iter_mut()
                }
            }
        }

        impl FromIterator<$scalar_type> for $type {
            /// A more generalised iterator collector for small vectors.
            /// Generates a non-ALTREP vector.
            fn from_iter<T: IntoIterator<Item = $scalar_type>>(iter: T) -> Self {
                let robj = collect_vector(
                    $sexp,
                    |s| unsafe { extendr_ffi::$r_prefix(s).cast::<$scalar_type>() },
                    iter.into_iter(),
                    |v| v,
                );
                $type { robj }
            }
        }
    }
}

macro_rules! gen_from_iterator_impl {
    (
        vector_type: $type : ident,
        collect_from_type: $collect_from_type : ty,
        underlying_type: $underlying_type : ty,
        r_prefix: $r_prefix : ident,
        SEXP: $sexp : ident
    ) => {
        impl FromIterator<$collect_from_type> for $type {
            /// A more generalised iterator collector for small vectors.
            /// Generates a non-ALTREP vector.
            fn from_iter<T: IntoIterator<Item = $collect_from_type>>(iter: T) -> Self {
                let robj = collect_vector(
                    $sexp,
                    |s| unsafe { extendr_ffi::$r_prefix(s).cast::<$underlying_type>() },
                    iter.into_iter(),
                    <$underlying_type>::from,
                );
                $type { robj }
            }
        }

        impl<'a> FromIterator<&'a $collect_from_type> for $type {
            /// A more generalised iterator collector for small vectors.
            /// Generates a non-ALTREP vector.
            fn from_iter<T: IntoIterator<Item = &'a $collect_from_type>>(iter: T) -> Self {
                let robj = collect_vector(
                    $sexp,
                    |s| unsafe { extendr_ffi::$r_prefix(s).cast::<$underlying_type>() },
                    iter.into_iter(),
                    |v| <$underlying_type>::from(*v),
                );
                $type { robj }
            }
        }
    };
}

/// Generates `FromIterator` impls that convert each item with the given function.
macro_rules! gen_from_iterator_map {
    (
        vector_type: $type : ident,
        underlying_type: $underlying_type : ty,
        r_prefix: $r_prefix : ident,
        SEXP: $sexp : ident,
        owned: [$($owned : ty => $owned_convert : expr),* $(,)?],
        borrowed: [$($borrowed : ty => $borrowed_convert : expr),* $(,)?] $(,)?
    ) => {
        $(
            impl FromIterator<$owned> for $type {
                fn from_iter<T: IntoIterator<Item = $owned>>(iter: T) -> Self {
                    let robj = collect_vector(
                        $sexp,
                        |s| unsafe { extendr_ffi::$r_prefix(s).cast::<$underlying_type>() },
                        iter.into_iter(),
                        $owned_convert,
                    );
                    $type { robj }
                }
            }
        )*

        $(
            impl<'a> FromIterator<&'a $borrowed> for $type {
                fn from_iter<T: IntoIterator<Item = &'a $borrowed>>(iter: T) -> Self {
                    let robj = collect_vector(
                        $sexp,
                        |s| unsafe { extendr_ffi::$r_prefix(s).cast::<$underlying_type>() },
                        iter.into_iter(),
                        $borrowed_convert,
                    );
                    $type { robj }
                }
            }
        )*
    };
}

pub(in crate::wrapper) use gen_from_iterator_impl;
pub(in crate::wrapper) use gen_from_iterator_map;
pub(in crate::wrapper) use gen_vector_wrapper_impl;
