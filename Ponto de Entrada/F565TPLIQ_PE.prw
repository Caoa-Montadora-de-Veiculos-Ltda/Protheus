#include "totvs.ch"

/*/{Protheus.doc} F565TPLIQ

Ponto de entrada que permite a manipulação do título de liquidação. 
É chamado logo na geração da SE2 do título de liquidação, estando posicionado no mesmo.

@author 	Gilvan Reis
@since  	28/01/26
/*/

User Function F565TPLIQ()
    
    //Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If Findfunction("U_F0129101")
		U_F0129101(Funname())
	EndIf

Return
