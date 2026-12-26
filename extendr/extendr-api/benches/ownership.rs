use extendr_api::prelude::*;
use std::{hint::black_box, time::Instant};

const N: i32 = 1_000_000;

fn time(name: &str, f: impl Fn()) {
    let mut runs: Vec<_> = (0..10)
        .map(|_| {
            let start = Instant::now();
            f();
            start.elapsed()
        })
        .collect();
    runs.sort();
    println!("{name}: {} ns per object", runs[5].as_nanos() / N as u128);
}

fn main() {
    extendr_engine::start_r();

    time("create and drop", || {
        for i in 0..N {
            black_box(Robj::from(i));
        }
    });

    let x = Robj::from(1);
    time("clone and drop", || {
        for _ in 0..N {
            black_box(x.clone());
        }
    });

    time("keep alive", || {
        black_box((0..N).map(Robj::from).collect::<Vec<_>>());
    });
}
