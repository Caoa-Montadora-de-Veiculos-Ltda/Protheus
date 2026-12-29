#Include "TOTVS.ch"

/*/{Protheus.doc} MT100AG
Ponto de entrada do documento de entrada (MATA103), depois da confirmação da tela e antes da gravação (inclusão,
classificação e exclusão).
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@return  Nil
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
/*/
User Function MT100AG()

	//Exclusão da nota com o abatimento do imposto retido no PA: SE2 no título da nota para o estorno da compensação - chamado 001068
	If FindFunction("U_F0119914")
		U_F0119914()
	EndIf

Return Nil
