// v7 (docs/V7.md ; olap/SPEC.md) : niveau portable du banc OLAP en Chapel. Ses primitives sont dans olap.chpl ; ce
// module ne porte que le nom du niveau et ce que special.chpl, module de même nom, définit de son côté.
module Level {
  param special = false;
  param levelName = "p";
  record PartsS { }            // tampons de partition du niveau spécialisé : sans objet ici
  inline proc prefetch(p) { }  // jamais appelée : ses appels sont sous « if special »
}
