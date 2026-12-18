# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake multilib toolchain-funcs

DESCRIPTION="Trilinos numerical libraries configured for Xyce MPI"
HOMEPAGE="https://trilinos.github.io/ https://xyce.sandia.gov/"
SRC_URI="https://github.com/trilinos/Trilinos/archive/refs/tags/trilinos-release-16-1-0.tar.gz -> trilinos-${PV}.tar.gz"
S="${WORKDIR}/Trilinos-trilinos-release-16-1-0"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
RESTRICT="test"

RDEPEND="
	sys-cluster/openmpi[fortran]
	>=sci-libs/amd-3.3.2
	>=sci-libs/klu-2.3.1
	>=sci-libs/suitesparseconfig-7.8.3
	virtual/blas
	virtual/lapack
"
DEPEND="${RDEPEND}"
BDEPEND="virtual/fortran"

src_configure() {
	# Use the same MPI compiler wrappers for Trilinos and Xyce.
	export CC=mpicc CXX=mpicxx FC=mpifort F77=mpifort
	local mycmakeargs=(
		-C "${FILESDIR}/trilinos-MPI-base.cmake"
		"-DCMAKE_INSTALL_PREFIX=/usr/$(get_libdir)/xyce-trilinos/${PV}"
		-DCMAKE_INSTALL_LIBDIR=lib
		-DBUILD_SHARED_LIBS=ON
		-DTrilinos_ENABLE_TESTS=OFF
		-DTrilinos_ENABLE_EXAMPLES=OFF
		"-DAMD_INCLUDE_DIRS=${ESYSROOT}/usr/include"
		"-DAMD_LIBRARY_DIRS=${ESYSROOT}/usr/$(get_libdir)"
		"-DKLU_INCLUDE_DIRS=${ESYSROOT}/usr/include"
		"-DKLU_LIBRARY_DIRS=${ESYSROOT}/usr/$(get_libdir)"
	)
	cmake_src_configure
}
