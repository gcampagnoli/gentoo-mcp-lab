# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )
DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=standalone

inherit distutils-r1 git-r3

DESCRIPTION="Python interface of CSXCAD"
HOMEPAGE="https://github.com/thliebig/CSXCAD"
EGIT_REPO_URI="https://github.com/thliebig/CSXCAD.git"
S="${WORKDIR}/${P}/python"
EGIT_CHECKOUT_DIR="${WORKDIR}/${P}"

LICENSE="LGPL-3+"
SLOT="0"

DEPEND="
	sci-libs/csxcad:=
	dev-python/numpy:=[${PYTHON_USEDEP}]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-python/cython[${PYTHON_USEDEP}]
	dev-python/setuptools[${PYTHON_USEDEP}]
"

src_compile() {
	# The C++ library is the installed one; no version lookup through setuptools_scm.
	local -x CSXCAD_INSTALL_PATH_IGNORE=1 CSXCAD_NOSCM=1
	distutils-r1_src_compile
}
