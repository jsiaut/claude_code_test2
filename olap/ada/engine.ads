--  v7 (docs/V7.md ; olap/SPEC.md) : le banc OLAP en Ada. Tout le moteur est dans le corps du paquet (engine.adb) ;
--  les primitives qui dépendent du niveau sont dans une sous-unité (engine-level_p.adb : niveau portable).
package Engine is
   procedure Main;
end Engine;
