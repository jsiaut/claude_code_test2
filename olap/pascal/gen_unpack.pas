{ Engendre unpack_gen.inc : une routine de décodage par largeur (fpc gen_unpack.pas && ./gen_unpack). Le langage n'a
  pas de généricité sur les constantes : le texte est écrit par ce programme. Un groupe de 64 valeurs occupe W mots ;
  la position de chaque valeur est une constante. Les mots du groupe sont d'abord lus dans des variables locales, puis
  les 64 valeurs en sont tirées : aucune lecture ne suit une écriture, et le compilateur n'a pas à supposer que la
  sortie recouvre l'entrée (le langage n'a pas de quoi le lui dire). Quand la largeur ne divise pas 64, deux mots
  voisins sont toujours combinés, sans test, comme dans la référence : les 64 affectations ont la même forme. }
{$mode objfpc}{$H+}
program gen_unpack;

var
  f: Text;
  w, j, idx, sh: Integer;
  mask: QWord;
  whole: Boolean;
begin
  Assign(f, 'unpack_gen.inc');
  Rewrite(f);
  WriteLn(f, '{ Code engendré par gen_unpack.pas ; ne pas modifier. }');
  for w := 1 to 32 do
  begin
    mask := (QWord(1) shl w) - 1;
    whole := 64 mod w = 0;  { chaque valeur tient dans un mot }
    WriteLn(f);
    WriteLn(f, 'procedure unpack_', w, '(inp: PU64; outp: P32; n, base: UInt32);');
    WriteLn(f, 'var');
    WriteLn(f, '  g: UInt32;');
    Write(f, '  ');
    for j := 0 to w - 1 + Ord(not whole) do
    begin
      if j > 0 then
        Write(f, ', ');
      if (j > 0) and (j mod 16 = 0) then
      begin
        WriteLn(f);
        Write(f, '  ');
      end;
      Write(f, 'w', j);
    end;
    WriteLn(f, ': QWord;');
    WriteLn(f, 'begin');
    WriteLn(f, '  g := 0;');
    WriteLn(f, '  while g < n do');
    WriteLn(f, '  begin');
    for j := 0 to w - 1 + Ord(not whole) do
      WriteLn(f, '    w', j, ' := inp[', j, '];');
    for j := 0 to 63 do
    begin
      idx := (j * w) shr 6;
      sh := (j * w) and 63;
      if whole then
        WriteLn(f, '    outp[', j, '] := Int32(UInt32((w', idx, ' shr ', sh, ') and ', mask, ') + base);')
      else
        WriteLn(f, '    outp[', j, '] := Int32(UInt32(((w', idx, ' shr ', sh, ') or ((w', idx + 1, ' shl 1) shl ',
          63 - sh, ')) and ', mask, ') + base);');
    end;
    WriteLn(f, '    inp := inp + ', w, ';');
    WriteLn(f, '    outp := outp + 64;');
    WriteLn(f, '    g := g + 64;');
    WriteLn(f, '  end;');
    WriteLn(f, 'end;');
  end;
  WriteLn(f);
  WriteLn(f, 'type');
  WriteLn(f, '  TUnpackFn = procedure(inp: PU64; outp: P32; n, base: UInt32);');
  WriteLn(f);
  WriteLn(f, 'const');
  Write(f, '  UNPACK_FN: array[1..32] of TUnpackFn = (');
  for w := 1 to 32 do
  begin
    if (w - 1) mod 8 = 0 then
    begin
      WriteLn(f);
      Write(f, '    ');
    end;
    Write(f, '@unpack_', w);
    if w < 32 then
      Write(f, ', ');
  end;
  WriteLn(f, ');');
  Close(f);
end.
