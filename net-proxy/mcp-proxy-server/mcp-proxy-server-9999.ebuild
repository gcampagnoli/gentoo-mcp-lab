# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit cmake git-r3 python-any-r1

DESCRIPTION="MCP proxy: a server aggregating remote MCP servers and a local stdio client"
HOMEPAGE="https://github.com/gcampagnoli/mcp-proxy-server"
EGIT_REPO_URI="https://github.com/gcampagnoli/mcp-proxy-server.git"

LICENSE="AGPL-3+"
SLOT="0"
IUSE="+ssl test"
RESTRICT="!test? ( test )"

# The installed (compiled) cpp-httplib provides HTTPS only when built with USE=ssl;
# without it the build stops early instead of failing at link time.
DEPEND="
	dev-cpp/cpp-httplib:=[ssl?]
	dev-cpp/nlohmann_json
	ssl? ( dev-libs/openssl:= )
"
RDEPEND="
	dev-cpp/cpp-httplib:=[ssl?]
	ssl? ( dev-libs/openssl:= )
"
# The end-to-end test runs the server, the client and mock MCP servers written in Python,
# talking over 127.0.0.1.
BDEPEND="test? ( ${PYTHON_DEPS} )"

DOCS=( README.md examples/mcp-proxy-server.json )

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	# MCP_PROXY_USE_SYSTEM_DEPS: no FetchContent downloads, the libraries come from DEPEND.
	local mycmakeargs=(
		-DMCP_PROXY_USE_SYSTEM_DEPS=ON
		-DMCP_PROXY_WITH_TLS=$(usex ssl)
		-DMCP_PROXY_STATIC=OFF
		-DMCP_PROXY_BUILD_TESTS=$(usex test)
	)
	use test && mycmakeargs+=( -DPython3_EXECUTABLE="${PYTHON}" )
	cmake_src_configure
}

pkg_postinst() {
	elog "mcp-proxy-server (remote side) reads a JSON configuration, see"
	elog "  ${EROOT}/usr/share/doc/${PF}/mcp-proxy-server.json*"
	elog "The MCP servers it launches (npx, uvx, python, ...) must be installed separately."
	elog "Set auth_token (and preferably TLS) when it listens on a non-loopback address."
	elog
	elog "mcp-proxy-client (local side) is a stdio MCP server for Claude Desktop, Claude Code"
	elog "or any MCP host:  mcp-proxy-client --server http://host:8765 --token ..."
}
