# Run your own server

You need a small Ubuntu server with Docker and a public address.

1. Copy `server/compose.yml` to it and run `docker compose up -d` in that folder.
2. Open TCP 21115 to 21117 and UDP 21116.
3. Read the public key: `cat data/id_ed25519.pub`. Never share `data/id_ed25519`.
4. Build both apps with the environment variables `MYDESK_SERVER` (the address) and `MYDESK_SERVER_KEY` (that public key).
   On GitHub, set them as repository variables under Settings, Secrets and variables, Actions, Variables.

`-k _` in the file makes the server refuse any app without its key.
