{ Engendre unpack_gen.inc : une routine de décodage par largeur (fpc gen_unpack.pas && ./gen_unpack). Le langage n'a
  pas de généricité sur les constantes et son compilateur ne déroule pas ces boucles : le texte est écrit par ce
  programme. Un groupe de 64 valeurs occupe W mots ; la position de chaque valeur est une constante, et le texte sait
  d'avance lesquelles chevauchent deux mots. }
{$mode objfpc}{$H+}
program gen_unpack;

var
  f: Text;
  w, j, idx, sh: Integer;
  mask: QWord;
begin
  Assign(f, 'unpack_gen.inc');
  Rewrite(f);
  WriteLn(f, '{ Code engendré par gen_unpack.pas ; ne pas modifier. }');
  for w := 1 to 32 do
  begin
    mask := (QWord(1) shl w) - 1;
    WriteLn(f);
    WriteLn(f, 'procedure unpack_', w, '(inp: PU64; outp: P32; n, base: UInt32);');
    WriteLn(f, 'var');
    WriteLn(f, '  g: UInt32;');
    WriteLn(f, 'begin');
    WriteLn(f, '  g := 0;');
    WriteLn(f, '  while g < n do');
    WriteLn(f, '  begin');
    for j := 0 to 63 do
    begin
      idx := (j * w) shr 6;
      sh := (j * w) and 63;
      if sh + w <= 64 then
        WriteLn(f, '    outp[', j, '] := Int32(UInt32((inp[', idx, '] shr ', sh, ') and ', mask, ') + base);')
      else
        WriteLn(f, '    outp[', j, '] := Int32(UInt32(((inp[', idx, '] shr ', sh, ') or (inp[', idx + 1, '] shl ',
          64 - sh, ')) and ', mask, ') + base);');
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
