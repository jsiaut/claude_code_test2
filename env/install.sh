#!/bin/sh
# Installe les chaînes de compilation et d'exécution des 20 langages du banc, aux versions de env/toolchains.txt et aux
# chemins que lisent les build.sh, puis les outils, les deux moteurs de référence et les données du banc OLAP. Pour
# Ubuntu 24.04 (x86-64), en root, avec un accès au réseau. Les étapes des chaînes ont été écrites et rejouées sur
# l'image des sessions Claude Code dans le cloud (24 et 28 novembre 2026) ; l'étape olap reprend les commandes qui
# ont construit les données mesurées (28 novembre) et n'a été rejouée que sur une machine où tout était en place.
#
# Usage : sh env/install.sh              tout (les chaînes déjà en place sont sautées)
#         sh env/install.sh zig go       seulement ces étapes
#         sh env/install.sh --list       liste des étapes
#
# Durée : environ 2 h sur 4 cœurs, dont 35 min pour GCC, 20 pour Chapel, 20 pour OxCaml et 20 pour les données ;
# disque : environ 50 Gio, dont 12 pour LLVM 23, 4 pour OxCaml, 10 pour les données et 5 d'archives dans /opt/dl
# (empreintes SHA-256 vérifiées), effaçables ensuite. Sources compilées : /opt/src. Après l'installation :
# sh tools/versions.sh > env/toolchains.txt
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
DL=/opt/dl
SRC=/opt/src
J=$(nproc)
export DEBIAN_FRONTEND=noninteractive
mkdir -p "$DL" "$SRC"

say() { printf '== %s\n' "$*"; }

# fetch <url> <fichier dans /opt/dl> <sha256> : télécharge si absent, vérifie l'empreinte
fetch() {
  [ -f "$DL/$2" ] || curl -fL --retry 4 --retry-delay 5 -o "$DL/$2.part" "$1"
  [ -f "$DL/$2" ] || mv "$DL/$2.part" "$DL/$2"
  got=$(sha256sum "$DL/$2" | cut -d' ' -f1)
  [ "$got" = "$3" ] || { rm -f "$DL/$2"; echo "$2 : empreinte $got, attendue $3 (archive effacée)" >&2; exit 1; }
}

# has <texte> <commande...> : vrai si la commande répond et que sa sortie contient le texte
has() {
  want=$1; shift
  out=$("$@" 2>&1) || return 1
  case "$out" in *"$want"*) return 0 ;; *) return 1 ;; esac
}

# ---------------------------------------------------------------------------------------------------- paquets
step_apt() {
  say "paquets du système"
  if [ ! -f /usr/share/keyrings/llvm.gpg ]; then
    curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key | gpg --dearmor -o /usr/share/keyrings/llvm.gpg
  fi
  for v in 21 22; do
    echo "deb [signed-by=/usr/share/keyrings/llvm.gpg] http://apt.llvm.org/noble/ llvm-toolchain-noble-$v main"
  done > /etc/apt/sources.list.d/llvm.list
  apt-get update -q
  apt-get install -y -q --no-install-recommends \
    build-essential cmake ninja-build git curl ca-certificates gnupg xz-utils unzip pkg-config tzdata \
    python3 python3-venv libpython3-dev \
    libgmp-dev libmpfr-dev libmpc-dev zlib1g-dev gnat-13 \
    llvm-18 clang-18 lld-18 llvm-21-dev llvm-22-dev clang-22 libclang-22-dev libclang-cpp22-dev \
    libxml2-dev libsqlite3-dev libffi-dev libedit-dev libncurses-dev libcurl4-openssl-dev libzstd-dev libz3-dev \
    libicu74 libnuma1
}

# ---------------------------------------------------------------------------------------------------- GCC 16
# C++ (g++), Fortran (gfortran), Ada (gnat), et C en seconde chaîne (gcc). Compilé depuis l'archive officielle, sans
# amorçage en trois étapes (le compilateur produit est le même ; ses bibliothèques sont compilées par lui-même).
# Les binaires du banc chargent les bibliothèques d'exécution de ce GCC (libstdc++, libgfortran, libgomp), inscrites
# en tête des chemins de l'éditeur de liens dynamique : celles d'Ubuntu 24.04 (GCC 14) n'ont pas les symboles de C++26.
step_gcc16() {
  if has "16.2.0" /opt/gcc-16/bin/gcc-16 --version && has "16.2.0" /opt/gcc-16/bin/gnatmake-16 --version \
     && [ -f /etc/ld.so.conf.d/000-gcc-16.conf ]; then return; fi
  say "GCC 16.2.0 (c, c++, fortran, ada) : environ 40 min"
  fetch https://ftp.gnu.org/gnu/gcc/gcc-16.2.0/gcc-16.2.0.tar.xz gcc-16.2.0.tar.xz \
    e6738e29597f733270731aa90600f37ffdc045079dfc27ec7e8192cc81085c3e
  rm -rf "$SRC/gcc-16.2.0" "$SRC/gcc-16-build"
  tar -C "$SRC" -xf "$DL/gcc-16.2.0.tar.xz"
  mkdir "$SRC/gcc-16-build"
  (cd "$SRC/gcc-16-build" && ../gcc-16.2.0/configure --prefix=/opt/gcc-16 --program-suffix=-16 \
    --enable-languages=c,c++,fortran,ada --disable-multilib --disable-bootstrap > configure.log 2>&1 \
    && make -j"$J" > make.log 2>&1 && make install > install.log 2>&1)
  rm -rf "$SRC/gcc-16-build" "$SRC/gcc-16.2.0"
  echo /opt/gcc-16/lib64 > /etc/ld.so.conf.d/000-gcc-16.conf
  ldconfig
}

# ---------------------------------------------------------------------------------------------------- LLVM 23 (C)
# clang 23.1.5, archive officielle du projet LLVM : le dépôt apt.llvm.org ne garde que la dernière construction de la
# branche 23 (23.1.6 depuis le 16 novembre 2026). Sert au C, à Nim (compilateur C de sa sortie) et à C3.
step_llvm23() {
  if has "clang version 23.1.5" clang-23 --version; then return; fi
  say "LLVM 23.1.5 (clang-23)"
  fetch https://github.com/llvm/llvm-project/releases/download/llvmorg-23.1.5/LLVM-23.1.5-Linux-X64.tar.xz \
    LLVM-23.1.5-Linux-X64.tar.xz f72edb0b36580ece7f52e23858f00c18fad4e87395ea7ad05d7e55c39f8fc78a
  rm -rf /opt/llvm-23
  mkdir /opt/llvm-23
  tar -C /opt/llvm-23 --strip-components=1 -xf "$DL/LLVM-23.1.5-Linux-X64.tar.xz"
  ln -sf /opt/llvm-23/bin/clang /usr/local/bin/clang-23
}

# ---------------------------------------------------------------------------------------------------- archives binaires
# untar <archive> <répertoire> [composants à retirer] : remplace le répertoire par le contenu de l'archive
untar() {
  rm -rf "$2"
  mkdir -p "$2"
  tar -C "$2" --strip-components="${3:-1}" -xf "$DL/$1"
}

# Zig : version de développement 0.18, la seule que le banc emploie (son vectoriseur de boucles manque à la 0.17).
# ziglang.org ne garde pas ses archives de développement comme ses versions stables.
step_zigdev() {
  if has "0.18.0-dev.1298+4a0817482" /opt/zig-dev/zig version; then return; fi
  say "Zig 0.18.0-dev.1298+4a0817482"
  fetch https://ziglang.org/builds/zig-x86_64-linux-0.18.0-dev.1298+4a0817482.tar.xz \
    zig-x86_64-linux-0.18.0-dev.1298+4a0817482.tar.xz \
    e9a2ca22a64f89be010442fd18edbab647256684a395685279b13de02e7528f7
  untar zig-x86_64-linux-0.18.0-dev.1298+4a0817482.tar.xz /opt/zig-dev
}

step_go() {
  if has "go1.27.3" /opt/go127/bin/go version; then return; fi
  say "Go 1.27.3"
  fetch https://go.dev/dl/go1.27.3.linux-amd64.tar.gz go1.27.3.linux-amd64.tar.gz \
    65efbc80fdc1fa2cd2631cad5b481777a68e8725f34e89f50fc6ac714e379b40
  untar go1.27.3.linux-amd64.tar.gz /opt/go127
}

step_julia() {
  if has "1.13.3" /opt/julia/bin/julia --version; then return; fi
  say "Julia 1.13.3"
  fetch https://julialang-s3.julialang.org/bin/linux/x64/1.13/julia-1.13.3-linux-x86_64.tar.gz \
    julia-1.13.3-linux-x86_64.tar.gz 5c61cb4b40332cb5a3504e7779e2f5dac093caa4a1116ded19f01413f85c63e4
  untar julia-1.13.3-linux-x86_64.tar.gz /opt/julia
}

step_nim() {
  if has "2.2.12" /opt/nim/bin/nim --version; then return; fi
  say "Nim 2.2.12"
  fetch https://nim-lang.org/download/nim-2.2.12-linux_x64.tar.xz nim-2.2.12-linux_x64.tar.xz \
    7df1611449a6842af69322aa2c1206942982650a5f6bc0d37bc8ec109932f638
  untar nim-2.2.12-linux_x64.tar.xz /opt/nim
}

# Deux autres machines virtuelles Java, pour des témoins (olap/witness/java_jdk25, java_graal). OpenJDK 25.0.2 :
# construction d'Oracle sous GPL, empreinte publiée. Oracle GraalVM 25.6.5.1 (JDK 25.0.5.1) : sous sa licence
# gratuite (GFTC), qui permet l'usage et n'interdit pas de publier des mesures ; l'archive n'a pas d'empreinte
# publiée à son adresse, celle-ci est celle relevée le 6 décembre 2026.
step_jdk25() {
  if has "25.0.2" /opt/jdk25/bin/java -version; then return; fi
  say "OpenJDK 25.0.2"
  fetch https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/openjdk-25.0.2_linux-x64_bin.tar.gz \
    openjdk-25.0.2_linux-x64_bin.tar.gz 555ce0821e4fe175ea50d54518cd6fbece9663c1998de529bc6ce429534457df
  untar openjdk-25.0.2_linux-x64_bin.tar.gz /opt/jdk25
}

step_graalvm() {
  if has "GraalVM 25.6.5.1" /opt/graalvm/bin/java -version; then return; fi
  say "Oracle GraalVM 25.6.5.1"
  fetch https://gds.oracle.com/download/graal/25i6/archive/graalvm-jdk-25i6-25.0.5.1_linux-x64_bin.tar.gz \
    graalvm-jdk-25i6-25.0.5.1_linux-x64_bin.tar.gz c258365739c022ee2189bc83dac72c3627f34cb0b02668e4bd3969380ed54b69
  untar graalvm-jdk-25i6-25.0.5.1_linux-x64_bin.tar.gz /opt/graalvm
}

# OpenJDK 27.0.1.0.3 : construction d'Oracle sous GPL (jdk.java.net, archives)
step_jdk() {
  if has "27.0.1.0.3" /opt/jdk27/bin/java -version; then return; fi
  say "OpenJDK 27.0.1.0.3"
  fetch https://download.java.net/java/GA/jdk27.0.1.0.3/b14170c9b2de463d9b89442c6db3e384/1/GPL/openjdk-27.0.1.0.3_linux-x64_bin.tar.gz \
    openjdk-27.0.1.0.3_linux-x64_bin.tar.gz 256199399aaddc6d66919b5de90794b4263e4ab312aa56692cb63b70a0abef41
  untar openjdk-27.0.1.0.3_linux-x64_bin.tar.gz /opt/jdk27
}

step_dotnet() {
  if has "10.0.403" /opt/dotnet/dotnet --version; then return; fi
  say ".NET SDK 10.0.403"
  fetch https://builds.dotnet.microsoft.com/dotnet/Sdk/10.0.403/dotnet-sdk-10.0.403-linux-x64.tar.gz \
    dotnet-sdk-10.0.403-linux-x64.tar.gz cd7224fe8e8ba57c15f1601439ff8785a1a72b54ae5c89dd5302a32dcfbddf18
  untar dotnet-sdk-10.0.403-linux-x64.tar.gz /opt/dotnet 0
}

step_swift() {
  if has "Swift version 6.4.2" /opt/swift/usr/bin/swiftc --version; then return; fi
  say "Swift 6.4.2"
  fetch https://download.swift.org/swift-6.4.2-release/ubuntu2404/swift-6.4.2-RELEASE/swift-6.4.2-RELEASE-ubuntu24.04.tar.gz \
    swift-6.4.2-RELEASE-ubuntu24.04.tar.gz 2e9ebec040ad459dd89a6d093a02d8314939135104850fae4d5c0f174fb3ba8c
  untar swift-6.4.2-RELEASE-ubuntu24.04.tar.gz /opt/swift
}

# ---------------------------------------------------------------------------------------------------- sources
# clone <dépôt> <répertoire> <étiquette ou commit> : sources à une révision donnée, sans l'historique
clone() {
  rm -rf "$2"
  git init -q "$2"
  git -C "$2" fetch -q --depth 1 "$1" "$3"
  git -C "$2" checkout -q FETCH_HEAD
}

# Odin dev-2026-10 (84bc3fc), compilé contre LLVM 22, la version que choisit son script quand elle est installée
step_odin() {
  if has "dev-2026-10:84bc3fc" /opt/src/odin/odin version; then return; fi
  say "Odin dev-2026-10"
  clone https://github.com/odin-lang/Odin "$SRC/odin" dev-2026-10
  (cd "$SRC/odin" && LLVM_CONFIG=llvm-config-22 make release-native > build.log 2>&1)
}

# C3 0.8.5 (d1b1e44), compilé contre LLVM 23.1.5
step_c3() {
  if has "d1b1e4451716a34e9c5eb46b78999ff92e71c3a1" "$SRC/c3c/build/c3c" --version; then return; fi
  say "C3 0.8.5"
  step_llvm23
  clone https://github.com/c3lang/c3c "$SRC/c3c" d1b1e4451716a34e9c5eb46b78999ff92e71c3a1
  cmake -S "$SRC/c3c" -B "$SRC/c3c/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DC3_FETCH_LLVM=OFF \
    -DLLVM_DIR=/opt/llvm-23/lib/cmake/llvm > "$SRC/c3c/cmake.log" 2>&1
  cmake --build "$SRC/c3c/build" -j "$J" > "$SRC/c3c/build.log" 2>&1
}

# Rust 1.99.1 par rustup (installé au besoin) ; devient la chaîne par défaut
step_rust() {
  if has "rustc 1.99.1" rustc --version; then return; fi
  say "Rust 1.99.1"
  if ! command -v rustup > /dev/null; then
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --default-toolchain none
    ln -sf "$HOME/.cargo/bin/rustup" "$HOME/.cargo/bin/rustc" /usr/local/bin/
  fi
  rustup toolchain install 1.99.1 --profile minimal
  rustup default 1.99.1
}

# Free Pascal 3.2.2 : archive officielle, installée par son install.sh (réponses : préfixe, ni EDI, ni documentation,
# ni démonstrations) ; configuration /opt/fpc/etc/fpc.cfg écrite par samplecfg
step_fpc() {
  if has "3.2.2" /opt/fpc/bin/fpc -iV && [ -f /opt/fpc/etc/fpc.cfg ]; then return; fi
  say "Free Pascal 3.2.2"
  fetch https://downloads.freepascal.org/fpc/dist/3.2.2/x86_64-linux/fpc-3.2.2.x86_64-linux.tar \
    fpc-3.2.2.x86_64-linux.tar 5adac308a5534b6a76446d8311fc340747cbb7edeaacfe6b651493ff3fe31e83
  untar fpc-3.2.2.x86_64-linux.tar "$SRC/fpc-install"
  rm -rf /opt/fpc
  (cd "$SRC/fpc-install" && printf '/opt/fpc\nn\nn\nn\ny\n' | bash install.sh > install.log 2>&1)
  mkdir -p /opt/fpc/etc
  /opt/fpc/lib/fpc/3.2.2/samplecfg /opt/fpc/lib/fpc/3.2.2 /opt/fpc/etc > /dev/null
  rm -rf "$SRC/fpc-install"
}

# Free Pascal de développement (3.3.1, commit 0cbc16b5 du 5 décembre 2026), construit de ses sources par la 3.2.2,
# deux fois. Avec son générateur de code natif : /opt/fpc-dev (témoin pascal_native). Avec son générateur de code
# LLVM : /opt/fpc-llvm, le compilateur du portage (docs/V7.md, 35 et 36). Ce générateur annonce LLVM 7 à 17 ; il est
# employé avec clang 18, en lui déclarant la version 17.0 (-Clv17.0), et lié par lld 18 (-XLL), l'éditeur de liens
# GNU refusant les tables d'exceptions qu'il produit. Seuls le compilateur et sa bibliothèque d'exécution sont
# installés : les utilitaires ne se lient pas ainsi, et le banc n'en a pas besoin.
step_fpcdev() {
  if has "3.3.1" /opt/fpc-llvm23/lib/fpc/3.3.1/ppcx64 -iV && has "3.3.1" /opt/fpc-llvm/lib/fpc/3.3.1/ppcx64 -iV \
     && has "3.3.1" /opt/fpc-dev/lib/fpc/3.3.1/ppcx64 -iV && [ -f /opt/fpc-llvm23/etc/fpc.cfg ] \
     && [ -f /opt/fpc-llvm/etc/fpc.cfg ] && [ -f /opt/fpc-dev/etc/fpc.cfg ]; then return; fi
  step_fpc
  step_llvm23
  say "Free Pascal 3.3.1 de développement : natif, puis LLVM avec clang 18, puis LLVM avec clang 23"
  c=0cbc16b5a63f71dcae305a19f2fd709632ce2801
  fetch https://gitlab.com/freepascal.org/fpc/source/-/archive/$c/source-$c.tar.gz fpc-source-$c.tar.gz \
    4a25d071006046f6f3f65713afd288fed75addd7a8c9573209541bd13daab7a6
  untar fpc-source-$c.tar.gz "$SRC/fpc-dev"
  old=/opt/fpc/lib/fpc/3.2.2/ppcx64
  new="-Clv17.0 -XlS-18 -XLL -FD/opt/fpc-llvm/bin"
  new23="-Clv17.0 -XlS-23 -XLL -FD/opt/fpc-llvm23/bin"
  rm -rf /opt/fpc-dev /opt/fpc-llvm /opt/fpc-llvm23
  mkdir -p /opt/fpc-llvm/bin /opt/fpc-llvm23/bin
  ln -s /usr/bin/ld.lld-18 /opt/fpc-llvm/bin/ld.lld
  ln -s /opt/llvm-23/bin/ld.lld /opt/fpc-llvm23/bin/ld.lld
  (
    cd "$SRC/fpc-dev"
    make all FPC=$old > build-native.log 2>&1
    cp utils/fpcm/bin/x86_64-linux/fpcmake "$SRC/fpcmake-3.3.1"
    make compiler_install rtl_install FPC="$PWD/compiler/ppcx64" FPCMAKE="$SRC/fpcmake-3.3.1" \
      INSTALL_PREFIX=/opt/fpc-dev > install-native.log 2>&1
    make distclean FPC=$old > /dev/null 2>&1
    make compiler_cycle LLVM=1 FPC=$old OPTNEW="$new" > build-llvm.log 2>&1
    # le cycle laisse une bibliothèque d'exécution compilée avec les données de son optimisation globale : la refaire
    make rtl_clean rtl_all LLVM=1 FPC="$PWD/compiler/ppcx64" OPT="$new" >> build-llvm.log 2>&1
    make compiler_install rtl_install LLVM=1 FPC="$PWD/compiler/ppcx64" FPCMAKE="$SRC/fpcmake-3.3.1" OPT="$new" \
      INSTALL_PREFIX=/opt/fpc-llvm > install-llvm.log 2>&1
    # la même chose avec le clang et le lld du banc (LLVM 23) : la chaîne du portage Pascal
    make distclean FPC=$old > /dev/null 2>&1
    make compiler_cycle LLVM=1 FPC=$old OPTNEW="$new23" > build-llvm23.log 2>&1
    make rtl_clean rtl_all LLVM=1 FPC="$PWD/compiler/ppcx64" OPT="$new23" >> build-llvm23.log 2>&1
    make compiler_install rtl_install LLVM=1 FPC="$PWD/compiler/ppcx64" FPCMAKE="$SRC/fpcmake-3.3.1" OPT="$new23" \
      INSTALL_PREFIX=/opt/fpc-llvm23 > install-llvm23.log 2>&1
  )
  libgcc=$(dirname "$(gcc -print-libgcc-file-name)")
  for p in dev llvm llvm23; do
    mkdir -p /opt/fpc-$p/etc
    printf -- '-Fu/opt/fpc-%s/lib/fpc/3.3.1/units/x86_64-linux/rtl\n-Fl%s\n' "$p" "$libgcc" > /opt/fpc-$p/etc/fpc.cfg
  done
  rm -rf "$SRC/fpc-dev" "$SRC/fpcmake-3.3.1"
}

# Mojo 1.2.0 : paquet « mojo » de PyPI, dans un environnement virtuel du Python du système
step_mojo() {
  if has "Mojo 1.2.0" /opt/mojo-venv/bin/mojo --version; then return; fi
  say "Mojo 1.2.0"
  rm -rf /opt/mojo-venv
  /usr/bin/python3 -m venv /opt/mojo-venv
  /opt/mojo-venv/bin/pip install -q mojo==1.2.0
}

# GHC 9.14.1 : distribution binaire pour Ubuntu 24.04 ; -fllvm passe par LLVM 18 (opt, llc, clang du système)
step_ghc() {
  if has "version 9.14.1" /opt/ghc/bin/ghc --version; then return; fi
  say "GHC 9.14.1"
  fetch https://downloads.haskell.org/~ghc/9.14.1/ghc-9.14.1-x86_64-ubuntu24_04-linux.tar.xz \
    ghc-9.14.1-x86_64-ubuntu24_04-linux.tar.xz 530f0861d1d7b45476c158a9e68aa89987687aaf9939df7a15995c45726e2344
  untar ghc-9.14.1-x86_64-ubuntu24_04-linux.tar.xz "$SRC/ghc-bindist"
  rm -rf /opt/ghc
  (cd "$SRC/ghc-bindist" && ./configure --prefix=/opt/ghc LLC=llc-18 OPT=opt-18 LLVMAS=clang-18 > configure.log 2>&1 \
    && make install > install.log 2>&1)
  rm -rf "$SRC/ghc-bindist"
}

# ---------------------------------------------------------------------------------------------------- OxCaml
# OxCaml 5.4.0-ox7 (étiquette du 21 septembre 2026, la dernière au 28 octobre), construit depuis ses sources par la
# recette de son paquet opam (oxcaml-compiler.5.4.0-ox7 du dépôt oxcaml/opam-repository), sans opam : amorçage par
# OCaml 5.4.0, dune 3.23.1 et menhir 20231231, puis le compilateur (optimiseur flambda2, runtime 5). 20 minutes.
step_oxcaml() {
  if has "5.4.0-ox7" cat /opt/oxcaml/RELEASE && has "flambda2: true" /opt/oxcaml/bin/ocamlopt -config; then return; fi
  say "OxCaml 5.4.0-ox7"
  apt-get install -y -q --no-install-recommends rsync autoconf
  tag=5.4.0-ox7
  commit=16927fa9eaa8f8b7e09263ac99019f25f89817a1
  menhir=menhir-20231231-d3d815e4f554da68b8c247241c8f8678926eecaa
  b="$SRC/oxcaml-$tag"
  fetch https://github.com/ocaml/ocaml/releases/download/5.4.0/ocaml-5.4.0.tar.gz ocaml-5.4.0.tar.gz \
    6fcf1b192e389e54c4f5cb51306ab2baee2a54a25b1770366de5a8b42695996e
  fetch https://github.com/ocaml/dune/releases/download/3.23.1/dune-3.23.1.tbz dune-3.23.1.tbz \
    93b4e7157f6ba8feb61cfc5f86008efd2c59037ba78a017d92b4abf30632348f
  fetch https://gitlab.inria.fr/fpottier/menhir/-/archive/20231231/archive.tar.gz menhir-20231231.tar.gz \
    df39956b3c07323e8edc447e773a386c1dc9036c27951e8517c231a88039c7f6
  rm -rf "$b"
  GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 --branch "$tag" https://github.com/oxcaml/oxcaml "$b"
  [ "$(git -C "$b" rev-parse HEAD)" = "$commit" ] || { echo "oxcaml $tag : commit inattendu" >&2; exit 1; }
  (cd "$b" && echo "(dirs (:standard \\ init_deps dune-3.23.1 $menhir ocaml-5.4.0))" >> dune \
    && tar -xf "$DL/ocaml-5.4.0.tar.gz" && tar -xf "$DL/dune-3.23.1.tbz" && tar -xf "$DL/menhir-20231231.tar.gz" \
    && (cd ocaml-5.4.0 && ./configure --prefix "$b/init_deps" --disable-ocamldoc > configure.log 2>&1 \
      && make -j"$J" > build.log 2>&1 && make install > install.log 2>&1) \
    && export PATH="$b/init_deps/bin:$PATH" \
    && (cd dune-3.23.1 && ocaml boot/bootstrap.ml -j "$J" > boot.log 2>&1 \
      && ./_boot/dune.exe build dune.install --release --profile dune-bootstrap -j "$J" > build.log 2>&1 \
      && ./_boot/dune.exe install --root "$b/dune-3.23.1" --prefix "$b/init_deps/" dune > install.log 2>&1) \
    && (cd "$menhir" && dune build --profile release --root "$b/$menhir" @install -j "$J" > build.log 2>&1 \
      && dune install --prefix "$b/init_deps/" -p menhirLib,menhir -j "$J" > install.log 2>&1) \
    && autoconf \
    && ./configure --enable-middle-end=flambda2 --enable-runtime5 --enable-stack-checks --enable-poll-insertion \
      --enable-multidomain --disable-warn-error --prefix=/opt/oxcaml "--with-dune=$b/init_deps/bin/dune" \
      > configure.log 2>&1 \
    && (unset INSIDE_DUNE; make -j"$J" > build.log 2>&1) \
    && rm -rf /opt/oxcaml && make install > install.log 2>&1)
  echo "$tag $commit" > /opt/oxcaml/RELEASE
  rm -rf "$b"
}

# LDC 1.43.0 : sources officielles, compilées contre LLVM 21 du système avec DMD 2.113.0 ; /opt/ldc est l'arbre de
# construction (les paquets officiels de LDC embarquent LLVM 22)
step_ldc() {
  if has "based on DMD v2.113.0 and LLVM 21.1.8" /opt/ldc/bin/ldc2 --version; then return; fi
  say "LDC 1.43.0 (LLVM 21)"
  fetch https://github.com/ldc-developers/ldc/releases/download/v1.43.0/ldc-1.43.0-src.tar.gz ldc-1.43.0-src.tar.gz \
    d655aad0daf0ce9a17b2ffffb947bb79ec6968bc7fb88bc918316dbe78c616e7
  fetch https://downloads.dlang.org/releases/2.x/2.113.0/dmd.2.113.0.linux.tar.xz dmd.2.113.0.linux.tar.xz \
    b342ab8bd40cc0c46407692b31d7cd69661ff01da686234f426949e881727294
  untar ldc-1.43.0-src.tar.gz "$SRC/ldc"
  untar dmd.2.113.0.linux.tar.xz "$SRC/dmd2"
  rm -rf /opt/ldc
  mkdir /opt/ldc
  (cd /opt/ldc && cmake "$SRC/ldc" -G Ninja -DCMAKE_BUILD_TYPE=Release -DLLVM_CONFIG=/usr/bin/llvm-config-21 \
    -DD_COMPILER="$SRC/dmd2/linux/bin64/dmd" > cmake.log 2>&1 && ninja > build.log 2>&1)
}

# Chapel 2.10.0 : sources officielles, LLVM 22 du système, mêmes variables que olap/chapel/build.sh (le runtime est
# compilé pour le processeur de la machine)
step_chapel() {
  if has "chpl version 2.10.0" "$SRC/chapel/bin/linux64-x86_64/chpl" --version; then return; fi
  say "Chapel 2.10.0 (LLVM 22) : environ 20 min"
  fetch https://github.com/chapel-lang/chapel/releases/download/2.10.0/chapel-2.10.0.tar.gz chapel-2.10.0.tar.gz \
    55234b391e32757fbdcf78a4c9517a1f0f8075e4d73a68005fc4ac251ef6b5d4
  untar chapel-2.10.0.tar.gz "$SRC/chapel"
  (cd "$SRC/chapel" && export CHPL_HOME="$SRC/chapel" CHPL_LLVM=system CHPL_LLVM_CONFIG=/usr/bin/llvm-config-22 \
    CHPL_TARGET_CPU=native CHPL_COMM=none CHPL_RE2=none CHPL_GMP=none CHPL_UNWIND=none CHPL_LIB_PIC=none \
    && make -j"$J" > build.log 2>&1)
}

# ---------------------------------------------------------------------------------------------------- banc OLAP
# Outils du banc (environnement Python : DuckDB, pyarrow, numpy), ClickHouse (binaire officiel), puis les données
# (docs/V7.md, 5 et 29) : TPC-H aux échelles 10 et 0,1 par le générateur de DuckDB, vingt partitions de ClickBench
# (téléchargées : 2,7 Gio, empreintes dans olap/data/hits.sha256) et leur extrait, SIFT1M (téléchargé : 525 Mo,
# empreinte dans olap/data/sift.sha256) et ses 10 000 premiers vecteurs, écrits dans le format commun, puis chargés
# dans le stockage de chaque moteur. Chaque partie déjà en place au format courant (MSC2) est sautée.
step_olap() {
  py=/opt/olap-venv/bin/python
  d=/opt/olap/data
  if [ ! -x $py ] || ! $py -c "import duckdb, pyarrow, numpy, h5py, faiss" 2> /dev/null; then
    say "outils du banc OLAP (/opt/olap-venv)"
    [ -x $py ] || python3 -m venv /opt/olap-venv
    /opt/olap-venv/bin/pip install -q -r "$ROOT/olap/tools/requirements.txt"
  fi
  fresh() { grep -q '"format": "MSC2"' "$d/$1/manifest.json" 2> /dev/null; }  # données au format courant ?
  if ! has "26.11.5.8" /opt/clickhouse/usr/bin/clickhouse --version; then
    say "ClickHouse 26.11.5.8"
    fetch https://packages.clickhouse.com/tgz/stable/clickhouse-common-static-26.11.5.8-amd64.tgz \
      clickhouse-common-static-26.11.5.8-amd64.tgz 9d1037c9ff4f2e7d850c1c2e9bdd4d5f97e692b0a04fee30af26097f969ae2c8
    untar clickhouse-common-static-26.11.5.8-amd64.tgz /opt/clickhouse
  fi
  mkdir -p $d
  fresh sf10 || { say "TPC-H, échelle 10"; $py "$ROOT/olap/tools/make_data.py" tpch 10 $d/sf10; }
  fresh sf01 || { say "TPC-H, échelle 0,1"; $py "$ROOT/olap/tools/make_data.py" tpch 0.1 $d/sf01; }
  if ! fresh hits20; then
    say "ClickBench, vingt partitions"
    $py "$ROOT/olap/tools/make_data.py" hits 0,5,10,15,20,25,30,35,40,45,50,55,60,65,70,75,80,85,90,95 $d/hits20
  fi
  if ! fresh hits_small; then
    say "ClickBench, extrait"
    mkdir -p $d/hits_small
    [ -e $d/hits_small/parquet ] || ln -s ../hits20/parquet $d/hits_small/parquet  # les mêmes partitions
    $py "$ROOT/olap/tools/make_data.py" hits small $d/hits_small
  fi
  fresh sift || { say "SIFT1M"; $py "$ROOT/olap/tools/make_data.py" sift full $d/sift; }
  fresh sift_small || { say "SIFT1M, extrait"; $py "$ROOT/olap/tools/make_data.py" sift small $d/sift_small; }
  for t in tpch:sf10 tpch:sf01 hits:hits20 hits:hits_small sift:sift sift:sift_small; do  # stockage de DuckDB et de ClickHouse
    [ -d $d/${t#*:}/clickhouse ] || { say "moteurs : ${t#*:}"; $py "$ROOT/olap/tools/engines.py" load ${t%:*} $d/${t#*:}; }
  done
}

STEPS="apt gcc16 llvm23 zigdev go julia nim jdk jdk25 graalvm dotnet swift odin c3 rust fpc fpcdev mojo ghc oxcaml"
STEPS="$STEPS ldc chapel olap"

main() {
  if [ "${1:-}" = "--list" ]; then echo "$STEPS"; exit 0; fi
  for s in ${@:-$STEPS}; do
    case " $STEPS " in *" $s "*) ;; *) echo "étape inconnue : $s (étapes : $STEPS)" >&2; exit 2 ;; esac
    "step_$s"
  done
  say "terminé"
}

main "$@"; exit  # sur une ligne : le script peut être modifié pendant qu'il tourne
