#include "totvs.ch"

/*/{Protheus.doc} MT103NTZ
Seleciona natureza no documento de entrada
@type  Function
@author Wanderley Silva	
@since 13/03/2025
@see https://tdn.totvs.com/display/public/PROT/MT103NTZ+-+Seleciona+natureza+no+documento+de+entrada
@history 16/05/2025; Wanderley M Silva; Ajustes conforme MIT31 onde a Z31 passou a ser Exclusiva por filial
/*/

User function MT103NTZ()          

Local cRetNat := ParamIxb[1]     // natureza Padrão (A2_NATUREZ)
Local aArea   := GetArea()

Private _cFornece := cA100For
Private _cLojaFor := cLoja


ZE1->(dbSetOrder(1))
If ZE1->(dbSeek(xFilial("ZE1") + _cFornece + _cLojaFor ))
    cRetNat:= ZE1->ZE1_NATURE
Endif

RestArea(aArea)

Return cRetNat


