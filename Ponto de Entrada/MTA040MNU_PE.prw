#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} MTA040MNU
Ponto de Entrada menu Vendedores, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA040MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SA3',SA3->(Recno()))", 0, 2, 0, NIL})
    Endif    
Return Nil
