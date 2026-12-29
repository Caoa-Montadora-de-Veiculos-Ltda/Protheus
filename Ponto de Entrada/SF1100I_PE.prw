#Include "TOTVS.ch"

/*/{Protheus.doc} SF1100I
Ponto de entrada do documento de entrada (MATA103), dentro da transação, depois de gravar a nota e os títulos a pagar e antes
da compensação automática com o adiantamento do pedido.
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@return  Nil
@see     https://tdn.totvs.com/pages/releaseview.action?pageId=6085802
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
/*/
User Function SF1100I()

	//Imposto já retido no PA do pedido: abatimento no título da nota - chamado 001068
	If FindFunction("U_F0119912")
		U_F0119912()
	EndIf

Return Nil
