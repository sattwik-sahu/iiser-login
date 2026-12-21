# iiser-login

Automatic login for the IISER Bhopal campus network's captive portal (FortiGate), on Linux, **without storing your password anywhere on disk**.

After each boot you run `iiser-login --start` once and type your username and password. A background watcher then checks every 60 seconds, keeps the portal session alive, and logs you back in whenever you get dropped. The password lives only in that process's memory; it is gone when you stop the watcher or shut down.

## Quickstart

```bash
curl -fsSL https://raw.githubusercontent.com/sattwik-sahu/iiser-login/main/install.sh | sh
```

Then, after each boot:

```bash
iiser-login --start
```

The installer puts one script in `~/.local/bin` and tells you if that folder isn't on your `PATH`. It doesn't need `sudo`, and it never asks for your password. If you'd rather read it before running it: [`install.sh`](install.sh).

The download needs internet access, so if the portal has logged you out, log in once in the browser first.

### Install options

| Variable | Default | Meaning |
|---|---|---|
| `IISER_LOGIN_INSTALL_DIR` | `~/.local/bin` | Where to install. |
| `IISER_LOGIN_VERSION` | `main` | Branch or tag to install, e.g. `v1.0.0`. |

```bash
curl -fsSL https://raw.githubusercontent.com/sattwik-sahu/iiser-login/main/install.sh | IISER_LOGIN_VERSION=v1.0.0 sh
```

Run the same command again to update. Needs `bash`, `curl`, GNU `grep`, and `setsid`/`flock` (from `util-linux`, already on Ubuntu).

### Manual install

```bash
git clone https://github.com/sattwik-sahu/iiser-login
install -Dm755 iiser-login/iiser-login ~/.local/bin/iiser-login
```

## Use

| Command | What it does |
|---|---|
| `iiser-login --start` | Ask for credentials, then keep you logged in in the background. Run once per boot. |
| `iiser-login --status` | Is the watcher running? |
| `iiser-login --stop` | Stop it (and forget the password). |
| `iiser-login --watch` | Same as `--start`, but stays in the foreground (Ctrl-C to stop). |
| `iiser-login` | Log in once and exit. |

If you are logged out when you run `--start`, it logs in right away and asks again if the portal rejects the password. If you are already online it can't check the password yet; a wrong one would show up later as `Login failed` in the log.

The watcher keeps running after you close the terminal. To change credentials, `--stop` and `--start` again.

### Optional: get asked automatically

To be prompted in the first terminal you open after a boot, add this to the end of `~/.zshrc` (or `~/.bashrc`):

```bash
if [[ $- == *i* ]]; then
    iiser-login --status >/dev/null 2>&1 || iiser-login --start
fi
```

Press Ctrl-C at the prompt to skip it.

## Settings (optional)

`~/.config/iiser-login/config` may set these. **Do not put your password in it**; it is ignored there anyway.

| Variable | Default | Meaning |
|---|---|---|
| `IISER_USER` | none | Pre-fills the username prompt (press Enter to accept). |
| `IISER_INSECURE` | `1` | Skip the portal's certificate check. The portal is reached by IP, but its certificate is for `*.iiserb.ac.in`, so the check would fail. Same as clicking through Firefox's warning. |
| `IISER_LOG` | `~/.cache/iiser-login.log` | Log file location. |

## How the password is kept off disk

- It is read from the keyboard and held only in shell variables, never exported, so it is not in the process environment (`/proc/<pid>/environ`).
- `--start` hands it to the background process through a pipe, not as an argument, so `ps` never shows it.
- It reaches `curl` through a pipe too (`--data-urlencode password@-`), so it is never on `curl`'s command line, where any user on a shared machine could see it with `ps`.
- Core dumps are turned off for the watcher, and the log never contains it.
- The PID file lives in `$XDG_RUNTIME_DIR` (RAM), so a reboot leaves nothing behind.

The limit: anyone with root on the machine, or running as your user, could read the watcher's memory. That's true of any tool that logs you in unattended.

## Troubleshooting

Check `tail -30 ~/.cache/iiser-login.log` first.

- **`No portal redirect found`**: the portal changed how it redirects; the raw response is in the log.
- **`Login failed`**: usually a wrong password. `iiser-login --stop`, then `--start` again.
- **The install command hangs**: press Ctrl-C and run it again. To make the first download give up on its own, add a time limit: `curl -fsSL -m 60 https://raw.githubusercontent.com/sattwik-sahu/iiser-login/main/install.sh | sh`.
- **Watcher gone after a reboot**: expected. Run `iiser-login --start`.

## Migrating from the old version

The old gist version kept the password in `~/.config/iiser-login/credentials` and ran as a systemd service. Remove both:

```bash
systemctl --user disable --now iiser-login 2>/dev/null
rm -f ~/.config/systemd/user/iiser-login.service
shred -u ~/.config/iiser-login/credentials 2>/dev/null
```

## Uninstall

```bash
iiser-login --stop
rm ~/.local/bin/iiser-login
rm -rf ~/.config/iiser-login ~/.cache/iiser-login.log
```
