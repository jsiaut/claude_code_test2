! Décodage d'une largeur W, fixée par le préprocesseur (olap.F90 inclut ce fichier une fois par largeur) : un groupe de
! 64 valeurs occupe W mots, les positions sont des constantes. Deux formes, comme la référence : quand W divise 64,
! chaque valeur tient dans un mot ; sinon, deux mots voisins sont toujours combinés et le groupe est déroulé.
  subroutine unpack_/**/W(inp, out, n, base)
    integer(int64), intent(in) :: inp(0:*)
    integer(int32), intent(out) :: out(0:*)
    integer(int32), intent(in) :: n, base
    integer(int64) :: g, j, o  ! indices sur 64 bits : sous -fwrapv, une somme d'indices de 32 bits ne se vectorise pas
#if 64 / W * W == 64
    o = 0
    do g = 0, n - 1, 64
      do j = 0, 63
        out(g + j) = int(iand(shiftr(inp(o + shiftr(j * W, 6)), iand(j * W, 63_int64)), shiftl(1_int64, W) - 1), int32) + base
      end do
      o = o + W
    end do
#else
    integer(int64) :: v
    o = 0
    do g = 0, n - 1, 64
      !GCC$ unroll 64
      do j = 0, 63
        v = ior(shiftr(inp(o + shiftr(j * W, 6)), iand(j * W, 63_int64)), &
                shiftl(shiftl(inp(o + shiftr(j * W, 6) + 1), 1), 63 - iand(j * W, 63_int64)))
        out(g + j) = int(iand(v, shiftl(1_int64, W) - 1), int32) + base
      end do
      o = o + W
    end do
#endif
  end subroutine
