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

pub fn pinned_server() -> Option<&'static str> {
    option_env!("MYDESK_SERVER").filter(|host| !host.is_empty())
}
const DOMAIN: &[u8] = b"mydesk-device-proof-v1";
const PAIRING_MS: i64 = 5 * 60 * 1000;
const MAX_PHONES: usize = 5;
/// Where people get the source. Set `MYDESK_SOURCE_URL` when building; without it the apps show
/// the licence and no link.
pub const SOURCE_URL: &str = match option_env!("MYDESK_SOURCE_URL") {
    Some(url) => url,
    None => "",
};
pub const CHALLENGE_LEN: usize = 32;

pub const ERR_NOT_APPROVED: &str = "This phone is not approved on this computer";
pub const ERR_INSECURE: &str = "The connection could not be verified as secure";
pub const ERR_LOCKED: &str = "Too many wrong attempts from this phone. Try again in 15 minutes";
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
    /// Until when the password and the Google Authenticator secret may be replaced.
    #[serde(default)]
    pub security_until: i64,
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
        window_open(self.pairing_until, now) && self.phones.len() < MAX_PHONES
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
            name: clean(name),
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

#[cfg(test)]
lazy_static::lazy_static! {
    static ref TEST_PATH: std::sync::Mutex<Option<PathBuf>> = Default::default();
}

/// A name comes from the other side. Characters that hide or reorder text are dropped, so it
/// cannot be made to look like another phone or like part of the window.
fn clean(name: &str) -> String {
    name.chars()
        .filter(|c| {
            !c.is_control()
                && !matches!(*c as u32, 0x200B..=0x200F | 0x202A..=0x202E | 0x2060..=0x206F | 0xFEFF)
        })
        .take(40)
        .collect::<String>()
        .trim()
        .to_owned()
}

fn window_open(until: i64, now: i64) -> bool {
    until > now && until.saturating_sub(now) <= PAIRING_MS
}

fn path() -> ResultType<PathBuf> {
    #[cfg(test)]
    if let Some(path) = TEST_PATH.lock().unwrap().clone() {
        return Ok(path);
    }
    #[cfg(windows)]
    {
        // A copy run from Downloads has a folder that any program can write, so only the
        // installed one keeps a list, even while another copy is installed.
        if !crate::platform::windows::is_cur_exe_the_installed() {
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

/// For the window: names, codes and the seconds left for pairing. No keys.
pub fn summary() -> String {
    let list = load();
    let phones: Vec<_> = list
        .phones
        .iter()
        .map(|p| serde_json::json!({ "name": p.name, "code": p.code }))
        .collect();
    let now = get_time();
    let left = if list.pairing_open(now) {
        (list.pairing_until - now + 999) / 1000
    } else {
        0
    };
    serde_json::json!({
        "phones": phones,
        "left": left,
        "security": window_open(list.security_until, now),
        "events": path().map(|p| load_events(&p)).unwrap_or_default(),
    })
    .to_string()
}

const MAX_EVENTS: usize = 30;
const LOCK_AFTER: u32 = 5;
const LOCK_MS: i64 = 15 * 60 * 1000;
const CODE_LIFE_MS: i64 = 120 * 1000;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Event {
    pub at: i64,
    pub name: String,
    pub text: String,
    /// True for a sign-in, false for a refusal.
    pub ok: bool,
    pub count: u32,
}

fn events_path(list: &Path) -> PathBuf {
    list.with_file_name("sign-ins.json")
}

fn load_events(list: &Path) -> Vec<Event> {
    std::fs::read(events_path(list))
        .ok()
        .and_then(|d| serde_json::from_slice(&d).ok())
        .unwrap_or_default()
}

/// Repeats within a minute become one line, so a stranger who keeps trying cannot push the
/// owner's own entries out or fill the disk. Returns whether a write is worth it.
fn add_event(events: &mut Vec<Event>, name: &str, text: &str, ok: bool, now: i64) -> bool {
    if let Some(last) = events.first_mut() {
        // Strangers can change their name on every try, so a refusal merges on its reason alone.
        if last.ok == ok && last.text == text && (!ok || last.name == name) && now - last.at < 60_000
        {
            last.count = last.count.saturating_add(1);
            // Written at 2, 4, 8 and so on.
            return last.count.is_power_of_two();
        }
    }
    events.insert(
        0,
        Event {
            at: now,
            name: name.to_owned(),
            text: text.to_owned(),
            ok,
            count: 1,
        },
    );
    events.truncate(MAX_EVENTS);
    true
}

lazy_static::lazy_static! {
    static ref EVENTS: std::sync::Mutex<Option<Vec<Event>>> = Default::default();
    static ref WRONG: std::sync::Mutex<std::collections::HashMap<Vec<u8>, (u32, i64)>> = Default::default();
    static ref SESSIONS: std::sync::Mutex<Vec<(u64, Vec<u8>)>> = Default::default();
    static ref USED_CODES: std::sync::Mutex<Vec<(String, i64)>> = Default::default();
}

pub fn record(name: &str, text: &str, ok: bool) {
    let Ok(path) = path() else {
        return;
    };
    let mut guard = EVENTS.lock().unwrap();
    let events = guard.get_or_insert_with(|| load_events(&path));
    if add_event(events, &clean(name), text, ok, get_time()) {
        if let Ok(data) = serde_json::to_vec(events) {
            std::fs::write(events_path(&path), data).ok();
        }
    }
}

/// Wrong passwords and codes are counted per phone key. Counting per address, as upstream does,
/// lets a stolen phone go on guessing by changing networks.
pub fn wrong_attempt(pk: &[u8]) {
    count_wrong(&mut WRONG.lock().unwrap(), pk, get_time());
}

fn count_wrong(map: &mut std::collections::HashMap<Vec<u8>, (u32, i64)>, pk: &[u8], now: i64) {
    let entry = map.entry(pk.to_vec()).or_insert((0, 0));
    entry.0 += 1;
    if entry.0 >= LOCK_AFTER {
        *entry = (0, now + LOCK_MS);
    }
}

pub fn is_locked(pk: &[u8]) -> bool {
    WRONG
        .lock()
        .unwrap()
        .get(pk)
        .map_or(false, |(_, until)| *until > get_time())
}

pub fn clear_wrong(pk: &[u8]) {
    WRONG.lock().unwrap().remove(pk);
}

/// Remembers which phone gave the code for a session. Zero is what a client that sends no
/// session id has, so it never counts.
pub fn own_session(id: u64, pk: &[u8]) {
    if id != 0 {
        let mut all = SESSIONS.lock().unwrap();
        all.retain(|(other, _)| *other != id);
        all.push((id, pk.to_vec()));
        if all.len() > 64 {
            all.remove(0);
        }
    }
}

pub fn owns_session(id: u64, pk: &[u8]) -> bool {
    id != 0 && SESSIONS.lock().unwrap().iter().any(|(i, k)| *i == id && k == pk)
}

/// A Google Authenticator code opens one session. Without this, a code read over someone's
/// shoulder works again until it changes.
pub fn use_code(code: &str) -> bool {
    use_code_at(&mut USED_CODES.lock().unwrap(), code, get_time())
}

fn use_code_at(used: &mut Vec<(String, i64)>, code: &str, now: i64) -> bool {
    used.retain(|(_, at)| now.abs_diff(*at) < CODE_LIFE_MS as u64);
    if used.iter().any(|(c, _)| c == code) {
        return false;
    }
    used.push((code.to_owned(), now));
    true
}

/// Whether the password or the Google Authenticator secret may be replaced now. The first time
/// needs nothing; after that, only within minutes of an administrator prompt. So a program
/// running as the user cannot quietly swap them for its own.
pub fn may_change_security(already_set: bool) -> bool {
    !already_set
        || path().map_or(false, |p| {
            window_open(load_from(&p).security_until, get_time())
        })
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

/// `--pair-phone`, `--unlock-security`, `--list-phones`, `--remove-phone <fingerprint>`, `--block-all-phones`.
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
        "--unlock-security" => edit(|l| {
            l.security_until = get_time() + PAIRING_MS;
            Ok("The password and Google Authenticator can be changed for 5 minutes.".to_owned())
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
        // Network features MyDesk does not need. Each is code a stranger could reach.
        ("enable-webrtc", "N"),
        ("allow-websocket", "N"),
        // The window that shows a connected phone can never be hidden.
        ("allow-hide-cm", "N"),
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
    if pinned_server().is_some() {
        // The OSS server has no web account API. Suppress public account refresh
        // and prevent saved public credentials from crossing the server boundary.
        HARD_SETTINGS.write().unwrap().insert("disable-account".into(), "Y".into());
        let mut builtin = BUILTIN_SETTINGS.write().unwrap();
        builtin.insert(keys::OPTION_REGISTER_DEVICE.into(), "N".into());
        builtin.insert("hide-server-settings".into(), "Y".into());
        locked.push(("api-server", ""));
    }
    let mut overwrite = OVERWRITE_SETTINGS.write().unwrap();
    for (k, v) in locked {
        overwrite.insert(k.to_owned(), v.to_owned());
    }
    drop(overwrite);

    // Off until the owner turns them on.
    let mut defaults = DEFAULT_SETTINGS.write().unwrap();
    for k in [
        "enable-terminal", "enable-camera", "enable-file-transfer",
        "enable-clipboard", "enable-remote-restart", "enable-audio",
        "enable-remote-printer", "enable-block-input", "enable-privacy-mode",
    ] {
        defaults.insert(k.to_owned(), "N".to_owned());
    }
    // A phone left connected and idle is signed out.
    defaults.insert("allow-auto-disconnect".to_owned(), "Y".to_owned());
    defaults.insert("auto-disconnect-timeout".to_owned(), "30".to_owned());
    drop(defaults);

    // On the phone, so a computer that is broken into cannot read what the phone copies, such as
    // a one-time code. It can be turned on for a session from its menu.
    // And the computer locks itself when the phone disconnects.
    #[cfg(any(target_os = "android", target_os = "ios"))]
    for k in ["disable_clipboard", "lock_after_session_end"] {
        DEFAULT_DISPLAY_SETTINGS
            .write()
            .unwrap()
            .insert(k.to_owned(), "Y".to_owned());
    }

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
            security_until: 0,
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
    fn a_code_works_once() {
        let mut used = Vec::new();
        assert!(use_code_at(&mut used, "123456", 0));
        assert!(!use_code_at(&mut used, "123456", 89_000));
        assert!(use_code_at(&mut used, "654321", 89_000));
        assert!(use_code_at(&mut used, "123456", 300_000));
    }

    #[test]
    fn a_session_belongs_to_one_phone() {
        own_session(77, b"mine");
        own_session(0, b"mine");
        assert!(owns_session(77, b"mine"));
        assert!(!owns_session(77, b"thief") && !owns_session(78, b"mine"));
        assert!(!owns_session(0, b"mine"));
    }

    #[test]
    fn a_phone_is_locked_after_five_wrong_attempts() {
        let mut map = Default::default();
        for _ in 0..4 {
            count_wrong(&mut map, b"a", 1000);
        }
        assert_eq!(map[&b"a"[..]].1, 0);
        count_wrong(&mut map, b"a", 1000);
        assert_eq!(map[&b"a"[..]].1, 1000 + LOCK_MS);
        assert!(!map.contains_key(&b"b"[..]));
    }

    #[test]
    fn strangers_cannot_flood_the_history() {
        let mut events = Vec::new();
        add_event(&mut events, "Pixel", "Signed in", true, 0);
        for i in 0..10_000 {
            add_event(&mut events, &format!("x{i}"), ERR_NOT_APPROVED, false, 1000 + i);
        }
        assert_eq!(events.len(), 2);
        assert_eq!((events[0].count, events[1].name.as_str()), (10_000, "Pixel"));
    }

    #[test]
    fn names_cannot_hide_or_reorder_text() {
        assert_eq!(clean("Pi\u{202E}xel\n\u{200B} 9 "), "Pixel 9");
        assert_eq!(clean(&"a".repeat(500)).len(), 40);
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
        let old_builtin = BUILTIN_SETTINGS.read().unwrap().clone();
        apply_policy();
        assert!(hbb_common::config::is_incoming_only());
        if pinned_server().is_some() {
            assert!(is_disable_account());
            assert!(Config::no_register_device());
            assert!(crate::get_api_server(String::new(), String::new()).is_empty());
        }
        *BUILTIN_SETTINGS.write().unwrap() = old_builtin;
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

    /// Real sockets, the real handshake and the real sign-in code, attacked from the outside.
    mod over_the_wire {
        use super::*;
        use base::message_proto::*;
        use hbb_common::{
            config::Config, protobuf::Message as _, sodiumoxide::crypto::sign as ed, tcp,
            timeout, tokio, Stream,
        };

        const PASSWORD: &str = "Correct-Horse-9-Battery";

        struct Caller {
            stream: Stream,
            hash: Hash,
        }

        async fn next(stream: &mut Stream) -> Option<Message> {
            let bytes = timeout(5_000, stream.next()).await.ok()??.ok()?;
            Message::parse_from_bytes(&bytes).ok()
        }

        async fn call(encrypted: bool) -> Caller {
            let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
            let addr = listener.local_addr().unwrap();
            tokio::spawn(async move {
                let (socket, peer) = listener.accept().await.unwrap();
                let server = crate::server::new();
                let stream = Stream::from(socket, peer);
                crate::server::create_tcp_connection(server, stream, peer, encrypted, Default::default())
                    .await
                    .ok();
            });
            let socket = tokio::net::TcpStream::connect(addr).await.unwrap();
            let mut stream = Stream::from(socket, addr);
            if encrypted {
                let host = ed::PublicKey::from_slice(&Config::get_key_pair().1).unwrap();
                let Some(message::Union::SignedId(si)) = next(&mut stream).await.unwrap().union
                else {
                    panic!("no identity")
                };
                let (_, pk, _, advertised) = crate::decode_id_pk_dtls(&si.id, &host).unwrap();
                let (asymmetric_value, symmetric_value, key) = crate::create_symmetric_key_msg(pk);
                let picked = tcp::kx_version_for(advertised);
                let mut msg = Message::new();
                msg.set_public_key(PublicKey {
                    asymmetric_value: asymmetric_value.clone(),
                    symmetric_value,
                    kx_version: picked,
                    ..Default::default()
                });
                stream.send(&msg).await.unwrap();
                stream
                    .set_negotiated_key(
                        key,
                        true,
                        &tcp::KxTranscript {
                            initiator_pk: &asymmetric_value,
                            responder_pk: &pk,
                            advertised,
                            picked,
                        },
                    )
                    .unwrap();
            }
            let Some(message::Union::Hash(hash)) = next(&mut stream).await.unwrap().union else {
                panic!("no challenge")
            };
            Caller { stream, hash }
        }

        impl Caller {
            /// Returns the computer's answer: an error text, "IN", or "CLOSED".
            async fn login(&mut self, keys: Option<&(Vec<u8>, Vec<u8>)>, password: &str) -> String {
                let challenge = self.hash.challenge.clone();
                self.login_with(keys, password, &challenge).await
            }

            async fn login_with(
                &mut self,
                keys: Option<&(Vec<u8>, Vec<u8>)>,
                password: &str,
                signed: &str,
            ) -> String {
                let id = Config::get_id();
                let salted = Sha256::new()
                    .chain_update(password)
                    .chain_update(&self.hash.salt)
                    .finalize();
                let hashed = Sha256::new()
                    .chain_update(salted)
                    .chain_update(&self.hash.challenge)
                    .finalize();
                let mut lr = LoginRequest {
                    username: id.clone(),
                    my_id: "111222333".into(),
                    my_name: "Test phone".into(),
                    my_platform: "Android".into(),
                    version: crate::VERSION.into(),
                    password: hashed.to_vec().into(),
                    ..Default::default()
                };
                if let Some((pk, sk)) = keys {
                    lr.device_pk = pk.clone().into();
                    lr.device_proof = prove(signed, &id, sk, pk).unwrap_or_default().into();
                }
                let mut msg = Message::new();
                msg.set_login_request(lr);
                self.stream.send(&msg).await.ok();
                self.answer().await
            }

            async fn code(&mut self, code: String) -> String {
                let mut msg = Message::new();
                msg.set_auth_2fa(Auth2FA {
                    code,
                    ..Default::default()
                });
                self.stream.send(&msg).await.ok();
                self.answer().await
            }

            async fn answer(&mut self) -> String {
                while let Some(msg) = next(&mut self.stream).await {
                    match msg.union {
                        Some(message::Union::LoginResponse(r)) => {
                            return match r.union {
                                Some(login_response::Union::Error(e)) => e,
                                _ => "IN".into(),
                            }
                        }
                        // Sent only after sign-in, so it must never be seen before.
                        Some(message::Union::VideoFrame(_)) => return "IN".into(),
                        _ => {}
                    }
                }
                "CLOSED".into()
            }
        }

        #[tokio::test]
        async fn only_the_approved_phone_with_password_and_code_gets_in() {
            hbb_common::sodiumoxide::init().unwrap();
            let dir = std::env::temp_dir().join(format!("mydesk-{}", uuid::Uuid::new_v4()));
            let file = dir.join("approved-phones.json");
            *TEST_PATH.lock().unwrap() = Some(file.clone());
            let old_2fa = Config::get_option("2fa");
            Config::set_option("2fa".into(), "".into());
            assert!(Config::set_permanent_password(PASSWORD));
            Config::set_option("verification-method".into(), "use-permanent-password".into());

            let mine = keys();
            let thief = keys();
            save_to(&file, &approved(&mine.0)).unwrap();

            // The right phone, but Google Authenticator was never set up.
            assert_eq!(call(true).await.login(Some(&mine), PASSWORD).await, ERR_NO_2FA);

            let secret = crate::auth_2fa::TOTPInfo {
                name: "test".into(),
                secret: (0..20).collect(),
                digits: 6,
                created_at: 0,
            }
            .into_string()
            .unwrap();
            let totp = crate::auth_2fa::TOTPInfo::from_str(&secret).unwrap();
            Config::set_option("2fa".into(), secret);

            // Everything right, but without encryption.
            assert_eq!(call(false).await.login(Some(&mine), PASSWORD).await, ERR_INSECURE);
            // The right password from a phone without a key, then from an unknown phone.
            assert_eq!(call(true).await.login(None, PASSWORD).await, ERR_NOT_APPROVED);
            assert_eq!(call(true).await.login(Some(&thief), PASSWORD).await, ERR_NOT_APPROVED);
            // The thief shows my public key but signs with his own.
            let forged = (mine.0.clone(), thief.1.clone());
            assert_eq!(call(true).await.login(Some(&forged), PASSWORD).await, ERR_NOT_APPROVED);
            // A proof recorded from an earlier connection.
            let earlier = call(true).await.hash.challenge;
            assert_eq!(
                call(true).await.login_with(Some(&mine), PASSWORD, &earlier).await,
                ERR_NOT_APPROVED
            );
            // My phone, wrong password.
            assert_eq!(
                call(true).await.login(Some(&mine), "guess").await,
                crate::client::LOGIN_MSG_PASSWORD_WRONG
            );

            // My phone and password: the code is asked, and a wrong one is refused.
            let mut me = call(true).await;
            assert_eq!(me.login(Some(&mine), PASSWORD).await, crate::client::REQUIRE_2FA);
            let good = totp.generate_current().unwrap();
            let bad = if good == "000000" { "000001" } else { "000000" };
            assert_eq!(me.code(bad.into()).await, crate::client::LOGIN_MSG_2FA_WRONG);
            // Asking to sign in again does not skip the code.
            assert_eq!(me.login(Some(&mine), PASSWORD).await, crate::client::REQUIRE_2FA);
            // Everything is right. This machine has no screen to share, which it can say only
            // after it has let the phone in.
            let last = me.code(totp.generate_current().unwrap()).await;
            for refusal in [ERR_INSECURE, ERR_NOT_APPROVED, ERR_NO_2FA, "CLOSED"] {
                assert_ne!(last, refusal);
            }
            assert_ne!(last, crate::client::LOGIN_MSG_2FA_WRONG);
            println!("signed in, answer: {last}");
            if std::env::var("DISPLAY").is_ok() {
                assert_eq!(last, "IN");
            }

            // The code that just worked does not work again, even for the approved phone.
            let mut again = call(true).await;
            assert_eq!(again.login(Some(&mine), PASSWORD).await, crate::client::REQUIRE_2FA);
            let used = totp.generate_current().unwrap();
            use_code(&used);
            assert_eq!(again.code(used).await, crate::client::LOGIN_MSG_2FA_WRONG);
            let log = load_events(&file);
            assert!(log.iter().any(|e| e.ok) && log.iter().any(|e| e.text == ERR_NOT_APPROVED));

            // Removed while connected: the session ends without any help from the phone.
            save_to(&file, &Approved::default()).unwrap();
            let started = std::time::Instant::now();
            while next(&mut me.stream).await.is_some() {
                assert!(started.elapsed().as_secs() < 10, "still connected");
            }
            assert_eq!(call(true).await.login(Some(&mine), PASSWORD).await, ERR_NOT_APPROVED);

            // Five wrong passwords lock that phone out, right password or not.
            save_to(&file, &approved(&mine.0)).unwrap();
            clear_wrong(&mine.0);
            for _ in 0..5 {
                wrong_attempt(&mine.0);
            }
            assert_eq!(call(true).await.login(Some(&mine), PASSWORD).await, ERR_LOCKED);
            clear_wrong(&mine.0);

            // The password and the code can be replaced only after an administrator prompt.
            assert!(may_change_security(false) && !may_change_security(true));
            save_to(&file, &Approved { security_until: get_time() + 1000, ..Default::default() }).unwrap();
            assert!(may_change_security(true));

            *TEST_PATH.lock().unwrap() = None;
            Config::set_option("2fa".into(), old_2fa);
            Config::set_option("verification-method".into(), "".into());
            Config::set_permanent_password("");
            std::fs::remove_dir_all(dir).ok();
        }
    }
}
