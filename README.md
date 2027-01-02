# gentoo-mcp-lab

Gentoo ebuild repository (overlay).

## Packages

| Package | Description |
|---|---|
| `sci-electronics/freerouting-cpp` | C++ port of the Freerouting PCB autorouter (live ebuild; headless by default, optional USE `gui` for the gtkmm 4 front end) |
| `net-proxy/mcp-proxy-server` | C++ Model Context Protocol proxy (live ebuild): `mcp-proxy-server` aggregates remote MCP servers behind an HTTP(S) API, `mcp-proxy-client` exposes them locally over stdio with per-server name prefixes and live reload; configuration in `/etc/mcp-proxy-server` (`mcp-available.d`/`mcp-enabled.d` managed by `mcp-proxy-services`, key pair created at installation, per-client keys from `mcp-proxy-keygen`; per-service call timeout `request_timeout_ms`, process pools and worker nodes, shared upload folder `/srv/mcp/files`) |
| `sci-electronics/ngspice-mcp` | MCP server running SPICE simulations with `sci-electronics/ngspice` (live ebuild): tools `simulate` (netlist text), `simulate_file` (netlist on the server, e.g. uploaded with `proxy__upload`) and `ngspice_info`; installs the `ngspice` service of `mcp-proxy-server` (`/etc/mcp-proxy-server/mcp-available.d/ngspice.json`) |
| `sci-electronics/xyce-mcp` | MCP server running SPICE simulations with `sci-electronics/xyce` (live ebuild): tools `simulate` (netlist text), `simulate_file` (netlist already on the server) and `xyce_info`, serial or in parallel with `mpirun` (`processes`); installs the `xyce` service of `mcp-proxy-server` (`/etc/mcp-proxy-server/mcp-available.d/xyce.json`) |
| `sci-electronics/cadmust-neo-cpp` | C++20 port of the CadMust-Neo PCB component placement engine (release `0.1.0`, `~amd64`, and live ebuild; installs `cadmust-cli` and the `cadmust-mcp` MCP server, no dependencies beyond a C++20 compiler; optional USE `mtkahypar` for hypergraph partitioning; USE `mcp-proxy` (default) installs the `cadmust` service of `mcp-proxy-server`, running in the upload directory with a 10 minute call timeout) |
| `sci-libs/mt-kahypar` | Mt-KaHyPar multi-threaded hypergraph partitioner, shared library with C interface and CMake package (live ebuild; needs `dev-cpp/tbb`, optional USE `hwloc`) |
| `sci-electronics/rf-mcp` | MCP server simulating two-port microstrip lines with openEMS (live ebuild; self-contained in `/opt/rf-mcp`: builds openEMS there and installs the Python packages with pip in a private venv, needs network during `src_unpack`): `rf_*` tools with a job queue and Touchstone results; installs the `rf` service of `mcp-proxy-server` |
| `sci-mathematics/r-mcp` | MCP server running R code with `dev-lang/R` (live ebuild): tools `eval` (persistent sessions, plots as images), `reset` and `info`, as user `nobody`, optionally unable to run programs (USE `noexec`); installs the `r` service of `mcp-proxy-server` |
| `sci-libs/mujoco` | MuJoCo physics engine `4.2.0` (`~amd64`) built from source: C library and headers, third party libraries pinned to the commits of the release and linked statically; no viewer, samples, plugins or Python bindings |
| `sys-fs/hyperfs` | HyperFS experimental file system (release `1.0`, `~amd64`): kernel module, volume tools and the `hyperfsd` daemon; research prototype, not for real data; sources are downloaded from GitHub over HTTPS; optional USE `mtkahypar` |

## Setup

With `app-eselect/eselect-repository`:

```sh
eselect repository add gentoo-mcp-lab git https://github.com/gcampagnoli/gentoo-mcp-lab.git
emaint sync -r gentoo-mcp-lab
```

or by hand, using the `repos.conf` file of this repository:

```sh
curl -o /etc/portage/repos.conf/gentoo-mcp-lab.conf \
  https://raw.githubusercontent.com/gcampagnoli/gentoo-mcp-lab/master/repos.conf/gentoo-mcp-lab.conf
emaint sync -r gentoo-mcp-lab
```

Live ebuilds (`9999`) have no keywords; accept them explicitly:

```sh
echo "sci-electronics/freerouting-cpp **" >> /etc/portage/package.accept_keywords/freerouting-cpp
emerge -av sci-electronics/freerouting-cpp

echo "sci-electronics/cadmust-neo-cpp **" >> /etc/portage/package.accept_keywords/cadmust-neo-cpp
emerge -av sci-electronics/cadmust-neo-cpp
# or the 0.1.0 release instead of the live ebuild (on stable systems):
#   echo "=sci-electronics/cadmust-neo-cpp-0.1.0 ~amd64" > /etc/portage/package.accept_keywords/cadmust-neo-cpp
mcp-proxy-services enable cadmust        # tools cadmust__optimize_placement, ...

# optional: partitioning with Mt-KaHyPar (partition_placement MCP tool)
echo "sci-libs/mt-kahypar **" >> /etc/portage/package.accept_keywords/mt-kahypar
echo "sci-electronics/cadmust-neo-cpp mtkahypar" >> /etc/portage/package.use/cadmust-neo-cpp
emerge -av sci-electronics/cadmust-neo-cpp

echo "net-proxy/mcp-proxy-server **" >> /etc/portage/package.accept_keywords/mcp-proxy-server
emerge -av net-proxy/mcp-proxy-server
mcp-proxy-services enable filesystem     # services in /etc/mcp-proxy-server/mcp-available.d
mcp-proxy-keygen -d 365 my-laptop        # key for one client

echo "sci-electronics/ngspice-mcp **" >> /etc/portage/package.accept_keywords/ngspice-mcp
emerge -av sci-electronics/ngspice-mcp
mcp-proxy-services enable ngspice        # tools ngspice__simulate, ngspice__simulate_file

echo "sci-electronics/xyce-mcp **" >> /etc/portage/package.accept_keywords/xyce-mcp
echo "sci-electronics/xyce ~amd64" >> /etc/portage/package.accept_keywords/xyce-mcp
echo "sci-libs/xyce-trilinos ~amd64" >> /etc/portage/package.accept_keywords/xyce-mcp
emerge -av sci-electronics/xyce-mcp
mcp-proxy-services enable xyce           # tools xyce__simulate, xyce__simulate_file

echo "sci-electronics/rf-mcp **" >> /etc/portage/package.accept_keywords/rf-mcp
emerge -av sci-electronics/rf-mcp
mcp-proxy-services enable rf             # tools rf__rf_simula, rf__rf_risultati, ...

echo "sci-mathematics/r-mcp **" >> /etc/portage/package.accept_keywords/r-mcp
emerge -av sci-mathematics/r-mcp
mcp-proxy-services enable r              # tools r__eval, r__reset, r__info

echo "sci-libs/mujoco ~amd64" >> /etc/portage/package.accept_keywords/mujoco
emerge -av sci-libs/mujoco
```

### mcp-proxy-server services

Each service is a file in `/etc/mcp-proxy-server/mcp-available.d` (Claude `mcpServers` JSON),
enabled with `mcp-proxy-services enable NAME`. Calls time out after the global
`request_timeout_ms` of `/etc/mcp-proxy-server/mcp-proxy-server.json` (2 minutes); a service
whose tools run longer sets its own:

```json
{
  "mcpServers": {
    "cadmust": {
      "command": "/usr/bin/cadmust-mcp",
      "cwd": "/srv/mcp/files",
      "request_timeout_ms": 600000,
      "pool": { "instances": 2, "concurrency": 1, "ram_mb": 256 }
    }
  }
}
```

`mcp-proxy-client` reads the timeout of each service from the server and waits for it, unless
it is started with `--timeout-ms`; clients built before this feature still stop after 120 s,
so update them too. The running server applies a changed service file within a few seconds,
restarting that service.

The default build is headless: it installs the `freerouting_cli` command line router and needs
only Boost (headers) and a C++20 compiler, so it works on servers without X or Wayland.

USE `gui` adds the gtkmm 4 front end (still a placeholder) and pulls in GTK 4, cairo, pango and
their display stack; enable it only on desktop systems:

```sh
echo "sci-electronics/freerouting-cpp gui" >> /etc/portage/package.use/freerouting-cpp
```
