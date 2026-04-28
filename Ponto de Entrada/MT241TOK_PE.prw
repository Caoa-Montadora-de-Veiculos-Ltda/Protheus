#include "Protheus.ch"

/*/{Protheus.doc} MT120OK_PE
@author 	Evandro Mariano
@version  	P12.1.23
@since  	14/07/2023
@return  	NIL
@obs        Ponto de entrada do MATA241 localizado apos a confirmação da inclusao
@project
@history    
*/ 
 
User Function MT241TOK()

    Local _lRet     := .T.
    Local _aArea    := GetArea()
    Local lUserAut  := .F.
    Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS
    local _cTM      := SuperGetMv('CMV_EST006',.F.,"502|503")
     
    If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
        If  cTM $ _cTM .and. Empty(cCC)
	         Alert("Atenção!!! Para movimentos com a TM: " +cTM+ " é obrigatório informar o centro de custo:")  
	        _lRet := .F.    
        Endif
    Else
        lUserAut := U_ZGENUSER( RetCodUsr() ,"MT241TOK",.F.)
        If lUserAut 
    		_lRet := .T.
        else
            _lRet := .F.
            ApMsgAlert( "Usuário não autorizado para realizar movimentação multipla.","Aviso... [ MT241TOK ]" )
        EndIf
   EndIf
     	
    RestArea(_aArea)

Return(_lRet)
