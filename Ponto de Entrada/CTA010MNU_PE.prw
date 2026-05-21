#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} CTA010MNU
Ponto de Entrada menu Tipo de Revisão, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 16/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function CTA010MNU()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('CN0',CN0->(Recno()))", 0, 0, 0, NIL})
    Endif
Return aRotina
