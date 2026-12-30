# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="Function parser library, the fork used by openEMS and CSXCAD"
HOMEPAGE="https://github.com/thliebig/fparser"
EGIT_REPO_URI="https://github.com/thliebig/fparser.git"

LICENSE="LGPL-3"
SLOT="0"

src_configure() {
	local mycmakeargs=( -DLIB_SUFFIX="$(get_libdir | sed s/^lib//)" )
	cmake_src_configure
}
