// Témoin go_pgo (docs/V7.md, 31) : profil du processeur écrit dans le fichier que nomme OLAP_PROFILE. Ce fichier
// n'entre que dans le binaire instrumenté qui produit le profil, jamais dans le binaire mesuré.
package main

import (
	"os"
	"runtime/pprof"
)

func init() {
	if p := os.Getenv("OLAP_PROFILE"); p != "" {
		f, err := os.Create(p)
		if err != nil {
			die("profil : " + err.Error())
		}
		if err := pprof.StartCPUProfile(f); err != nil {
			die("profil : " + err.Error())
		}
	}
}

func stopProfile() { pprof.StopCPUProfile() }
