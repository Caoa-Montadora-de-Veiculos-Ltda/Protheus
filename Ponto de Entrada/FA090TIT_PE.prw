#Include "TOTVS.ch"

/*/{Protheus.doc} FA090TIT
Ponto de entrada da Baixa Automática de títulos a pagar (FINA090, também pela Baixa Autom. das Funções Contas a Pagar),
executado para cada título marcado, com a SE2 posicionada, dentro da transação e antes de o padrão ler o saldo do título.
PARAMIXB: {cBanco, cAgencia, cConta, cCheque}. Retorno .T. baixa o título; .F. pula o título.
Chamado 001042: no pagamento do PA sem movimento bancário retém o PIS, COFINS e CSLL (U_F0119909); o movimento sai pelo líquido.
@type    User function
@author  Joni Lima
@since   09/12/2026
@version 12.1.2510
@return  logical, .T. para baixar o título
@see     https://tdn.totvs.com/pages/releaseview.action?pageId=6071158
@history 09/12/2026; Joni Lima; Chamado 001042 - criação
/*/
User Function FA090TIT() as logical

	Local lRet	as logical

	lRet := .T.

	If AllTrim(SE2->E2_TIPO) == "PA" .And. FindFunction("U_F0119909")
		lRet := U_F0119909("FINA090")
	EndIf

Return lRet
