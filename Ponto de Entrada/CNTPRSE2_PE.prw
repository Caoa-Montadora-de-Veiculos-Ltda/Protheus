#INCLUDE "Protheus.Ch"

/*/{Protheus.doc} CNTPRSE2

Função chamada na geração dos títulos financeiro de previsão do contrato

@author 	Gilvan Reis
@since  	27/01/26
@           SIGAGCT   
@history    
/*/

User Function CNTPRSE2()//Implementações específicas

	//Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If Findfunction("U_F0129101") 
		U_F0129101(Funname())
	EndIf

Return
