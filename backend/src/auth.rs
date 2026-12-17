use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use base64::Engine;
use hmac::{Hmac, Mac};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

type HmacSha256 = Hmac<Sha256>;

const HEADER_B64: &str = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"; // {"alg":"HS256","typ":"JWT"}

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Claims {
    pub sub: i64,
    pub usuario: String,
    pub exp: i64,
}

pub fn b64(data: &[u8]) -> String {
    URL_SAFE_NO_PAD.encode(data)
}

pub fn hash_password(usuario: &str, password: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(b"forno-urbano-v1:");
    hasher.update(usuario.as_bytes());
    hasher.update(b":");
    hasher.update(password.as_bytes());
    let out = hasher.finalize();
    let mut hex = String::with_capacity(64);
    for b in out {
        hex.push_str(&format!("{:02x}", b));
    }
    hex
}

pub fn sign_token(claims: &Claims, secret: &str) -> String {
    let payload = b64(&serde_json::to_vec(claims).unwrap_or_default());
    let signing_input = format!("{HEADER_B64}.{payload}");
    let mut mac = HmacSha256::new_from_slice(secret.as_bytes()).expect("hmac key");
    mac.update(signing_input.as_bytes());
    let sig = b64(&mac.finalize().into_bytes());
    format!("{signing_input}.{sig}")
}

pub fn verify_token(token: &str, secret: &str) -> Option<Claims> {
    let mut parts = token.split('.');
    let header = parts.next()?;
    let payload = parts.next()?;
    let sig = parts.next()?;
    if parts.next().is_some() || header != HEADER_B64 {
        return None;
    }
    let signing_input = format!("{header}.{payload}");
    let mut mac = HmacSha256::new_from_slice(secret.as_bytes()).ok()?;
    mac.update(signing_input.as_bytes());
    let expected = mac.finalize().into_bytes();
    let got = URL_SAFE_NO_PAD.decode(sig).ok()?;
    if expected.as_slice() != got.as_slice() {
        return None;
    }
    let payload_bytes = URL_SAFE_NO_PAD.decode(payload).ok()?;
    let claims: Claims = serde_json::from_slice(&payload_bytes).ok()?;
    let now = (worker::Date::now().as_millis() as i64) / 1000;
    if claims.exp < now {
        return None;
    }
    Some(claims)
}

pub fn now_secs() -> i64 {
    (worker::Date::now().as_millis() as i64) / 1000
}

pub fn random_code(len: usize) -> String {
    const CHARS: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    let mut out = String::with_capacity(len);
    for _ in 0..len {
        let r = js_sys::Math::random();
        let idx = ((r * CHARS.len() as f64) as usize) % CHARS.len();
        out.push(CHARS[idx] as char);
    }
    out
}
