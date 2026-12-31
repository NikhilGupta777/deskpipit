//! MyDesk device lock.
//!
//! A computer accepts a session only from a phone whose Ed25519 public key was approved on that
//! computer. RustDesk's id whitelist compares an id the peer reports about itself, so it cannot
//! prove which device is calling; here the phone signs a fresh challenge with a private key that
//! never leaves it.
//!
//! The approved list lives next to the installed program (Program Files) or in /etc, which only an
//! administrator can write, so approving a phone needs a UAC / root prompt on the computer itself.
//! Every failure to read or parse it means "nobody is approved".

use hbb_common::{
    anyhow::anyhow,
    bail, get_time,
    sodiumoxide::crypto::sign,
    ResultType,
};
use serde_derive::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::path::{Path, PathBuf};

pub const APP_NAME: &str = "MyDesk";
const DOMAIN: &[u8] = b"mydesk-device-proof-v1";
const PAIRING_MS: i64 = 5 * 60 * 1000;
const MAX_PHONES: usize = 5;
pub const CHALLENGE_LEN: usize = 32;

pub const ERR_NOT_APPROVED: &str = "This phone is not approved on this computer";
pub const ERR_INSECURE: &str = "The connection could not be verified as secure";
pub const ERR_NO_2FA: &str = "Set up Google Authenticator on this computer first";

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Phone {
    pub key: String,
    /// Short form of `key`, shown on both devices and used to remove the phone.
    #[serde(default)]
    pub code: String,
    pub name: String,
    pub added: i64,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct Approved {
    #[serde(default)]
    pub phones: Vec<Phone>,
    /// Milliseconds since the epoch until which one new phone may enrol; 0 when closed.
    #[serde(default)]
    pub pairing_until: i64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Decision {
    Approved,
    /// The proof is valid and the owner opened pairing. Enrol only after password and 2FA.
    MayPair,
    Denied,
}

fn transcript(challenge: &str, host_id: &str, pk: &[u8]) -> Vec<u8> {
    let mut out = Vec::new();
    for part in [DOMAIN, challenge.as_bytes(), host_id.as_bytes(), pk] {
        out.extend_from_slice(&(part.len() as u32).to_le_bytes());
        out.extend_from_slice(part);
    }
    out
}

/// Phone side: proves possession of `sk` for this challenge and this computer only.
pub fn prove(challenge: &str, host_id: &str, sk: &[u8], pk: &[u8]) -> Option<Vec<u8>> {
    if challenge.len() < CHALLENGE_LEN {
        return None;
    }
    let sk = sign::SecretKey::from_slice(sk)?;
    Some(
        sign::sign_detached(&transcript(challenge, host_id, pk), &sk)
            .as_ref()
            .to_vec(),
    )
}

pub fn verify(challenge: &str, host_id: &str, pk: &[u8], sig: &[u8]) -> bool {
    if challenge.len() < CHALLENGE_LEN {
        return false;
    }
    let Some(key) = sign::PublicKey::from_slice(pk) else {
        return false;
    };
    let Ok(sig) = sign::Signature::from_bytes(sig) else {
        return false;
    };
    sign::verify_detached(&sig, &transcript(challenge, host_id, pk), &key)
}

pub fn fingerprint(pk: &[u8]) -> String {
    let hex: String = Sha256::digest(pk)
        .iter()
        .take(8)
        .map(|b| format!("{b:02X}"))
        .collect();
    hex.as_bytes()
        .chunks(4)
        .map(|c| String::from_utf8_lossy(c).to_string())
        .collect::<Vec<_>>()
        .join("-")
}

impl Approved {
    pub fn is_approved(&self, pk: &[u8]) -> bool {
        let key = crate::encode64(pk);
        self.phones.iter().any(|p| p.key == key)
    }

    fn pairing_open(&self, now: i64) -> bool {
        // The upper bound stops a clock set back from leaving pairing open for longer.
        self.pairing_until > now
            && self.pairing_until - now <= PAIRING_MS
            && self.phones.len() < MAX_PHONES
    }

    pub fn decide(
        &self,
        challenge: &str,
        host_id: &str,
        pk: &[u8],
        sig: &[u8],
        now: i64,
    ) -> Decision {
        if !verify(challenge, host_id, pk, sig) {
            Decision::Denied
        } else if self.is_approved(pk) {
            Decision::Approved
        } else if self.pairing_open(now) {
            Decision::MayPair
        } else {
            Decision::Denied
        }
    }

    /// Adds the phone and closes pairing, so one window admits one phone.
    fn enrol(&mut self, pk: &[u8], name: &str, now: i64) -> bool {
        if self.is_approved(pk) {
            return true;
        }
        if !self.pairing_open(now) {
            return false;
        }
        self.phones.push(Phone {
            key: crate::encode64(pk),
            code: fingerprint(pk),
            name: name.chars().filter(|c| !c.is_control()).take(64).collect(),
            added: now,
        });
        self.pairing_until = 0;
        true
    }

    fn remove(&mut self, fp: &str) -> bool {
        let before = self.phones.len();
        self.phones.retain(|p| {
            crate::decode64(&p.key).map_or(false, |k| !fingerprint(&k).eq_ignore_ascii_case(fp))
        });
        before != self.phones.len()
    }
}

fn path() -> ResultType<PathBuf> {
    #[cfg(windows)]
    {
        // A copy run from Downloads has a folder that any program can write, so only the
        // installed one keeps a list.
        if !crate::platform::is_installed() {
            bail!("Install {APP_NAME} first");
        }
        let exe = std::env::current_exe()?;
        Ok(exe
            .parent()
            .ok_or_else(|| anyhow!("No program folder"))?
            .join("approved-phones.json"))
    }
    #[cfg(not(windows))]
    Ok(PathBuf::from("/etc/mydesk/approved-phones.json"))
}

fn load_from(path: &Path) -> Approved {
    match std::fs::read(path) {
        Ok(data) => serde_json::from_slice(&data).unwrap_or_else(|e| {
            hbb_common::log::error!("Approved phone list is unreadable, denying everyone: {e}");
            Default::default()
        }),
        Err(_) => Default::default(),
    }
}

fn save_to(path: &Path, list: &Approved) -> ResultType<()> {
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    let tmp = path.with_extension("json.tmp");
    std::fs::write(&tmp, serde_json::to_vec_pretty(list)?)?;
    std::fs::rename(&tmp, path)?;
    Ok(())
}

pub fn load() -> Approved {
    path().map(|p| load_from(&p)).unwrap_or_default()
}

lazy_static::lazy_static! {
    static ref ENROL: std::sync::Mutex<()> = Default::default();
}

pub fn enrol(pk: &[u8], name: &str) -> bool {
    let _one_at_a_time = ENROL.lock().unwrap();
    let Ok(path) = path() else {
        return false;
    };
    let mut list = load_from(&path);
    if !list.enrol(pk, name, get_time()) {
        return false;
    }
    match save_to(&path, &list) {
        Ok(()) => true,
        Err(e) => {
            hbb_common::log::error!("Could not save the approved phone: {e}");
            false
        }
    }
}

/// `--pair-phone`, `--list-phones`, `--remove-phone <fingerprint>`, `--block-all-phones`.
/// Writing fails without administrator rights, which is the check.
pub fn command(args: &[String]) -> Option<String> {
    fn edit(f: impl FnOnce(&mut Approved) -> ResultType<String>) -> String {
        let run = || -> ResultType<String> {
            let path = path()?;
            let mut list = load_from(&path);
            let text = f(&mut list)?;
            save_to(&path, &list)
                .map_err(|e| anyhow!("Administrator rights are required ({e})"))?;
            Ok(text)
        };
        run().unwrap_or_else(|e| e.to_string())
    }
    Some(match args.first()?.as_str() {
        "--pair-phone" => edit(|l| {
            if l.phones.len() >= MAX_PHONES {
                bail!("{MAX_PHONES} phones are approved already. Remove one first.");
            }
            l.pairing_until = get_time() + PAIRING_MS;
            Ok("Pairing is open for 5 minutes, for one phone.".to_owned())
        }),
        "--block-all-phones" => edit(|l| {
            *l = Default::default();
            Ok("All phones are removed.".to_owned())
        }),
        "--remove-phone" => {
            let fp = args.get(1).cloned().unwrap_or_default();
            edit(|l| {
                if !l.remove(&fp) {
                    bail!("No approved phone has the code {fp}");
                }
                Ok("Phone removed.".to_owned())
            })
        }
        "--list-phones" => {
            let list = load();
            if list.phones.is_empty() {
                "No phone is approved.".to_owned()
            } else {
                list.phones
                    .iter()
                    .filter_map(|p| {
                        Some(format!(
                            "{}  {}",
                            fingerprint(&crate::decode64(&p.key).ok()?),
                            p.name
                        ))
                    })
                    .collect::<Vec<_>>()
                    .join("\n")
            }
        }
        _ => return None,
    })
}

/// Settings the user, other programs and a remote session cannot change.
pub fn apply_policy() {
    use hbb_common::config::*;
    *hbb_common::config::APP_NAME.write().unwrap() = crate::device_lock::APP_NAME.to_owned();

    // A phone only controls and a computer is only controlled. A computer that is broken into
    // therefore has no way to open a session to the phone or to another computer.
    let direction = if cfg!(any(target_os = "android", target_os = "ios")) {
        "outgoing"
    } else {
        "incoming"
    };
    HARD_SETTINGS
        .write()
        .unwrap()
        .insert("conn-type".to_owned(), direction.to_owned());

    let mut locked = vec![
        ("approve-mode", "password"),
        ("verification-method", "use-permanent-password"),
        ("enable-trusted-devices", "N"),
        ("allow-remote-config-modification", "N"),
        ("direct-server", "N"),
        ("enable-tunnel", "N"),
        ("enable-lan-discovery", "N"),
        ("allow-insecure-tls-fallback", "N"),
        // The stock updater would replace this build with an unlocked one.
        ("allow-auto-update", "N"),
    ];
    // Set when the installers are built, so another program cannot point them elsewhere.
    for (key, value) in [
        ("custom-rendezvous-server", option_env!("MYDESK_SERVER")),
        ("relay-server", option_env!("MYDESK_SERVER")),
        ("key", option_env!("MYDESK_SERVER_KEY")),
    ] {
        if let Some(value) = value.map(str::trim).filter(|v| !v.is_empty()) {
            locked.push((key, value));
        }
    }
    let mut overwrite = OVERWRITE_SETTINGS.write().unwrap();
    for (k, v) in locked {
        overwrite.insert(k.to_owned(), v.to_owned());
    }
    drop(overwrite);

    // Off until the owner turns them on.
    let mut defaults = DEFAULT_SETTINGS.write().unwrap();
    for k in ["enable-terminal", "enable-camera"] {
        defaults.insert(k.to_owned(), "N".to_owned());
    }
    drop(defaults);

    // On the phone, so a computer that is broken into cannot read what the phone copies, such as
    // a one-time code. It can be turned on for a session from its menu.
    #[cfg(any(target_os = "android", target_os = "ios"))]
    DEFAULT_DISPLAY_SETTINGS
        .write()
        .unwrap()
        .insert("disable_clipboard".to_owned(), "Y".to_owned());

    let mut local = OVERWRITE_LOCAL_SETTINGS.write().unwrap();
    for k in ["enable-check-update", "allow-auto-update"] {
        local.insert(k.to_owned(), "N".to_owned());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const C: &str = "abcdefghijklmnopqrstuvwxyz012345";
    const HOST: &str = "418205736";

    fn keys() -> (Vec<u8>, Vec<u8>) {
        let (pk, sk) = sign::gen_keypair();
        (pk.0.to_vec(), sk.0.to_vec())
    }
    fn approved(pk: &[u8]) -> Approved {
        Approved {
            phones: vec![Phone {
                key: crate::encode64(pk),
                code: fingerprint(pk),
                name: "Android".into(),
                added: 1,
            }],
            pairing_until: 0,
        }
    }

    #[test]
    fn approved_phone_is_admitted() {
        let (pk, sk) = keys();
        let sig = prove(C, HOST, &sk, &pk).unwrap();
        assert_eq!(approved(&pk).decide(C, HOST, &pk, &sig, 10), Decision::Approved);
    }

    #[test]
    fn stranger_is_denied_even_with_a_valid_signature() {
        let (pk, _) = keys();
        let (other_pk, other_sk) = keys();
        let sig = prove(C, HOST, &other_sk, &other_pk).unwrap();
        assert_eq!(approved(&pk).decide(C, HOST, &other_pk, &sig, 10), Decision::Denied);
    }

    #[test]
    fn copying_the_public_key_is_not_enough() {
        let (pk, _) = keys();
        let (_, thief_sk) = keys();
        let sig = prove(C, HOST, &thief_sk, &pk).unwrap();
        assert_eq!(approved(&pk).decide(C, HOST, &pk, &sig, 10), Decision::Denied);
        assert_eq!(approved(&pk).decide(C, HOST, &pk, &[], 10), Decision::Denied);
        assert_eq!(approved(&pk).decide(C, HOST, &[], &[], 10), Decision::Denied);
    }

    #[test]
    fn proof_cannot_be_replayed_or_moved_to_another_computer() {
        let (pk, sk) = keys();
        let sig = prove(C, HOST, &sk, &pk).unwrap();
        let next = "ABCDEFGHIJKLMNOPQRSTUVWXYZ012345";
        assert_eq!(approved(&pk).decide(next, HOST, &pk, &sig, 10), Decision::Denied);
        assert_eq!(approved(&pk).decide(C, "999999999", &pk, &sig, 10), Decision::Denied);
    }

    #[test]
    fn short_challenge_is_refused_on_both_sides() {
        let (pk, sk) = keys();
        assert!(prove("abc123", HOST, &sk, &pk).is_none());
        assert!(!verify("abc123", HOST, &pk, &[0; 64]));
    }

    #[test]
    fn pairing_admits_one_phone_then_closes() {
        let (a, a_sk) = keys();
        let (b, _) = keys();
        let mut list = Approved {
            pairing_until: 1000 + PAIRING_MS,
            ..Default::default()
        };
        let sig = prove(C, HOST, &a_sk, &a).unwrap();
        assert_eq!(list.decide(C, HOST, &a, &sig, 1000), Decision::MayPair);
        assert!(list.enrol(&a, "First", 1000));
        assert!(!list.enrol(&b, "Second", 1001));
        assert!(list.is_approved(&a) && !list.is_approved(&b));
    }

    #[test]
    fn pairing_expires_and_ignores_far_future_times() {
        let (pk, _) = keys();
        let mut list = Approved {
            pairing_until: 500,
            ..Default::default()
        };
        assert!(!list.enrol(&pk, "Late", 501));
        list.pairing_until = i64::MAX;
        assert!(!list.enrol(&pk, "Forever", 501));
    }

    #[test]
    fn broken_or_missing_list_approves_nobody() {
        let dir = std::env::temp_dir().join(format!("mydesk-{}", uuid::Uuid::new_v4()));
        let file = dir.join("approved-phones.json");
        let (pk, _) = keys();
        assert!(!load_from(&file).is_approved(&pk));
        save_to(&file, &approved(&pk)).unwrap();
        assert!(load_from(&file).is_approved(&pk));
        std::fs::write(&file, b"{broken").unwrap();
        assert!(!load_from(&file).is_approved(&pk));
        std::fs::remove_dir_all(dir).ok();
    }

    #[test]
    fn removed_phone_is_denied() {
        let (pk, sk) = keys();
        let mut list = approved(&pk);
        assert!(list.remove(&fingerprint(&pk)));
        let sig = prove(C, HOST, &sk, &pk).unwrap();
        assert_eq!(list.decide(C, HOST, &pk, &sig, 10), Decision::Denied);
    }

    #[test]
    fn policy_cannot_be_overridden_by_saved_options() {
        apply_policy();
        assert!(hbb_common::config::is_incoming_only());
        let get = hbb_common::config::Config::get_option;
        assert_eq!(get("approve-mode"), "password");
        assert_eq!(get("enable-trusted-devices"), "N");
        assert_eq!(get("direct-server"), "N");
        hbb_common::config::Config::set_option("direct-server".into(), "Y".into());
        assert_eq!(get("direct-server"), "N");

        // These are process-wide; the other tests expect upstream's.
        use hbb_common::config::*;
        OVERWRITE_SETTINGS.write().unwrap().clear();
        DEFAULT_SETTINGS.write().unwrap().clear();
        OVERWRITE_LOCAL_SETTINGS.write().unwrap().clear();
        HARD_SETTINGS.write().unwrap().clear();
        *hbb_common::config::APP_NAME.write().unwrap() = "RustDesk".to_owned();
    }
}
