// Subject = Photo trait (display step). RealSubject = RealImage (costly load).
// Proxy controls RealImage: loads once on first display, caches afterwards.
// Subject: the contract the gallery depends on.
trait Photo {
    fn display(&mut self);
}

// RealSubject: the expensive file load plus display.
struct RealImage {
    name: String,
}

impl RealImage {
    fn load(name: &str) -> Self {
        println!("[Proxy] Loading {name} from disk...");
        RealImage { name: name.to_string() }
    }

    fn display(&self) {
        println!("[Proxy] Displaying {}", self.name);
    }
}

// Proxy: same display step, with a cached copy of the RealSubject.
struct ImageProxy {
    name: String,
    real: Option<RealImage>,
}

impl Photo for ImageProxy {
    fn display(&mut self) {
        match &self.real {
            None => {
                let real = RealImage::load(&self.name);
                real.display();
                self.real = Some(real);
            }
            Some(_) => {
                println!("[Proxy] Displaying {} (from cache)", self.name);
            }
        }
    }
}

fn main() {
    // Client (Gallery) displays through the Proxy contract twice.
    let mut photo = ImageProxy { name: "photo.png".to_string(), real: None };
    photo.display();
    photo.display();
}
