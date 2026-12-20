// Задача 4. Одноколейный мост.
// Сборка: rustc --edition=2021 src/main.rs -o bridge
// Запуск: ./bridge 5 5 3 100

use std::env;
use std::process;
use std::sync::{Arc, Condvar, Mutex};
use std::thread;
use std::time::Duration;

// Индекс 0 — машины с запада, индекс 1 — с востока.
const LABEL: [&str; 2] = ["W", "E"];
const ARROW: [&str; 2] = ["→", "←"];

struct State {
    waiting: [usize; 2],
    on_bridge: [usize; 2],
    turn: usize,
    admitted: usize, // Сколько машин уже въехало в текущей партии.
    crossed: usize,
    peak: usize,
}

struct Bridge {
    capacity: usize,
    state: Mutex<State>,
    changed: Condvar,
}

impl Bridge {
    fn new(cars: [usize; 2], capacity: usize) -> Self {
        // Обе очереди известны заранее. Если есть машины с запада, они едут первыми.
        Self {
            capacity,
            state: Mutex::new(State {
                waiting: cars,
                on_bridge: [0, 0],
                turn: if cars[0] > 0 { 0 } else { 1 },
                admitted: 0,
                crossed: 0,
                peak: 0,
            }),
            changed: Condvar::new(),
        }
    }

    fn cross(&self, side: usize, id: usize, travel: Duration) {
        let other = 1 - side;
        let name = format!("{}{}", LABEL[side], id);

        {
            let mut state = self.state.lock().unwrap();
            // При пробуждении заново проверяем направление и размер партии.
            while state.turn != side || state.admitted == self.capacity {
                state = self.changed.wait(state).unwrap();
            }

            assert_eq!(state.on_bridge[other], 0);
            state.waiting[side] -= 1;
            state.admitted += 1;
            state.on_bridge[side] += 1;
            assert!(state.on_bridge[side] <= self.capacity);
            state.peak = state.peak.max(state.on_bridge[side]);

            println!(
                "Машина {name} въехала (на мосту: {}, направление {})",
                state.on_bridge[side], ARROW[side]
            );
        }

        // Мьютекс освобождён, поэтому несколько машин могут ехать одновременно.
        thread::sleep(travel);

        let mut state = self.state.lock().unwrap();
        state.on_bridge[side] -= 1;
        state.crossed += 1;
        println!("Машина {name} съехала");

        // Съезд машины освобождает место, но размер партии остаётся прежним.
        // Когда вся партия съехала, приоритет получает встречная очередь.
        let batch_full = state.admitted == self.capacity || state.waiting[side] == 0;
        if batch_full && state.on_bridge[side] == 0 {
            if state.waiting[other] > 0 {
                state.turn = other;
            }
            state.admitted = 0;
            self.changed.notify_all();
        }
    }
}

fn parse_args() -> Option<([usize; 2], usize, Duration)> {
    let mut args = env::args().skip(1);
    let west = args.next()?.parse::<usize>().ok()?;
    let east = args.next()?.parse::<usize>().ok()?;
    let capacity = args.next()?.parse::<usize>().ok()?;
    let millis = args.next()?.parse::<u64>().ok()?;
    if capacity == 0 || args.next().is_some() {
        return None;
    }
    west.checked_add(east)?;
    Some(([west, east], capacity, Duration::from_millis(millis)))
}

fn main() {
    let Some((cars, capacity, travel)) = parse_args() else {
        eprintln!("Запуск: bridge <машин с запада> <машин с востока> <вместимость> <время, мс>");
        eprintln!("Нужны целые неотрицательные числа. Вместимость должна быть больше нуля.");
        process::exit(1);
    };

    let bridge = Arc::new(Bridge::new(cars, capacity));
    let mut handles = Vec::new();

    for (side, &count) in cars.iter().enumerate() {
        for id in 1..=count {
            let bridge = Arc::clone(&bridge);
            let handle = thread::Builder::new()
                .spawn(move || bridge.cross(side, id, travel))
                .unwrap_or_else(|err| {
                    eprintln!("Не удалось создать поток для машины: {err}");
                    process::exit(1);
                });
            handles.push(handle);
        }
    }

    for handle in handles {
        handle.join().unwrap();
    }

    let state = bridge.state.lock().unwrap();
    let total = cars[0] + cars[1];
    assert_eq!(state.crossed, total);
    println!("Проехало {} из {total}", state.crossed);
    println!("Одновременно двух направлений на мосту не было");
    println!("Максимум машин на мосту: {}", state.peak);
}
