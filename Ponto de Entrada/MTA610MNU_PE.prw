#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} F050ROT
Ponto de Entrada menu Contas a Pagar, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA610MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SH1',SH1->(Recno()))", 0, 2, 0, NIL})
    Endif
Return Nil
