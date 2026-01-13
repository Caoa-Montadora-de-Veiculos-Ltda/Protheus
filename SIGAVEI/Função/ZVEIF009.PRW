#include "Protheus.ch"
 
/*-------------------------------------------------------------------------------------------
{Protheus.doc} CODTES
RDMAKE para pegar o conteudo de MKPCMP Usando a função Posicione() 
@type:      User Function
@author:    Jose Reynaldo
@Data:      10/01/2026
@desc.:     RDMAKE para pegar o conteudo de MKPCMP
             Usando a função Posicione() 
/*/
 
User Function ZVEIF009()
Local aArea     := GetArea()
Local aAreaVRK  := VRK->(GetArea())
Local _cCodTES  := M->VRK_CODTES 
Local _cMKPCMP  := ' '   
Local _cSTAT    := '0' 
Local _cXBASST  := M->VRK_XBASST                                       
 
_cMKPCMP := Posicione('SF4',1,xFilial('SF4')+_cCodTES,'F4_MKPCMP')
_cSTAT   := _cMKPCMP

//MsgAlert('Mostrar a TES e MKPCMP ' + _cCodTES + ' e Status: '+ _cSTAT +' Atenção!')

If  xFilial('SF4') == '2010022001' .and. _cSTAT == '1'
    _cXBASST := 0
Endif
 
RestArea(aArea)
RestArea(aAreaVRK)
 
Return(_cXBASST)
