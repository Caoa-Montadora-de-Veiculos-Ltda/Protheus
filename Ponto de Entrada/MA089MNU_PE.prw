#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MA089MNU
Ponto de Entrada menu Tes Inteligente, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MA089MNU()
Local _aRotUser := {}
    If Type("aRotina") == "A"
        AAdd(aRotina, {"Audit Trail" , "U_ZGENAUDIT('SFM',SFM->(Recno()))", 0, 0, 0, NIL})
        _aRotUser := aRotina
    Endif
Return _aRotUser
