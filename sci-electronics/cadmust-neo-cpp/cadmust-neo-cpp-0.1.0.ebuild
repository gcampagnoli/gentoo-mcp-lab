# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic

DESCRIPTION="C++20 port of the CadMust-Neo PCB placement engine, with CLI and MCP server"
HOMEPAGE="https://github.com/gcampagnoli/cadMust-neo-cpp"
SRC_URI="https://github.com/gcampagnoli/cadMust-neo-cpp/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/cadMust-neo-cpp-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+mcp-proxy mtkahypar test"
RESTRICT="!test? ( test )"

# Without USE=mtkahypar there are no build dependencies beyond a C++20 compiler
# (the JSON parser is internal).
DEPEND="mtkahypar? ( sci-libs/mt-kahypar:= )"
# USE=mcp-proxy installs the cadmust service of mcp-proxy-server, which exposes
# cadmust-mcp to its clients.
RDEPEND="
	${DEPEND}
	mcp-proxy? ( net-proxy/mcp-proxy-server )
"

# Configuration and upload directories of net-proxy/mcp-proxy-server.
MCP_PROXY_CONFDIR="/etc/mcp-proxy-server"
MCP_PROXY_UPLOADDIR="/srv/mcp/files"

# The cmake eclass clears the per-build-type flags, so the optimization level comes
# from the system CXXFLAGS; Release only names the build type (the eclass drops the hardcoded
# set(CMAKE_BUILD_TYPE Release) in CMakeLists.txt).
CMAKE_BUILD_TYPE="Release"

# README.md and PORTING.md are installed by CMake into CMAKE_INSTALL_DOCDIR.
DOCS=()

src_configure() {
	# Seeded runs are bit-exact with the Python engine only with strict IEEE double
	# arithmetic; the project already adds -ffp-contract=off, drop the flags that would
	# override it.
	replace-flags -Ofast -O3
	filter-flags -ffast-math -funsafe-math-optimizations -ffp-contract=fast

	local mycmakeargs=(
		-DCADMUST_BUILD_TESTS=$(usex test)
		-DCADMUST_WITH_MTKAHYPAR=$(usex mtkahypar)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install

	if use mcp-proxy; then
		# Service "cadmust" (tools cadmust__*). It runs in the upload directory, so the
		# files clients upload with proxy__upload can be passed by name as model_path,
		# and relative output_path values land there for proxy__download.
		# optimize_placement can run for minutes: calls time out after 10 minutes
		# instead of the proxy's global 2 (request_timeout_ms of the service).
		insinto "${MCP_PROXY_CONFDIR}"/mcp-available.d
		newins - cadmust.json <<-EOF
		{
		  "mcpServers": {
		    "cadmust": {
		      "command": "${EPREFIX}/usr/bin/cadmust-mcp",
		      "cwd": "${EPREFIX}${MCP_PROXY_UPLOADDIR}",
		      "request_timeout_ms": 600000,
		      "pool": {
		        "instances": 2,
		        "concurrency": 1,
		        "ram_mb": 256
		      }
		    }
		  }
		}
		EOF
	fi
}

pkg_postinst() {
	if use mcp-proxy && [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "cadmust-mcp is exposed to the clients of net-proxy/mcp-proxy-server by the"
		elog "'cadmust' service (${EPREFIX}${MCP_PROXY_CONFDIR}/mcp-available.d/cadmust.json):"
		elog "  mcp-proxy-services enable cadmust"
		elog "It runs in ${EPREFIX}${MCP_PROXY_UPLOADDIR}: models uploaded with proxy__upload can be"
		elog "given by name as model_path, and relative output_path files can be fetched with"
		elog "proxy__download. Its calls time out after 10 minutes (request_timeout_ms of the"
		elog "service); clients started with --timeout-ms use their own value instead."
	fi
}
