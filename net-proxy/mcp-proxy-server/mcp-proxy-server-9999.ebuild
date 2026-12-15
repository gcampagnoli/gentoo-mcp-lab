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
IUSE="test"
RESTRICT="!test? ( test )"

# HTTPS comes from the installed (compiled) cpp-httplib, so it must be built with OpenSSL.
# The openssl command creates the key pair (mcp-proxy-gen-tls).
DEPEND="
	dev-cpp/cpp-httplib:=[ssl]
	dev-cpp/nlohmann_json
	dev-libs/openssl:=
"
RDEPEND="
	dev-cpp/cpp-httplib:=[ssl]
	dev-libs/openssl:=
"
# The end-to-end test runs the server, the client, the shell scripts and mock MCP servers
# written in Python, talking over 127.0.0.1.
BDEPEND="test? ( ${PYTHON_DEPS} )"

DOCS=( README.md )

CONFDIR="/etc/mcp-proxy-server"
# Uploaded files, shared with the filesystem service (its allowed directory).
UPLOADDIR="/srv/mcp/files"

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	# MCP_PROXY_USE_SYSTEM_DEPS: no FetchContent downloads, the libraries come from DEPEND.
	local mycmakeargs=(
		-DMCP_PROXY_USE_SYSTEM_DEPS=ON
		-DMCP_PROXY_WITH_TLS=ON
		-DMCP_PROXY_STATIC=OFF
		-DMCP_PROXY_BUILD_TESTS=$(usex test)
		-DMCP_PROXY_CONFDIR="${EPREFIX}${CONFDIR}"
		-DMCP_PROXY_UPLOAD_DIR="${EPREFIX}${UPLOADDIR}"
	)
	use test && mycmakeargs+=( -DPython3_EXECUTABLE="${PYTHON}" )
	cmake_src_configure
}

src_install() {
	cmake_src_install
	# No service is enabled by default: mcp-proxy-services enable NAME
	keepdir "${CONFDIR}"/mcp-enabled.d
	# Files uploaded by the clients (proxy__upload), one subdirectory per client.
	keepdir "${UPLOADDIR}"
}

# Creates the key pair (public_key_file server.crt, secret_key_file server.key) unless it exists.
pkg_config() {
	local dir="${EROOT}${CONFDIR}"
	if [[ -e ${dir}/server.key ]]; then
		einfo "${dir}/server.key already exists; to replace it (this revokes every client key) run"
		einfo "  mcp-proxy-gen-tls -f -d ${dir}"
		return 0
	fi
	ebegin "Creating the key pair of mcp-proxy-server in ${dir}"
	"${EROOT}"/usr/sbin/mcp-proxy-gen-tls -d "${dir}" >/dev/null
	eend $? || ewarn "mcp-proxy-gen-tls failed: run it by hand (mcp-proxy-gen-tls -d ${dir})"
}

pkg_postinst() {
	if [[ -z ${ROOT} ]]; then
		pkg_config
	elif [[ ! -e ${EROOT}${CONFDIR}/server.key ]]; then
		ewarn "No key pair in ${EROOT}${CONFDIR}: run 'emerge --config ${CATEGORY}/${PN}' on the target system."
	fi

	if [[ -n ${REPLACING_VERSIONS} ]] && ! grep -q '"upload_dir"' "${EROOT}${CONFDIR}"/mcp-proxy-server.json 2>/dev/null; then
		elog "Clients can now upload and download files (proxy__upload, proxy__download): merge the new"
		elog "mcp-proxy-server.json with dispatch-conf/etc-update, or add"
		elog "  \"upload_dir\": \"${EPREFIX}${UPLOADDIR}\""
	fi
	if [[ -n ${REPLACING_VERSIONS} ]] && grep -q '/var/lib/mcp-proxy-server/uploads' "${EROOT}${CONFDIR}"/mcp-proxy-server.json 2>/dev/null; then
		elog "The default upload_dir is now ${EPREFIX}${UPLOADDIR}, the directory of the filesystem"
		elog "service. To switch, set it in ${EPREFIX}${CONFDIR}/mcp-proxy-server.json, move the files"
		elog "  mv /var/lib/mcp-proxy-server/uploads/* ${EPREFIX}${UPLOADDIR}/"
		elog "and restart mcp-proxy-server."
	fi

	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "The certificate only names this host (local names, localhost, local IPs). Add the"
		elog "public name clients use, keeping the secret key and so the client keys:"
		elog "  mcp-proxy-gen-tls -k -n mcp.example.com    (then restart mcp-proxy-server)"
		elog
		elog "Configuration: ${EPREFIX}${CONFDIR}/mcp-proxy-server.json"
		elog "  listen host/port, public_key_file/secret_key_file, max_workers"
		elog "Services (Claude \"mcpServers\" JSON) live in ${EPREFIX}${CONFDIR}/mcp-available.d:"
		elog "  mcp-proxy-services list"
		elog "  mcp-proxy-services enable filesystem"
		elog "After updating an MCP server, restart the services: mcp-proxy-services reload [NAME]"
		elog "Calls time out after request_timeout_ms (2 minutes); a service file can set its own"
		elog "\"request_timeout_ms\" for tools that run longer."
		elog "The MCP servers they launch (npx, uvx, python, ...) must be installed separately."
		elog
		elog "Create a key for each client (it is signed with server.key, run as root):"
		elog "  mcp-proxy-keygen [-d DAYS] CLIENT"
		elog "and give the client the key and ${EPREFIX}${CONFDIR}/server.crt:"
		elog "  mcp-proxy-client --server https://HOST:8765 --ca-cert server.crt --token KEY"
		elog
		elog "Uploaded files go to the shared folder ${EPREFIX}${UPLOADDIR} (upload_dir), the same"
		elog "for every client; proxy__download serves its files, worker nodes replicate them."
		elog
		elog "server.key is readable by root only: start mcp-proxy-server as root, or give"
		elog "the account that runs it read access to the key."
	fi

	local conf="${EROOT}${CONFDIR}/mcp-proxy-server.json"
	if [[ -z ${REPLACING_VERSIONS} ]] || { [[ -f ${conf} ]] && ! grep -q '"workers"' "${conf}"; }; then
		elog
		elog "Process pools and worker nodes: add \"pool\" to a service (instances, concurrency,"
		elog "ram_mb, workers) to run several processes of it; other machines join with"
		elog "  mcp-proxy-client --server https://HOST:8765 --ca-cert server.crt --token KEY --worker"
		elog "once their client name is in \"workers\": {\"allowed_clients\": [...]} of"
		elog "${EPREFIX}${CONFDIR}/mcp-proxy-server.json. Each machine is benchmarked (CPU, RAM)"
		elog "and calls go to the fastest free process. See README.md."
	fi

	if [[ -n ${REPLACING_VERSIONS} ]]; then
		elog
		elog "upload_dir is now one folder shared by every client (no <client>/ subfolder):"
		elog "files uploaded before stay in their old subfolders. While the proxy has a file"
		elog "open it holds <file>.lock; workers replicate the files their calls name."
		elog
		elog "A service file can set \"request_timeout_ms\" (1000..86400000) to replace the global"
		elog "timeout for its calls. mcp-proxy-client now waits for that timeout instead of sending"
		elog "its own 120 s, unless it is started with --timeout-ms: update the clients too."
	fi
}
