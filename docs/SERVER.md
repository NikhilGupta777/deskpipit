# Private DeskPipit with Cloudflare One

This is a deployment plan. The original EXE and APK still target the public test service. The updated workflow creates private builds. No Cloudflare account, route, firewall or VM is configured by this document.

## Network

Use a dedicated Linux VM with Docker Compose v2, Python 3 and iproute2. Run cloudflared on the host so it can reach a dedicated, persistent private IPv4 address on that host. Pick a unique RFC 1918 address that does not overlap clients' LANs. The example 10.77.14.9 must be replaced. Prefer a dedicated host-only /32. Avoid a cloud NIC with public NAT. Keep cloud ingress closed for TCP 21115–21117 and UDP 21116. Check Docker forwarding rules as well as host and cloud firewall rules. Binding to a private IP alone does not guarantee isolation.

1. Enroll Windows and Android in the same Cloudflare One organization with MFA. Restrict enrollment to the owner. Ensure both devices can use the client alongside existing VPNs.
2. Create a [private Cloudflare Tunnel route](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/private-net/cloudflared/) for that single IP /32. Include it in the client split tunnel configuration. Enable Gateway TCP and UDP proxying. Use an allow rule for the owner's verified devices on the four port/protocol pairs, followed by a block rule for all other access to that IP. Check rule order. Do not route the entire LAN. Keep the connector token out of source control.
3. Do not use an orange-cloud HTTP proxy or a public hostname for the native ports. [Cloudflare port support](https://developers.cloudflare.com/fundamentals/reference/network-ports/). A public DNS-only record provides no access control. Cloudflare provides network reachability and policy. The VM runs the RustDesk ID server and relay.
4. The template pins [RustDesk Server OSS 1.1.16](https://github.com/rustdesk/rustdesk-server/releases/tag/1.1.16) by image digest. It requests relay-only operation to keep traffic on this path. Confirm the actual transport in testing. Relay capacity, data transfer cost and latency matter. Check for security releases and update the digest deliberately.

## Start on the connector VM

Copy only compose.yml and prepare.py into a new private directory. From there, on an approved host with Docker privileges, run these commands after the network policy is ready.

    python3 prepare.py 10.77.14.9
    python3 prepare.py 10.77.14.9 --start
    cat data/id_ed25519.pub

The first command validates Compose without launching anything. The second starts hbbs first and waits for key files before starting hbbr. Check both services stay running. Back up data securely. Never share id_ed25519, the connector token or Android signing credentials. A public key identifies the server. It cannot restrict access to a specific phone. Retain Windows password, TOTP, phone enrollment and network policy.

## Build and test

Set MYDESK_SERVER to the private IP alone, MYDESK_SERVER_KEY to the single public key line, and MYDESK_REQUIRE_PRIVATE to 1 in both builds. The revised GitHub workflow sets the last variable automatically. Use a private repository, trusted runners and the original Android signing key. A different certificate cannot update the installed Android application. Preserve its data and device identity. The original APK signer SHA-256 was 7e998b5fe965325ed5067087e3f0544b7d831abf17e0964cf6f64d4cfcaf5c88. Verify it independently. Sign the Windows build before distributing it. Keep a local console available.

Use a spare Windows host and ARM64 Android device. Verify unauthorized devices cannot reach the private service. Verify both authorized devices can reach it, the public account prompt is absent, a wrong server key stops connection and disabling the private route prevents a fresh connection. Confirm remote control, lock on disconnect, removal, restart and reconnection. Confirm that files, clipboard, audio, restart, camera and terminal are off unless deliberately granted. Verify that no public login token is sent. Do not migrate the working PC until those checks pass.

To stop without clearing data, run MYDESK_BIND_IP=10.77.14.9 docker compose stop from the server directory. Keep Windows local access and original signed APK available. Do not assume an Android downgrade can preserve data.
