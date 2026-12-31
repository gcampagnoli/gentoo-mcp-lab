# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit cmake git-r3 python-any-r1

DESCRIPTION="MCP server running R code through mcp-proxy-server"
HOMEPAGE="https://github.com/gcampagnoli/R-mcp"
EGIT_REPO_URI="https://github.com/gcampagnoli/R-mcp.git"

LICENSE="AGPL-3+"
SLOT="0"
IUSE="noexec test"
RESTRICT="!test? ( test )"

DEPEND="dev-cpp/nlohmann_json"
# R is run as a separate process. Ghostscript turns the plots into PNG when R is
# built without png/cairo.
RDEPEND="
	app-text/ghostscript-gpl
	dev-lang/R
	net-proxy/mcp-proxy-server
"
BDEPEND="
	test? (
		${PYTHON_DEPS}
		app-text/ghostscript-gpl
		dev-lang/R
	)
"

# README.md is installed by CMake into CMAKE_INSTALL_DOCDIR.
DOCS=()

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	local mycmakeargs=(
		-DR_MCP_BUILD_TESTS=$(usex test)
		-DR_MCP_NOEXEC=$(usex noexec)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
		-DR_MCP_PROXY_CONFDIR="${EPREFIX}/etc/mcp-proxy-server"
	)
	use test && mycmakeargs+=( -DPython3_EXECUTABLE="${PYTHON}" )
	cmake_src_configure
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "This package installs the 'r' service of mcp-proxy-server, enable it with"
		elog "  mcp-proxy-services enable r"
	fi
	elog "r__eval runs arbitrary code on this machine for every client of the proxy, as"
	elog "the user 'nobody' (--user in ${EPREFIX}/etc/mcp-proxy-server/mcp-available.d/r.json)."
	if ! use noexec; then
		elog "That code can also run programs; USE=noexec forbids it."
	fi
}
