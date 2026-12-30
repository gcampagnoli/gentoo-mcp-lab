# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit git-r3 python-single-r1

DESCRIPTION="MCP server running openEMS microstrip simulations"
HOMEPAGE="https://github.com/gcampagnoli/rf-mcp"
EGIT_REPO_URI="https://github.com/gcampagnoli/rf-mcp.git"

LICENSE="AGPL-3+"
SLOT="0"
IUSE="test"
RESTRICT="!test? ( test )"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

# mcp-proxy-server exposes it to the clients: this package installs its rf service.
RDEPEND="
	${PYTHON_DEPS}
	net-proxy/mcp-proxy-server
	sci-electronics/openems
	$(python_gen_cond_dep '
		dev-python/csxcad[${PYTHON_USEDEP}]
		dev-python/h5py[${PYTHON_USEDEP}]
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/openems[${PYTHON_USEDEP}]
	')
"
BDEPEND="test? ( ${RDEPEND} )"

src_test() {
	"${EPYTHON}" tests/collaudo.py || die
}

src_install() {
	python_domodule rfmcp

	printf '#!/usr/bin/env python\nfrom rfmcp.server import main\nmain()\n' > "${T}"/rf-mcp || die
	python_doscript "${T}"/rf-mcp

	insinto /etc/mcp-proxy-server/mcp-available.d
	newins - rf.json <<-EOF
		{
		  "mcpServers": {
		    "rf": {
		      "command": "${EPREFIX}/usr/bin/rf-mcp",
		      "env": { "RF_MCP_DIR": "/srv/mcp/files/rf" }
		    }
		  }
		}
	EOF
	einstalldocs
}

pkg_postinst() {
	elog "Enable the service with:  mcp-proxy-services enable rf"
	elog "Jobs and Touchstone files are kept in /srv/mcp/files/rf (RF_MCP_DIR in rf.json)."
}
