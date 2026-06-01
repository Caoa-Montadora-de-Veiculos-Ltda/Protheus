#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} AF271TP
Ponto de Entrada menu Grupo de Bens, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 19/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/


User Function AF271TP()
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SNG',SNG->(Recno()))", 0, 0, 0, NIL})
    Endif
Return Nil
