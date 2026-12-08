# gentoo-mcp-lab

Gentoo ebuild repository (overlay).

## Packages

| Package | Description |
|---|---|
| `sci-electronics/freerouting-cpp` | C++ port of the Freerouting PCB autorouter (live ebuild, USE `gui` for the gtkmm 4 front end) |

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
echo "sci-electronics/freerouting-cpp gui" >> /etc/portage/package.use/freerouting-cpp
emerge -av sci-electronics/freerouting-cpp
```
