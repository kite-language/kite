fn main() {
    let n = 20_000_000usize;
    let mut v: Vec<i64> = Vec::new();
    for _ in 0..n { v.push(0); }
    let mut count = 0;
    for i in 2..n {
        if v[i] == 0 {
            count += 1;
            let mut j = i * i;
            while j < n { v[j] = 1; j += i; }
        }
    }
    println!("{}", count);
}
