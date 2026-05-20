#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} CFG019MNU
Ponto de Entrada menu Transportadora, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function CFG019MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SM4',SM4->(Recno()))", 0, 2, 0, NIL})
    Endif    
Return Nil
