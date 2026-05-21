#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} MA050ROT
Ponto de Entrada menu Transportadora, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MA050ROT()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SA4',SA4->(Recno()))", 0, 2, 0, NIL})
    Endif    
Return Nil
