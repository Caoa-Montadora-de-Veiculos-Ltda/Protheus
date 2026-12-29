#Include "Protheus.Ch"
#Include "TOTVS.Ch"

/*
=====================================================================================
Programa.:              FA050GRV
Autor....:              FSW
Data.....:              29/07/2024
Descricao / Objetivo:   Validacoes apos a gravação do titulo
=====================================================================================
Histórico de Alterações:

** 29/07/2024 - CAOA - Gilvan Reis - inlcusao da funcao U_F0119908
** 08/12/2026 - CAOA - Joni Lima - Chamado 001042 - PCC do PA incluido pelo pedido (U_F0119909)
** 09/12/2026 - CAOA - Joni Lima - Chamado 001042 - PCC do PA passa para o pagamento: retirada a chamada do U_F0119909 na inclusao

=====================================================================================
*/
User Function FA050GRV()
	Local cAcao := ""
	Local nMan := 0

	//28/08/2025 - CAOA - Adicionado | Nao chamar PE na API de integração Contas a pagar.
	//fExecTit - Funcao Execauto da API REST Contas a PAgar.
	IF FWisInCallStack("fExecTit")
		Return Nil
	ENDIF

	//28/07/2025 - CAOA - Inclui vinculo Pedido compras x financeiro
	If FWisInCallStack("U_F0119902")
		//Chamado 001042 (09/12/2026): o PA do pedido nasce só com o IRRF; o PCC é retido no pagamento do PA (U_F0119909 no FA090TIT/F240TBOR)

		If IsBlind()
			U_F0119908(SC7->C7_FILIAL,"P",SC7->C7_NUM,SE2->E2_PREFIXO,SE2->E2_NUM,SE2->E2_PARCELA,SE2->E2_TIPO,SE2->E2_FORNECE,SE2->E2_LOJA,SE2->E2_VALOR)
		Else
			RptStatus({|| U_F0119908(SC7->C7_FILIAL,"P",SC7->C7_NUM,SE2->E2_PREFIXO,SE2->E2_NUM,SE2->E2_PARCELA,;
                        SE2->E2_TIPO,SE2->E2_FORNECE,SE2->E2_LOJA,SE2->E2_VALOR)}, "Aguarde...", "Vinculando PA ao financeiro, executando rotina...")
		EndIf

	EndIf

	//Função para gravar o historico no título - E1_HIST|E2_HIST
	If !FWisInCallStack("U_F0119902")

		If IsBlind()
			U_EVSHISTOR(Funname())
		Else
			RptStatus({|| U_EVSHISTOR(Funname())}, "Aguarde...", "Gerando historico padrão...")
		EndIf

	EndIf

	If FindFunction("U_F0121601") .And. U_F0121601() .And. FindFunction("U_F0121603")
		cAcao := "A"
		If Type("nTipo") == "N"
			nMan := nTipo
		ElseIf Type("nManut") == "N"
			nMan := nManut
		EndIf
		If Select("SE2") > 0 .And. SE2->(!Eof()) .And. SE2->(RecNo()) > 0 .And. !Empty(SE2->E2_NUM)
			If AllTrim(SE2->E2_TIPO) == "PA"
				cAcao := "C"
			ElseIf nMan == 7
				cAcao := "D"
			EndIf
		EndIf
		U_F0121603(cAcao)
	EndIf

	If FindFunction("U_F0121603") .And. Select("SE2") > 0 .And. SE2->(!Eof()) .And. SE2->(RecNo()) > 0 .And. !Empty(SE2->E2_NUM)
		If AllTrim(SE2->E2_TIPO) == "INV"
			If FwIsInCallStack("EICDI501") .Or. FwIsInCallStack("EICDI502")
				U_F0121603("A", "2")
			EndIf
		EndIf
	EndIf

	
	If FWisInCallStack("U_F0122310")

		If Findfunction("U_F0122320") .and.  FWisInCallStack("EICAP100")
			U_F0122320(.T.)
		Else
			U_F0122320(.F.)
		Endif

	Endif

Return Nil
