# screenshot-to-code on Render

Deploy [screenshot-to-code](https://github.com/abi/screenshot-to-code) to Render with one click. Drop in a screenshot, a mockup or a Figma export, and it writes the HTML (Tailwind, React, Vue, Bootstrap and more) using GPT, Claude or Gemini. It generates several variants side by side, so you can pick the closest one and refine it with follow-up instructions.

[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/render-examples/screenshot-to-code-render)

## What gets deployed

| Resource | Type | Plan | Purpose |
| --- | --- | --- | --- |
| `screenshot-to-code` | Web service (Docker) | Standard | The web app, its backend, and Chromium for preview screenshots, behind a password. Peaked at about 425 MB of memory during a generation, too close to Starter's 512 MB. |
| `screenshot-to-code-data` | Disk, 1 GB | | Images that generated pages link to, and saved design systems. |

## Deploy

1. Click **Deploy to Render**.
2. Enter at least one AI provider key: `OPENAI_API_KEY`, `ANTHROPIC_API_KEY` or `GEMINI_API_KEY`. Leave the others blank. `REPLICATE_API_KEY` is optional, and generates images for placeholders. The first build takes several minutes.
3. Open the service's URL. Sign in as `admin` with the password in the service's `BASIC_AUTH_PASSWORD` environment variable.

Each generation runs four variants. Which models it uses depends on which keys are set. Video input needs a Gemini key.

## Who can use it

Upstream's backend has no sign-in, and it spends the keys set on the service for anyone who can reach it. So this template puts [Caddy](https://caddyserver.com/) in front of the app:

- **A password on everything.** Every route needs the `BASIC_AUTH_USER` and `BASIC_AUTH_PASSWORD`, except `/healthz`, which Render's health check uses. Anyone with the password can spend your API keys, so only share it with people you'd hand the keys to. To change it, edit `BASIC_AUTH_PASSWORD` and redeploy.
- **Only the routes the app needs.** The backend also has developer routes for running evals and reading prompt reports. Some of them read files from the server, and `/run_evals` runs batch jobs on your keys. Caddy forwards only `/generate-code`, `/local-assets/*` and the `/api/*` routes the app uses. Everything else is served by the frontend.
- **No custom OpenAI base URL.** The app's settings let a user set an OpenAI base URL, and upstream would send the service's OpenAI key there. The template sets `IS_PROD=true`, which makes the backend ignore that setting. One side effect: some error messages mention buying credits "on this website", which applies only to upstream's hosted version.

Users can also enter their own API keys in the app's settings. Those are kept in their browser and sent with each request.

## Configuration

| Variable | Default | Purpose |
| --- | --- | --- |
| `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GEMINI_API_KEY` | | Model providers. Set at least one. |
| `REPLICATE_API_KEY` | | Optional. Generates images with Flux. |
| `BASIC_AUTH_USER` | `admin` | Sign-in username. |
| `BASIC_AUTH_PASSWORD` | Generated | Sign-in password. |

## Upgrading

Upstream doesn't publish releases or images, so the Dockerfile builds a pinned commit. To upgrade, set `STC_COMMIT` in the `Dockerfile` to a newer commit from [upstream's main branch](https://github.com/abi/screenshot-to-code/commits/main) and push.

After upgrading, check that the app still works. If upstream adds a route the app needs, add it to the `@backend` list in the `Caddyfile`.

## Notes

- **The Caddy binary is rewritten in the Dockerfile.** The official Caddy binary carries a Linux file capability so it can bind to ports below 1024, and Render won't run it ("Operation not permitted"). The Dockerfile copies it with `cat`, which drops the capability. It isn't needed on port 10000.
- **Generations aren't saved.** Like upstream, the app keeps the current session in the page only, so reloading it loses your generations. Copy or download the code you want to keep. Only settings, such as keys entered in the app, are saved in the browser.

## License

This template is MIT licensed. screenshot-to-code is [MIT licensed](https://github.com/abi/screenshot-to-code/blob/main/LICENSE). Caddy is Apache 2.0 licensed.
