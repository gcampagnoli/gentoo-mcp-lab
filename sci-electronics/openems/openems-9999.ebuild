# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="Electromagnetic field solver using the FDTD method"
HOMEPAGE="https://openems.de/ https://github.com/thliebig/openEMS"
EGIT_REPO_URI="https://github.com/thliebig/openEMS.git"

LICENSE="GPL-3+"
SLOT="0"

DEPEND="
	dev-libs/boost:=
	dev-libs/tinyxml[stl]
	sci-libs/csxcad:=
	sci-libs/fparser:=
	sci-libs/hdf5:=[hl]
	sys-libs/zlib:=
"
RDEPEND="${DEPEND}"

src_configure() {
	# CPU engine only: the GPU backends would be picked up from the build host.
	local mycmakeargs=(
		-DLIB_SUFFIX="$(get_libdir | sed s/^lib//)"
		-DENABLE_HIP=OFF
		-DENABLE_SYCL=OFF
	)
	cmake_src_configure
}
