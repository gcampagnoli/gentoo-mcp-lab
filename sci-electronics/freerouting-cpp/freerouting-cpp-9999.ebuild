# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v3

EAPI=8

inherit cmake flag-o-matic git-r3 xdg

DESCRIPTION="C++ port of the Freerouting PCB autorouter (Specctra DSN/SES)"
HOMEPAGE="https://github.com/gcampagnoli/freerouting-cpp"
EGIT_REPO_URI="https://github.com/gcampagnoli/freerouting-cpp.git"

LICENSE="GPL-3"
SLOT="0"
IUSE="gui +mimalloc test"
RESTRICT="!test? ( test )"

# Boost is used header-only (geometry, multiprecision and, for the tests, Boost.Test).
DEPEND="
	>=dev-libs/boost-1.80
	gui? ( >=dev-cpp/gtkmm-4.10:4.0 )
	mimalloc? ( >=dev-libs/mimalloc-2:= )
"
RDEPEND="
	gui? ( >=dev-cpp/gtkmm-4.10:4.0 )
	mimalloc? ( >=dev-libs/mimalloc-2:= )
"
BDEPEND="
	gui? ( virtual/pkgconfig )
"

DOCS=( README.md )

# Release appends "-O3 -DNDEBUG" after CXXFLAGS (the default RelWithDebInfo would append -O2,
# which wins over the -O3 set in src_configure).
CMAKE_BUILD_TYPE="Release"

src_prepare() {
	cmake_src_prepare
}

src_configure() {
	# The autorouter is CPU bound (maze search over geometry objects): always build with -O3,
	# replacing the optimization level of the system CFLAGS/CXXFLAGS (or adding it if none).
	if is-flagq '-O*'; then
		replace-flags '-O*' -O3
	else
		append-flags -O3
	fi

	local mycmakeargs=(
		-DFREEROUTING_BUILD_CLI=ON
		-DFREEROUTING_BUILD_GUI=$(usex gui)
		-DFREEROUTING_BUILD_TESTS=$(usex test)
		-DFREEROUTING_USE_MIMALLOC=$(usex mimalloc)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
	)
	cmake_src_configure
}
