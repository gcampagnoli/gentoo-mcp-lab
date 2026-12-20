# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake multilib

DESCRIPTION="Parallel SPICE-compatible analog circuit simulator"
HOMEPAGE="https://xyce.sandia.gov/ https://github.com/Xyce/Xyce"
SRC_URI="https://github.com/Xyce/Xyce/archive/refs/tags/Release-${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/Xyce-Release-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64"
RESTRICT="test"

RDEPEND="
	=sci-libs/xyce-trilinos-16.1.0
	sys-cluster/openmpi[fortran]
	>=sci-libs/amd-3.3.2
	>=sci-libs/klu-2.3.1
	>=sci-libs/suitesparseconfig-7.8.3
	virtual/blas
	virtual/lapack
"
DEPEND="${RDEPEND}"
BDEPEND="
	sys-devel/bison
	sys-devel/flex
"

src_configure() {
	export CC=mpicc CXX=mpicxx
	local mycmakeargs=(
		"-DTrilinos_ROOT=${ESYSROOT}/usr/$(get_libdir)/xyce-trilinos/16.1.0"
		"-DCMAKE_INSTALL_LIBDIR=$(get_libdir)"
		"-DCMAKE_INSTALL_DOCDIR=share/doc/${PF}"
		-DXyce_USE_SUPERBUILD=OFF
		-DXyce_PLUGIN_SUPPORT=OFF
		-DBUILD_TESTING=OFF
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install

	# Fallback if Xyce's CMakeLists ignores CMAKE_INSTALL_LIBDIR
	if [[ -e "${ED}/usr/lib/libxyce.so" && "$(get_libdir)" != "lib" ]]; then
		dodir "/usr/$(get_libdir)"
		mv "${ED}/usr/lib/libxyce.so"* "${ED}/usr/$(get_libdir)/" || die
		rmdir "${ED}/usr/lib" 2>/dev/null || true
	fi

	# Fallback if Xyce's CMakeLists installs directly to /usr/doc
	if [[ -d "${ED}/usr/doc" ]]; then
		dodir "/usr/share/doc/${PF}"
		mv "${ED}/usr/doc/"* "${ED}/usr/share/doc/${PF}/" || die
		rm -rf "${ED}/usr/doc"
	fi
}