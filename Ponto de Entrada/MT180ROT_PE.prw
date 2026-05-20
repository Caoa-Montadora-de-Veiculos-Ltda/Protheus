#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MT180ROT
Ponto de Entrada menu MT180ROT, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 19/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MT180ROT()
Local _aRotUser := {}
    AAdd(_aRotUser, {"Audit Trail" , "U_ZGENAUDIT('SB5',SB5->(Recno()))", 0, 0, 0, NIL})
Return _aRotUser
