# Deploy herdr-core on Pergola

[Pergola](https://docs.pergola.cloud/docs/overview) is a deployment and runtime platform for web and server applications, a high-availability cluster with auto-scaling, failover handling, fully managed TLS certificates and much more.

[herdr-core](https://github.com/herdrdev/herdr-core) (`hc`) runs programs and coding agents in terminals that stay alive after you leave. Your local `hc` can add other machines and start, read and attach to terminals on them.

This template turns a Pergola Stage into such a machine. Your agents keep working on Pergola while your laptop is closed. Every additional Stage or component is one more machine next to your local one. The machine has no public URL: your local `hc` connects through `pergola exec`, so only people with access to your Pergola Stage can reach it.

You can deploy your personal herdr machine on Pergola in a matter of minutes, just follow the steps below.

---
## Deployment Steps

If you do not have a Pergola account yet, signup here: https://console.pergola.cloud

You can use the [CLI](https://get.pergo.la/cli) as described below, or follow the same steps in the [web UI](https://console.pergola.cloud).

### 1. Create your Project

```sh
# Generate a unique project ID
PROJECT_ID="my-herdr-$(openssl rand -hex 2)"

pergola create project $PROJECT_ID \
  --git-url https://github.com/datasophie/herdr-pergola.git \
  --display-name "My herdr"
```

---
### 2. Push Build
Push the build, it will run in the background:
```sh
pergola push build -p $PROJECT_ID
```
This may take a few minutes, but you can proceed with the next steps.

---
### 3. Create a Stage
This will be your herdr machine:
```sh
pergola create stage dev -p $PROJECT_ID --type dev
```
You can create as many Stages as you wish. Each Stage is a separate machine with its own home directory.

---
### 4. Push Release once Build is ready
```sh
# Check if your build is ready
pergola list builds -p $PROJECT_ID

# Once ready, push a new release with the latest build
pergola push release -p $PROJECT_ID -s dev -b main_b1

# Check that the herdr component is running
pergola list components -p $PROJECT_ID -s dev
```

👍 The part on Pergola is done. Now you can add the machine to your local herdr.

---
### 5. Add the machine to your local herdr
Install `hc` on your computer, see [herdr-core](https://github.com/herdrdev/herdr-core#install). Log in with the Pergola CLI, then add the Stage as a machine:
```sh
hc machine add --name pergola-dev \
  --via "pergola exec herdr -p $PROJECT_ID -s dev -- sh -c"

# Check that it is connected
hc machine ls
```
`hc` runs this `pergola exec` command whenever it connects. The connection passes your Pergola login, so it works only while your CLI login is valid.

---
### 6. Install your coding agents
The machine comes with git, Node.js and Python. Install the agent CLIs you use into the persistent home directory:
```sh
hc exec --on pergola-dev --timeout 600 -- npm install -g @anthropic-ai/claude-code @openai/codex
```

Start an agent once and attach to it to log in:
```sh
hc run --bg --on pergola-dev --name login claude
hc attach pergola-dev/login
```
Detach with `ctrl+\`.

🚀 **That's it! Your herdr machine is running on Pergola.**

---
## Operate

Start work on the machine and come back to it later:
```sh
# Clone a repository into the persistent home
hc exec --on pergola-dev -- git clone https://github.com/<you>/<repo>.git

# Start an agent in the background
hc run --bg --on pergola-dev --cwd /home/herdr/<repo> --name task claude

# Read its screen or attach to it
hc read pergola-dev/task --lines 50
hc attach pergola-dev/task
```
The terminals keep running when you close your laptop or remove the machine from your local `hc`. A restart of the component or a new Release ends them. Your files in `/home/herdr` stay.

You can `bash` into your environment:
```sh
pergola exec herdr -p $PROJECT_ID -s dev -- bash
```

or follow the logs of the core:
```sh
pergola logs component herdr -p $PROJECT_ID -s dev
```

**Any command you run is executed seamlessly *inside* the Stage, not on your local machine.**

---

### More machines

Every Stage is one machine. To add another one, create a Stage, release it and add it with its own name:
```sh
pergola create stage agents-2 -p $PROJECT_ID --type dev
pergola push release -p $PROJECT_ID -s agents-2 -b main_b1

hc machine add --name pergola-agents-2 \
  --via "pergola exec herdr -p $PROJECT_ID -s agents-2 -- sh -c"
```

---

### Configuration options

The [pergola.yaml](pergola.yaml) maps one persistent storage, so a restart does not delete your data:

| Path | Content |
|---|---|
| `/home/herdr` | Your repositories, installed agent CLIs and their logins, and the herdr state with terminal history and saved screens |

This template needs no configuration data. Run a single instance per Stage, because the home directory is on the persistent storage.

The core is not a sandbox. Anyone who can run `pergola exec` on your Stage, or who controls your local `hc`, can run commands as the `herdr` user and read its files. The terminal history and saved screens may contain secrets, and herdr does not encrypt them.

---
### Runtime dependencies

The machine runs as the unprivileged user `herdr`. Agent CLIs installed with `npm install -g` go to `/home/herdr/.local` and persist. The rest of the container filesystem is ephemeral - every restart wipes manual installs or changes outside `/home/herdr`. For persistent system packages or further customisations, fork this repository, extend the [Dockerfile](Dockerfile) and point your [Pergola Project](https://docs.pergola.cloud/docs/reference/projects) to your new repository.

## Contributing

Pull requests are always welcome! Thank you.
