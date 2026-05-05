#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MA030ROT
Ponto de Entrada menu Cliente, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MA030ROT()
Local _aRotUser := {}
    AAdd(_aRotUser, {"Audit Trail" , "U_ZGENAUDIT('SA1',SA1->(Recno()))", 0, 0, 0, NIL})
Return _aRotUser
