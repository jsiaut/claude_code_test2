#!/bin/sh
# Chapel 2.10 (compilé depuis les sources, back-end LLVM 22) : chpl --fast (sans vérifications), CPU natif.
set -e
cd "$(dirname "$0")"
export CHPL_HOME=/opt/src/chapel CHPL_LLVM=system CHPL_LLVM_CONFIG=/usr/bin/llvm-config-22 CHPL_TARGET_CPU=native
export CHPL_COMM=none CHPL_RE2=none CHPL_GMP=none CHPL_UNWIND=none CHPL_LIB_PIC=none
$CHPL_HOME/bin/linux64-x86_64/chpl --fast olap.chpl -o olap_p
