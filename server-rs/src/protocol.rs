use serde_json::Value;
use unicode_normalization::UnicodeNormalization;
pub const VERSION: u64 = 1;

pub fn decode(bytes: &[u8]) -> Result<Value, &'static str> {
    if bytes.len() > 4096 {
        return Err("Message too large.");
    }
    let mut m: Value = serde_json::from_slice(bytes.strip_suffix(&[0]).unwrap_or(bytes))
        .map_err(|_| "Invalid JSON.")?;
    // GameMaker serializes integral real values as 1.0 and sometimes 1.000000.
    fn normalize(x: &mut Value) {
        match x {
            Value::Number(n) if n.is_f64() => {
                let v = n.as_f64().unwrap();
                if v.fract() == 0. && v.abs() <= 9007199254740991. {
                    *x = Value::from(v as i64);
                }
            }
            Value::Array(a) => a.iter_mut().for_each(normalize),
            Value::Object(o) => o.values_mut().for_each(normalize),
            _ => (),
        }
    }
    normalize(&mut m);
    if !m["t"].is_string() {
        return Err("Missing message type.");
    }
    let handshake = matches!(
        m["t"].as_str(),
        Some("hello" | "discord_start" | "discord_signout")
    );
    if (handshake || m.get("v").is_some()) && m["v"].as_u64() != Some(VERSION) {
        return Err("Rust server needs protocol v1. Update Neon Harbor.");
    }
    Ok(m)
}
pub fn clean(v: &Value, n: usize) -> String {
    v.as_str().unwrap_or_default().nfkc().map(|c| if c.is_control() || matches!(c,'<'|'>'|'\u{200B}'|'\u{FEFF}'|'\u{202A}'..='\u{202E}'|'\u{2066}'..='\u{2069}'){' '}else{c})
    .collect::<String>().split_whitespace().collect::<Vec<_>>().join(" ").chars().take(n).collect()
}
pub fn allowed(s: &str) -> bool {
    let text = s.to_lowercase();
    if text.is_empty()
        || ["https:", "http:", "www.", "discord.gg", "kill yourself"]
            .iter()
            .any(|x| text.contains(x))
    {
        return false;
    }
    let extra = std::env::var("CHAT_BLOCKED_WORDS")
        .unwrap_or_default()
        .to_lowercase();
    !text
        .split(|c: char| !c.is_alphanumeric())
        .filter(|x| !x.is_empty())
        .any(|word| {
            matches!(word, "kys" | "fuck" | "shit" | "cunt" | "bitch" | "asshole")
                || extra.split(',').any(|w| w.trim() == word)
        })
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn wire() {
        assert_eq!(
            decode(b"{\"t\":\"hello\",\"v\":1}\0").unwrap()["t"],
            "hello"
        );
        for m in [
            b"[".as_slice(),
            b"[]",
            b"null",
            b"{\"t\":1}",
            b"{\"t\":\"hello\"}",
            b"{\"t\":\"discord_start\"}",
            b"{\"t\":\"discord_signout\"}",
            b"{\"t\":\"hello\",\"v\":2}",
            b"\xff",
            &[32; 4097],
        ] {
            assert!(decode(m).is_err());
        }
    }
    #[test]
    fn unicode() {
        assert_eq!(clean(&Value::from("  Cafe\u{301}\n星 >灯"), 7), "Café 星 ");
        assert!(!allowed("https://blocked.invalid"));
        assert!(allowed("Mañana, Åsa!"));
    }
}
