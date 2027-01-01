#[path = "../server_policy.rs"]
mod server_policy;

fn main() {
    let read = |key| std::env::var(key).unwrap_or_default();
    if let Err(detail) = server_policy::validate(
        &read("MYDESK_SERVER"),
        &read("MYDESK_SERVER_KEY"),
        &read("MYDESK_REQUIRE_PRIVATE"),
    ) {
        eprintln!("Invalid build configuration. {detail}");
        std::process::exit(1);
    }
    println!("Build configuration accepted.");
}
