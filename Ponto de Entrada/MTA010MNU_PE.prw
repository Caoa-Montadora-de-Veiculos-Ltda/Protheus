#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} MTA010MNU
Ponto de Entrada menu Cadastro de Produto, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA010MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SB1',SB1->(Recno()))", 0, 0, 0, NIL})
    Endif
Return aRotina
