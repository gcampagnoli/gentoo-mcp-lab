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
		-DXyce_USE_SUPERBUILD=OFF
		-DXyce_PLUGIN_SUPPORT=OFF
		-DBUILD_TESTING=OFF
	)
	cmake_src_configure
}
