#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} MTA201MNU
Ponto de Entrada menu Revisao Estrutura, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA201MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SG5',SG5->(Recno()))", 0, 0, 0, NIL})
    Endif
Return Nil
