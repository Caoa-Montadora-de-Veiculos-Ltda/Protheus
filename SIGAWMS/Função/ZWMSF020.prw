/*/{Protheus.doc} ZWMSF020
Liberar a edição do campo p/ módulo específico
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	24/03/2025
@return  	NIL
@obs
@project
@history
/*/
User Function ZWMSF020()
Local _cMod   := cModulo
Local _lRet   := .T.

If _cMod == "WMS"

    //M->B1_DESC==1     //Habilita o campo p/ edição
    _lRet  := .F.

else

    //M->B1_DESC<>1     //Desabilita o campo p/ edição
    _lRet   := .T.
    Return(_lRet)
  
Endif

Return(_lRet)
