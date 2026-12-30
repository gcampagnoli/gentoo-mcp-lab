# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="C++ library to describe geometrical objects and materials, for openEMS"
HOMEPAGE="https://github.com/thliebig/CSXCAD"
EGIT_REPO_URI="https://github.com/thliebig/CSXCAD.git"

LICENSE="LGPL-3+"
SLOT="0"

DEPEND="
	dev-libs/boost:=
	dev-libs/tinyxml[stl]
	sci-libs/fparser:=
	sci-libs/hdf5:=[hl]
	sci-mathematics/cgal:=
"
RDEPEND="${DEPEND}"

src_configure() {
	local mycmakeargs=( -DLIB_SUFFIX="$(get_libdir | sed s/^lib//)" )
	cmake_src_configure
}
