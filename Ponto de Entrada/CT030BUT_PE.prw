#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CT030BUT
Ponto de Entrada menu Centro de Custo Valor, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 19/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function CT030BUT()
Local _aParam       := PARAMIXB[1]                                  As Array
Local _aRotina      := If(ValType(_aParam) == "A",_aParam,{})       As Array
    //Qaundo não for passado como matriz zerar pois não é o processo do menu
    If Len(ValType(_aRotina)) > 0 .And. ValType(_aRotina[1]) <> "A"  //foi enviado somente um item isto pode acontecer na
        _aRotina    := AClone({})
        Aadd(_aRotina,_aParam)
    Endif 
    AAdd(_aRotina, {"Audit Trail" , "U_ZGENAUDIT('CTT',CTT->(Recno()))", 0, 0, 0, NIL})
Return _aRotina
