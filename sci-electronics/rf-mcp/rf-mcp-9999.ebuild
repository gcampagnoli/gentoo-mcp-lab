# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..13} )

inherit git-r3 multiprocessing python-single-r1

DESCRIPTION="MCP server running openEMS simulations, self-contained in /opt/rf-mcp"
HOMEPAGE="https://github.com/gcampagnoli/rf-mcp"
EGIT_REPO_URI="https://github.com/gcampagnoli/rf-mcp.git"

# openEMS and its libraries are built from these tested commits.
FPARSER_COMMIT="4b9c845b449b520c4b8c5f23c74cd04820084f81"
CSXCAD_COMMIT="4ccdcbf7f4df2f3040483177bf9b0798ca9aa23b"
OPENEMS_COMMIT="74da1f2ac49aa626c3c288bc73e949f1b7f4836d"

LICENSE="AGPL-3+ GPL-3+ LGPL-3+"
SLOT="0"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"
# The Python packages come from PyPI wheels, they are not portage packages.
QA_PREBUILT="opt/rf-mcp/venv/*"

# Only C++ libraries and tools come from the system: no dev-python package.
DEPEND="
	dev-libs/boost:=
	dev-libs/tinyxml[stl]
	sci-libs/hdf5:=[hl]
	sci-mathematics/cgal:=
	sys-libs/zlib:=
"
RDEPEND="
	${PYTHON_DEPS}
	${DEPEND}
	net-proxy/mcp-proxy-server
"
BDEPEND="
	${PYTHON_DEPS}
	dev-build/cmake
"

PREFIX_OPT="/opt/rf-mcp"

src_unpack() {
	git-r3_src_unpack

	local repo commit
	for repo in fparser:${FPARSER_COMMIT} CSXCAD:${CSXCAD_COMMIT} openEMS:${OPENEMS_COMMIT}; do
		commit=${repo#*:}
		repo=${repo%:*}
		git-r3_fetch "https://github.com/thliebig/${repo}.git" "${commit}"
		git-r3_checkout "https://github.com/thliebig/${repo}.git" "${WORKDIR}/${repo}"
	done

	# The only phase of a live ebuild with network access: get the wheels here.
	"${PYTHON}" -m venv "${WORKDIR}/bvenv" || die
	"${WORKDIR}"/bvenv/bin/pip download --disable-pip-version-check --no-cache-dir \
		--only-binary=:all: --dest "${WORKDIR}/wheels" \
		numpy h5py cython setuptools wheel || die "pip download failed"
}

rf_cmake() {
	local name=$1
	shift
	cmake -S "${WORKDIR}/${name}" -B "${WORKDIR}/build-${name}" \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="${EPREFIX}${PREFIX_OPT}" \
		-DLIB_SUFFIX="$(get_libdir | sed s/^lib//)" \
		-DENABLE_RPATH=OFF \
		-DCMAKE_INSTALL_RPATH="${EPREFIX}${PREFIX_OPT}/$(get_libdir)" \
		"$@" || die
	cmake --build "${WORKDIR}/build-${name}" -j "$(makeopts_jobs)" || die
	DESTDIR="${T}/stage" cmake --install "${WORKDIR}/build-${name}" || die
}

src_compile() {
	local stage="${T}/stage${EPREFIX}${PREFIX_OPT}"

	rf_cmake fparser
	rf_cmake CSXCAD -DFPARSER_ROOT_DIR="${stage}"
	# CPU engine only: the GPU backends would be picked up from the build host.
	CXXFLAGS="${CXXFLAGS} -I${stage}/include" rf_cmake openEMS \
		-DFPARSER_ROOT_DIR="${stage}" -DCSXCAD_ROOT_DIR="${stage}" \
		-DENABLE_HIP=OFF -DENABLE_SYCL=OFF

	local pip=( "${WORKDIR}"/bvenv/bin/pip --disable-pip-version-check --no-cache-dir )
	"${pip[@]}" install --no-index --find-links "${WORKDIR}/wheels" numpy h5py cython setuptools wheel || die

	local -x CSXCAD_INSTALL_PATH_IGNORE=1 CSXCAD_NOSCM=1 OPENEMS_INSTALL_PATH_IGNORE=1 OPENEMS_NOSCM=1
	local -x CFLAGS="${CFLAGS} -I${stage}/include" CXXFLAGS="${CXXFLAGS} -I${stage}/include"
	local -x CPPFLAGS="${CPPFLAGS} -I${stage}/include"
	local -x LDFLAGS="${LDFLAGS} -L${stage}/$(get_libdir) -Wl,-rpath,${EPREFIX}${PREFIX_OPT}/$(get_libdir)"
	# CSXCAD first: the openEMS extension imports its .pxd files.
	"${pip[@]}" wheel --no-build-isolation --no-deps -w "${WORKDIR}/own" "${WORKDIR}/CSXCAD/python" || die
	"${pip[@]}" install --no-index --no-deps "${WORKDIR}"/own/*.whl || die
	"${pip[@]}" wheel --no-build-isolation --no-deps -w "${WORKDIR}/own" "${WORKDIR}/openEMS/python" || die
}

src_install() {
	local venv="${ED}${PREFIX_OPT}/venv"

	dodir /opt
	cp -a "${T}/stage${EPREFIX}${PREFIX_OPT}" "${ED}/opt/" || die

	"${PYTHON}" -m venv "${venv}" || die
	"${venv}"/bin/pip install --disable-pip-version-check --no-cache-dir --no-compile \
		--no-index --find-links "${WORKDIR}/wheels" numpy h5py "${WORKDIR}"/own/*.whl || die
	# pip records the path of the wheel it installed, inside the build directory.
	find "${venv}" -name direct_url.json -delete || die
	# The venv was created inside the image: drop the image path from its scripts.
	grep -rIlF "${D}" "${venv}" | xargs -r sed -i "s|${D}||g" || die

	local site=$("${venv}"/bin/python -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
	cp -r "${S}/rfmcp" "${site}/" || die

	printf '#!/bin/sh\nexec "%s" -I -m rfmcp.server "$@"\n' "${EPREFIX}${PREFIX_OPT}/venv/bin/python" \
		> "${T}/rf-mcp" || die
	dobin "${T}/rf-mcp"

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

	# Stripping would damage the libraries shipped inside the wheels.
	dostrip -x "${PREFIX_OPT}/venv"
}

pkg_postinst() {
	elog "Everything Python is in ${EPREFIX}${PREFIX_OPT}/venv, nothing in the system site-packages."
	elog "Enable the service with:  mcp-proxy-services enable rf"
	elog "Jobs and Touchstone files are kept in /srv/mcp/files/rf (RF_MCP_DIR in rf.json)."
}
