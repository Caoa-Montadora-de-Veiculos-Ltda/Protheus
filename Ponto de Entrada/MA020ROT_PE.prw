#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MA020ROT
Ponto de Entrada menu Fornecedor, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MA020ROT()
Local _aRotUser := {}
    AAdd(_aRotUser , {"Audit Trail" , "U_ZGENAUDIT('SA2',SA2->(Recno()))", 0, 0, 0, NIL})
Return _aRotUser

