struct P { x: i64, y: i64 }
fn main() {
    let mut total = 0;
    for round in 0..100 {
        let mut v = Vec::new();
        for i in 0..100000 { v.push(P { x: i, y: round }); }
        for p in &v { total += p.x + p.y; }
    }
    println!("{}", total);
}
