// ---- use ----
use extendr_api::{dots::Dots, prelude::*, Result};

// ---- count_dots ----
/// @export
#[extendr]
fn count_dots(dots: Dots) -> usize {
    dots.len()
}

// ---- bullet_list_type ----
#[derive(Debug, Clone)]
pub struct BulletList(Strings);

impl TryFrom<&Robj> for BulletList {
    type Error = Error;

    fn try_from(robj: &Robj) -> Result<Self> {
        if !robj.inherits("bullet_list") {
            return Err(Error::TypeMismatch(robj.clone()));
        }
        Ok(BulletList(Strings::try_from(robj)?))
    }
}

impl TryFrom<Robj> for BulletList {
    type Error = Error;

    fn try_from(robj: Robj) -> Result<Self> {
        Self::try_from(&robj)
    }
}

impl From<BulletList> for Robj {
    fn from(x: BulletList) -> Self {
        x.0.into()
    }
}

// ---- bullet_list ----
/// @export
#[extendr]
fn bullet_list(dots: Dots) -> Result<BulletList> {
    let mut items = dots
        .into_iter()
        .map(|dot| {
            let dotv = dot.value().ok().flatten();

            match dotv {
                Some(v) => Rstr::try_from(v).unwrap_or(Rstr::na()),
                None => Rstr::na(),
            }
        })
        .collect::<Strings>();

    items.set_class(["bullet_list"])?;
    Ok(BulletList(items))
}

// ---- print_bullet_list ----
/// @export
#[extendr(invisible, r_name = "print.bullet_list")]
fn print_bullet_list(x: BulletList, dots: Dots) -> Result<BulletList> {
    let width = match dots.get("width") {
        Some(dot) => dot.value()?.map(|w| usize::try_from(&w)).transpose()?,
        None => None,
    };
    let symbol = match dots.get("symbol") {
        Some(dot) => dot.value()?.map(String::try_from).transpose()?,
        None => None,
    }
    .unwrap_or_else(|| "•".to_string());

    for item in x.0.iter() {
        let text: String = if item.is_na() {
            "NA".to_string()
        } else {
            match width {
                Some(width) => item.chars().take(width).collect(),
                None => item.to_string(),
            }
        };
        rprintln!("{symbol} {text}");
    }
    Ok(x)
}

// ---- module ----
extendr_module! {
    mod dots;
    fn count_dots;
    fn bullet_list;
    fn print_bullet_list;
}
