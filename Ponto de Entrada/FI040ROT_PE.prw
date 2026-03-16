#INCLUDE "PROTHEUS.CH"

//------------------------------------------------------------------
/*/{Protheus.doc} FI040ROT
    O ponto de entrada FI040ROT permite incluir novos itens no menu aRotina. 
	O novo item será incluso na rotina de Contas a Receber 
	e também na rotina de Funções a Receber no botão referente ao Ctas. a Receber.

	Importante ressaltar que o ponto de entrada deve ser utilizado para inclusão 
	de novos item e não para alterar as posições do menu original, 
	pois esta deve ser mantida mesmo após um novo item ser adicionado.

@author     Claudio Guidi 
@since 		08/04/2025  
@version 	1.0
@type 		User function
/*/
//------------------------------------------------------------------- 
User Function FI040ROT()
	Local aRotRet	:= AClone(PARAMIXB)
		
	aAdd(aRotRet, {"Boletos - CAOA"		,"U_MULTIBOL()"	, 0 , 0 })

Return aRotRet
