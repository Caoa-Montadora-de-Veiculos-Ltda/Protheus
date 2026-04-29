#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} PCP200MNU
Ponto de Entrada menu Estrutura de Produto, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 16/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function PCP200MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SG1',SG1->(Recno()))", 0, 0, 0, NIL})
    Endif
Return aRotina
