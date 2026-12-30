# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit cmake git-r3 python-any-r1

DESCRIPTION="MCP server running SPICE simulations with the local Xyce"
HOMEPAGE="https://github.com/gcampagnoli/xyce-mcp"
EGIT_REPO_URI="https://github.com/gcampagnoli/xyce-mcp.git"

LICENSE="AGPL-3+"
SLOT="0"
IUSE="test"
RESTRICT="!test? ( test )"

DEPEND="dev-cpp/nlohmann_json"
# Xyce is run as a separate process, its library is not needed; mpirun for parallel runs.
# mcp-proxy-server exposes it to the clients: this package installs its xyce service.
RDEPEND="
	net-proxy/mcp-proxy-server
	sci-electronics/xyce
	sys-cluster/openmpi
"
# The tests drive the server from Python with the real Xyce.
BDEPEND="
	test? (
		${PYTHON_DEPS}
		sci-electronics/xyce
	)
"

# README.md is installed by CMake into CMAKE_INSTALL_DOCDIR.
DOCS=()

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	# XYCE_MCP_USE_SYSTEM_DEPS: no FetchContent download, nlohmann_json comes from DEPEND.
	local mycmakeargs=(
		-DXYCE_MCP_USE_SYSTEM_DEPS=ON
		-DXYCE_MCP_BUILD_TESTS=$(usex test)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
		# The xyce service of net-proxy/mcp-proxy-server (mcp-available.d/xyce.json),
		# running ${EPREFIX}/usr/bin/xyce-mcp --proxy-config on mcp-proxy-server.json:
		# simulate_file works on the proxy's shared folder (upload_dir), whatever it is.
		-DXYCE_MCP_PROXY_SERVICE=ON
		-DXYCE_MCP_PROXY_CONFDIR="${EPREFIX}/etc/mcp-proxy-server"
	)
	use test && mycmakeargs+=( -DPython3_EXECUTABLE="${PYTHON}" )
	cmake_src_configure
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "xyce-mcp is an MCP server on stdio, exposed to the clients by"
		elog "net-proxy/mcp-proxy-server: this package installs its 'xyce' service"
		elog "(${EPREFIX}/etc/mcp-proxy-server/mcp-available.d/xyce.json), enable it with"
		elog "  mcp-proxy-services enable xyce"
	fi
	elog "The service runs netlists of the shared folder of mcp-proxy-server (upload_dir in"
	elog "${EPREFIX}/etc/mcp-proxy-server/mcp-proxy-server.json, read at every call); more"
	elog "directories: --root DIR or --include-dir DIR in xyce.json (see xyce-mcp --help)."
}
