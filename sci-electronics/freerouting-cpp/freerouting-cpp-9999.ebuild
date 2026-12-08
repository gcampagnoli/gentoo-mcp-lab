# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v3

EAPI=8

inherit cmake git-r3 xdg

DESCRIPTION="C++ port of the Freerouting PCB autorouter (Specctra DSN/SES)"
HOMEPAGE="https://github.com/gcampagnoli/freerouting-cpp"
EGIT_REPO_URI="https://github.com/gcampagnoli/freerouting-cpp.git"

LICENSE="GPL-3"
SLOT="0"
IUSE="gui test"
RESTRICT="!test? ( test )"

# Boost is used header-only (geometry, multiprecision and, for the tests, Boost.Test).
DEPEND="
	>=dev-libs/boost-1.80
	gui? ( >=dev-cpp/gtkmm-4.10:4.0 )
"
RDEPEND="
	gui? ( >=dev-cpp/gtkmm-4.10:4.0 )
"
BDEPEND="
	gui? ( virtual/pkgconfig )
"

DOCS=( README.md )

src_prepare() {
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DFREEROUTING_BUILD_CLI=ON
		-DFREEROUTING_BUILD_GUI=$(usex gui)
		-DFREEROUTING_BUILD_TESTS=$(usex test)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
	)
	cmake_src_configure
}
