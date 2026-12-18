# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit cmake git-r3 python-any-r1

DESCRIPTION="MCP server running SPICE simulations with the local ngspice"
HOMEPAGE="https://github.com/gcampagnoli/ngspice-mcp"
EGIT_REPO_URI="https://github.com/gcampagnoli/ngspice-mcp.git"

LICENSE="AGPL-3+"
SLOT="0"
IUSE="test"
RESTRICT="!test? ( test )"

DEPEND="dev-cpp/nlohmann_json"
# ngspice is run as a separate process (ngspice -b), the shared library is not needed.
# mcp-proxy-server exposes it to the clients: this package installs its ngspice service.
RDEPEND="
	net-proxy/mcp-proxy-server
	sci-electronics/ngspice
"
# The tests drive the server from Python, first with a fake ngspice, then with the real one.
BDEPEND="
	test? (
		${PYTHON_DEPS}
		sci-electronics/ngspice
	)
"

# README.md is installed by CMake into CMAKE_INSTALL_DOCDIR.
DOCS=()

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	# NGSPICE_MCP_USE_SYSTEM_DEPS: no FetchContent download, nlohmann_json comes from DEPEND.
	local mycmakeargs=(
		-DNGSPICE_MCP_USE_SYSTEM_DEPS=ON
		-DNGSPICE_MCP_BUILD_TESTS=$(usex test)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
		# The ngspice service of net-proxy/mcp-proxy-server (mcp-available.d/ngspice.json),
		# running ${EPREFIX}/usr/bin/ngspice-mcp --proxy-config on mcp-proxy-server.json:
		# simulate_file works on the proxy's shared folder (upload_dir), whatever it is.
		-DNGSPICE_MCP_PROXY_SERVICE=ON
		-DNGSPICE_MCP_PROXY_CONFDIR="${EPREFIX}/etc/mcp-proxy-server"
	)
	use test && mycmakeargs+=( -DPython3_EXECUTABLE="${PYTHON}" )
	cmake_src_configure
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "ngspice-mcp is an MCP server on stdio, exposed to the clients by"
		elog "net-proxy/mcp-proxy-server: this package installs its 'ngspice' service"
		elog "(${EPREFIX}/etc/mcp-proxy-server/mcp-available.d/ngspice.json), enable it with"
		elog "  mcp-proxy-services enable ngspice"
	fi
	elog "The service runs netlists of the shared folder of mcp-proxy-server (upload_dir in"
	elog "${EPREFIX}/etc/mcp-proxy-server/mcp-proxy-server.json, read at every call); more"
	elog "directories: --root DIR or --include-dir DIR in ngspice.json (see ngspice-mcp --help)."
	if [[ -n ${REPLACING_VERSIONS} ]] && grep -q '"--root"' \
		"${EROOT}"/etc/mcp-proxy-server/mcp-available.d/ngspice.json 2>/dev/null; then
		ewarn "ngspice.json still has the old fixed --root: merge the new one (dispatch-conf or"
		ewarn "etc-update), it uses --proxy-config instead."
	fi
}
