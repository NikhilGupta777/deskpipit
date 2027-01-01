// Shared by the build script and its standalone regression tests.
pub fn validate(host: &str, key: &str, require_private: &str) -> Result<(), &'static str> {
    if !matches!(require_private, "" | "0" | "1") {
        return Err("MYDESK_REQUIRE_PRIVATE must be 0 or 1");
    }
    if host.is_empty() && key.is_empty() && require_private != "1" {
        return Ok(());
    }
    if host.is_empty() || key.is_empty() {
        return Err("Provide both MYDESK_SERVER and MYDESK_SERVER_KEY");
    }
    let valid_host = if host.bytes().all(|b| b.is_ascii_digit() || b == b'.') {
        host.parse::<std::net::Ipv4Addr>()
            .is_ok_and(|ip| !ip.is_unspecified() && !ip.is_multicast() && !ip.is_broadcast())
    } else {
        host.len() <= 253
            && host.split('.').all(|s| {
                (1..=63).contains(&s.len())
                    && !s.starts_with('-')
                    && !s.ends_with('-')
                    && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-')
            })
    };
    if !valid_host {
        return Err("Use a DNS name or IPv4 address without scheme, port or path");
    }
    // The public key file contains 32 bytes in standard padded Base64.
    if key.len() != 44
        || !key.ends_with('=')
        || !key.as_bytes()[..43]
            .iter()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'+' | b'/'))
        || !b"AEIMQUYcgkosw048".contains(&key.as_bytes()[42])
        || key.starts_with(&"A".repeat(43))
    {
        return Err("Use the single line from id_ed25519.pub");
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    const KEY: &str = "AQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=";
    #[test]
    fn public_only_if_permitted() {
        assert!(validate("", "", "").is_ok());
        assert!(validate("", "", "1").is_err());
        assert!(validate("", "", "true").is_err());
    }
    #[test]
    fn paired_fields() {
        assert!(validate("host", "", "").is_err());
        assert!(validate("", KEY, "").is_err());
    }
    #[test]
    fn supported_hosts() {
        for h in ["10.10.0.2", "my-desk.example.com"] {
            assert!(validate(h, KEY, "1").is_ok());
        }
    }
    #[test]
    fn invalid_hosts() {
        for h in [
            "https://host",
            "host:21116",
            "10.0.0.999",
            "bad..name",
            " host",
            "0.0.0.0",
            "x/y",
        ] {
            assert!(validate(h, KEY, "").is_err());
        }
    }
    #[test]
    fn reject_malformed_keys() {
        for k in [
            "not-a-key",
            &"A".repeat(88),
            &"A".repeat(44),
            &format!("{}=", "A".repeat(43)),
            &format!("{}=", "B".repeat(43)),
        ] {
            assert!(validate("host", k, "").is_err());
        }
    }
}
