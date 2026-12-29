#include "totvs.ch"
#include "protheus.ch"

/*/{Protheus.doc} MT103FIM
O ponto de entrada MT103FIM encontra-se no final da função A103NFISCAL.
Após o destravamento de todas as tabelas envolvidas na gravação
do documento de entrada, depois de fechar a operação realizada neste.
É utilizado para realizar alguma operação após a gravação da NFE.

@type function
@author CAOA
@since 28/01/2021
/*/
User function MT103FIM()

	Local aArea	  := GetArea()
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS

	If (AllTrim(FwCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
		zMontadora()
	Else
		zCaoaSp() //Executa o p.e. CaoaSp
	EndIf

	//Funcao de divisão das NCC com a mesma condição de pagamento de origem em caso de devolução
	zSplitNCC()

	//Grava Historico
	If FindFunction("U_EVSHISTOR") .And. paramIXB[1] == 3 .And. paramIXB[2] == 1
		U_EVSHISTOR(Funname())
	EndIf

	//Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If FindFunction("U_F0129101") .And. paramIXB[1] == 3 .And. paramIXB[2] == 1
		U_F0129101(Funname())
	EndIf

	//Abatimento do imposto retido no PA: só fica se a nota foi compensada com o PA - chamado 001068
	If FindFunction("U_F0119913") .And. (paramIXB[1] == 3 .Or. paramIXB[1] == 4) .And. paramIXB[2] == 1
		U_F0119913(.F.)
	EndIf

	RestArea(aArea)

Return Nil

/*
==============================================================================================
Programa.:              zMontadora
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada Montadora
===============================================================================================
*/
Static Function zMontadora()

	Local nOpcao	:= paramIXB[1]
	Local nConfirma	:= paramIXB[2]
	Local aArea		:= GetArea()
	Local ctpImp	:= ""

	ConOut("MT103FIM - INICIO")

	If FindFunction("U_CMVCOMVE") .And. nOpcao == 4 .And. nConfirma == 1 .And. MV_PAR17 == 2
		ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")

		If Posicione("ZZ8", 1, FwxFilial("ZZ8") + ctpImp, "ZZ8_TIPO") = "000005"
			Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},;
			'Integrações','Concluindo Integrações - CAOA')
		EndIf
	EndIf

	// tratamento para exclusao para o SAP
	If FindFunction("U_CMVSAP14")
		If paramIXB[1] == 5 .And. paramIXB[2] == 1 // exclusao e usuario confirmou a operacao
			U_CMVSAP14("1")
		EndIf
	EndIf

	If FindFunction("U_CMVCOM01")
		// (inclusao ou classificacao da nota) e usuario confirmou a operacao
		If (paramIXB[1] == 3 .or. paramIXB[1] == 4) .And. paramIXB[2] == 1
			U_CMVCOM01()
		EndIf
	EndIf

	// tratamento para gravacao das entidades contabeis
	If FindFunction("U_CMVSAP23")
		// (inclusao ou classificacao da nota) e usuario confirmou a operacao
		If (paramIXB[1] == 3 .or. paramIXB[1] == 4) .And. paramIXB[2] == 1 
			U_CMVSAP23()
		EndIf
	EndIf

	// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
	// EIC 108
	If FindFunction("U_ZEICF009") .And. nConfirma == 1 .And. nOpcao <> 5
		Processa({|| U_ZEICF009()}, 'EIC', 'Dados adicionais Doc Entrada (CD9)')
	EndIf

	// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
	// EIC 108
	If !(Vazio(SF1->F1_XMSGADI)) .And. nConfirma == 1
		If FindFunction("U_ZEICF017")
			Processa({|| U_ZEICF017()}, 'EIC', 'Dados adicionais Doc Entrada (CD5)')
		EndIf
	EndIf

	If FindFunction("U_ZEICF033") .And. nConfirma == 1 .And. nOpcao <> 5
		Processa({|| U_ZEICF033()}, 'EIC', 'Dados adicionais Doc Entrada (ICMS)')
	EndIf

	//GAP420  Alçada de emissao de nf no Protheu
	If nOpcao == 5 .And. nConfirma == 1 .And. ExisteSX2("ZZR") .And. FindFunction("U_ZFATF031_MVC")
		Processa({||ZMT103FUMR()},'Solicitação Remessa','Atuaizando Solicitação de Remessa - CAOA')
	EndIf

	ConOut("MT103FIM - FIM")
	RestArea(aArea)

Return Nil

/*
==============================================================================================
Programa.:              zCaoaSp
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada CaoaSp
===============================================================================================
*/
Static Function zCaoaSp()

	Local nOpcao		:= paramIXB[1]
	Local nConfirma		:= paramIXB[2]
	Local aArea			:= GetArea()
	Local ctpImp        := ""
	Local _cEnvRgLog    := Alltrim(Getmv("CMV_WSR034")) // Envia para RgLog - S/N (SIM/NAO)
	Local _cGrpPec  	:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA

	ConOut("MT103FIM - INICIO")

	If FindFunction("U_CMVCOMVE") .And. nOpcao == 4 .And. nConfirma == 1 .And. MV_PAR17 == 2
		ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")

		If Posicione("ZZ8", 1, FwxFilial("ZZ8") + ctpImp, "ZZ8_TIPO") = "000005"
			Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},;
				'Integrações','Concluindo Integrações - CAOA')
		EndIf
	EndIf

	// tratamento para exclusao para o SAP
	If (FwCodFil()) $ _cGrpPec
		If FindFunction("U_ZSAPF014")
			If paramIXB[1] == 5 .And. paramIXB[2] == 1 // exclusao e usuario confirmou a operacao
				U_ZSAPF014("1")
			EndIf
		EndIf
	EndIf

	If FindFunction("U_CMVCOM01")
		// (inclusao ou classificacao da nota) e usuario confirmou a operacao
		If (paramIXB[1] == 3 .or. paramIXB[1] == 4) .And. paramIXB[2] == 1 
			U_CMVCOM01()
		EndIf
	EndIf

	// tratamento para gravacao das entidades contabeis
	If (FwCodFil()) $ _cGrpPec
		If FindFunction("U_ZSAPF023")
			// (inclusao ou classificacao da nota) e usuario confirmou a operacao
			If (paramIXB[1] == 3 .or. paramIXB[1] == 4) .And. paramIXB[2] == 1 
				U_ZSAPF023()
			EndIf
		EndIf
	EndIf

	// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
	// EIC 108
	If FindFunction("U_ZEICF009") .And. nConfirma == 1 .And. nOpcao <> 5
		Processa({|| U_ZEICF009()}, 'EIC', 'Dados adicionais Doc Entrada (CD9)')
	EndIf

	// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
	// EIC 108
	If !(Vazio(SF1->F1_XMSGADI)) .And. nConfirma == 1
		If FindFunction("U_ZEICF017")
			Processa({|| U_ZEICF017()}, 'EIC', 'Dados adicionais Doc Entrada (CD5)')
		EndIf
	EndIf

	//If ((FwCodEmp() == "2020" .And. FwFilial() == "2001") .Or. (FwCodEmp() == "9010" .And. FwFilial() == "HAD1")) .And.;
	// nConfirma == 1 .And. _cEnvRgLog == "S" //Executa o p.e. somente para Barueri.
	If (AllTrim(FwCodFil()) $ _cGrpPec) .And. nConfirma == 1 .And. _cEnvRgLog == "S" // GAP474 - FRANCO DA ROCHA
		If FindFunction("U_ZWSR010")
			Processa({|| U_ZWSR010(SF1->F1_DOC, SF1->F1_SERIE, SF1->F1_FORNECE, SF1->F1_LOJA, .F., SF1->F1_TIPO)},;
			'Doc Entrada', 'Envia Integração RgLog')
		EndIf
	EndIf

	ConOut("MT103FIM - FIM")
	RestArea(aArea)

Return Nil

//DAC - Deniso 22/08/2025
//GAP420  Alçada de emissao de nf no Protheu
//função para verificar e cancelar a nota de saida
Static Function ZMT103FUMR()

	Local _cAliasPesq  	:= GetNextAlias()	As CHARACTER
	Local _cStatus		:= "4"				As CHARACTER  //Aguardando Devolução
	Local _cMsg			:= ""				As CHARACTER

	Begin Sequence

		//Carregar Retorno
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
			SELECT ISNULL(ZZR.R_E_C_N_O_, 0) 		AS  NREGZZR
			FROM %Table:ZZR% ZZR
			WHERE ZZR.%NotDel%
				AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
				AND ZZR.ZZR_NFERET 	= %Exp:SF1->F1_DOC%
				AND ZZR.ZZR_NFESER 	= %Exp:SF1->F1_SERIE%
		EndSql

		//Caso não localize não preciso interagir com ZZR
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0
			Break
		EndIf

		ZZR->(DbGoTo((_cAliasPesq)->NREGZZR))

		If ZZR->ZZR_STATUS  <> "5"  //Status de Retorno
			_cMsg 		:= "Solicitação "+ZZR->ZZR_NUM+" referente ao Cancelamento da Nota de Retorno  "+;
			SF1->F1_SERIE+"-"+SF1->F1_DOC+" esta com Status Atual "+ZZR->ZZR_STATUS+;
			" não será atualizado o Status, cerificar ADM SISTEMAS !"
			_cStatus	:= ZZR->ZZR_STATUS   //Mantenho Status Atual
			FWAlertWarning(_cMsg,"ATENCAO")
		Else
			_cMsg 		:= "Liberação Solicitação "+ZZR->ZZR_NUM+" referente Nota de Retorno "+;
			SF1->F1_SERIE+"-"+SF1->F1_DOC+" cancelada, Status Atual "+ZZR->ZZR_STATUS+" Solicitacao !"
		EndIf

		//Atualiza
		RecLock('ZZR', .F.)
		ZZR->ZZR_NFERET		:= ""
		ZZR->ZZR_NFESER		:= ""
		ZZR->ZZR_STATUS 	:= _cStatus 			//Status da operação Aguardando nota
		ZZR->(MsUnLock())

		//Gravar OBSMOV
		U_ZFT31GRVO(_cMsg)   //ZFAT31B
	End Sequence

	If !Empty(_cMsg)
		U_ZGenConOut("MT103FIM "+_cMsg,"ZMT103FUMR")
	EndIf

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	EndIf

Return Nil

/*/{Protheus.doc} zSplitNCC
Funcao de divisão das NCC com a mesma condição de pagamento de origem em caso de devolução.

@author		Claudio Guidi
@since		09/04/2025
@version	1.0
@type		Static Function
/*/
Static Function zSplitNCC()

	Local nOpcao    := paramIXB[1]
	Local nConfirma := paramIXB[2]
	Local aArea     := FwGetArea()
	Local aAreaSD1  := SD1->(FwGetArea())
	Local aAreaSE1  := SE1->(FwGetArea())
	Local aAreaSD2  := SD2->(FwGetArea())
	Local aAreaSC5  := SC5->(FwGetArea())
	Local _aParcPE	:= {}

	Private _lSigaVei := (FUNNAME() == "VEIXA002")
	Private	_cE1XEMP
	Private	_cE1XDIVIS
	Private	_cE1XFIL
	Private	_cE1XNUMATR
	Private	_cE1XREFER
	Private	_cE1XFORMA
	Private	_cE1HIST
	Private	_cE1VEND1
	Private	_cE1VEND2
	Private	_cE1VEND3
	Private	_cE1VEND4
	Private	_cE1VEND5
	Private	_cE1XCHASSI

	If nOpcao = 3 .And. nConfirma = 1
		If SF1->F1_TIPO = 'D' .And. !EMPTY(SF1->F1_DUPL)
			SD1->(DbSetOrder(1))
			If SD1->(DbSeek(SF1->(F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA)))
				SD2->(DbSetOrder(3))
				If SD2->(DbSeek(xFilial("SD2")+SD1->(D1_NFORI+D1_SERIORI)))
					If _lSigaVei
						_aParcPE := RetSE1Vei()
					Else
						SC5->(DbSetOrder(1))
						If SC5->(DbSeek(xFilial("SC5")+SD2->D2_PEDIDO))
							_aParcPE := Condicao(100,SC5->C5_CONDPAG)
						EndIf
					EndIf
					If Len(_aParcPE) > 1
						// Patini: 23/01/2026 - Passa dados da SD2 para buscar vendedor e filial origem
						DivideNCC(SC5->C5_CONDPAG, SF1->F1_FILIAL, SF1->F1_DUPL, SF1->F1_PREFIXO, SF1->F1_FORNECE,;
							SF1->F1_LOJA, Iif(_lSigaVei, _aParcPE, {}), SD2->D2_DOC, SD2->D2_SERIE, SD2->D2_CLIENTE,;
							SD2->D2_LOJA, SD2->D2_FILIAL)
					EndIf
				EndIf
			EndIf
		EndIf
	EndIf

	SC5->(FwRestArea(aAreaSC5))
	SD2->(FwRestArea(aAreaSD2))
	SE1->(FwRestArea(aAreaSE1))
	SD1->(FwRestArea(aAreaSD1))
	FwRestArea(aArea)

Return Nil

/*/{Protheus.doc} DivideNCC
funcão para selecionar e deletar o ncc da nota de devolucao.

@author		Claudio Guidi
@since		09/04/2025
@version	1.0
@type		Static Function
/*/
Static Function DivideNCC(cCondicao, cFilSE1, cDuplicata, cPrefixo, cCliente, cLoja, aParcelas, cD2Doc, cD2Serie, cD2Cliente,;
	cD2Loja, cD2Filial)

	Local cQuery    := ""
	Local nRecnoNCC := 0
	Local aAreaSE	:= SE1->(FwGetArea())
	Local aAreaSF2	:= SF2->(FwGetArea())
	Local nX        := 0
	Local nTamParc  := TamSx3("E1_PARCELA")[1]
	Local aDadSM0   := {}
	Local cParcela	:= ""
	Local cNumPVM	:= ""
	Local cAvisoPVM	:= ""	//Chamado 001038 - resultado do cancelamento das MEMO (PVM), mostrado depois da transacao

	DEFAULT aParcelas := {}
	DEFAULT cD2Doc    := ""
	DEFAULT cD2Serie  := ""
	DEFAULT cD2Cliente:= ""
	DEFAULT cD2Loja   := ""
	DEFAULT cD2Filial := ""

	cQuery := "Select R_E_C_N_O_ From " + RetSqlName("SE1") + " SE1 WHERE SE1.D_E_L_E_T_ = ' ' AND SE1.E1_FILORIG = '" + cFilSE1 + "' "
	cQuery += " AND SE1.E1_NUM = '" + cDuplicata + "' AND SE1.E1_CLIENTE = '" + cCliente + "' AND SE1.E1_LOJA = '" + cLoja + "' " 
	cQuery += " AND SE1.E1_PREFIXO = '" + cPrefixo + "' AND SE1.E1_TIPO = 'NCC' "

	If Select("TMPSE1") > 0
		TMPSE1->(DbCloseArea())
	EndIf

	DbUseArea(.T., "TOPCONN", TcGenQry(,, ChangeQuery(cQuery)) , "TMPSE1", .T., .F.)

	nRecnoNCC := TMPSE1->R_E_C_N_O_

	TMPSE1->(DbCloseArea())

	If nRecnoNCC > 0
		SE1->(DbGoTo(nRecnoNCC))

		If SE1->E1_VALOR = SE1->E1_SALDO
			BEGIN TRANSACTION // por seguranca e custo de performance
				If Len(aParcelas) == 0
					aParcelas := Condicao(SE1->E1_VALOR, cCondicao)
				EndIf
				cCliente 	:= SE1->E1_CLIENTE
				cLoja    	:= SE1->E1_LOJA
				cNaturez 	:= SE1->E1_NATUREZ
				cPrefixo 	:= SE1->E1_PREFIXO
				cNum     	:= SE1->E1_NUM
				cParcela	:= SE1->E1_PARCELA
				dEmisTit	:= SE1->E1_EMISSAO
				dVencTit	:= SE1->E1_VENCTO
				cTransacao	:= VV0->VV0_NUMTRA

				If _lSigaVei	// carrega variaveis especificas do SIGAVEI
					_cE1XEMP	:= SE1->E1_FILIAL
					_cE1XFIL	:= SubStr(SE1->E1_FILORIG,7,4)
					_cE1XREFER	:= SE1->(E1_NUM+E1_PREFIXO)
					_cE1XFORMA	:= SE1->E1_XFORMA
					_cE1XCHASSI := SE1->E1_XCHASSI
					_cE1HIST	:= "DEVOLUCAO REF. NF NUM: " + Alltrim(cNum) + "/" + Alltrim(cPrefixo) +;
						" - EMISSAO: " + dToc(dDataBase)

					// Patini: 27/01/2026 - Busca os 4 últimos dí­gitos do CNPJ da filial da nota de saí­da original
					If !Empty(cD2Filial)
						aDadSM0 := FWSM0Util():GetSM0Data(cEmpAnt, cD2Filial, {"M0_CGC"})
						If Len(aDadSM0) > 0 .And. !Empty(aDadSM0[1][2])
							_cE1XDIVIS := Right(AllTrim(aDadSM0[1][2]), 4)
						EndIf
					EndIf

					// Patini: 23/01/2026 - Busca vendedor da nota fiscal de saí­da original
					If !Empty(cD2Doc) .And. !Empty(cD2Serie) .And. !Empty(cD2Cliente) .And. !Empty(cD2Loja)
						SF2->(DbSetOrder(1)) // F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA
						If SF2->(DbSeek(xFilial("SF2") + cD2Doc + cD2Serie + cD2Cliente + cD2Loja))
							_cE1VEND1 := SF2->F2_VEND1
						EndIf
					EndIf
				EndIf

				// Patini: 23/01/2026 : Exclusão do NCC via ExecAuto para garantir contabilização
				If DelNCC(cPrefixo, cNum, cParcela, cCliente, cLoja)
					//Realiza o estorno das parcelas provisórias (Prefixo PVM)
					If _lSigaVei
						cNumPVM := CancBorder(cCliente, cLoja, cTransacao, @cAvisoPVM)	//Chamado 001038 - MEMO (PVM) segue a regra do DealerNet
					EndIf
					For nX := 1 To Len(aParcelas)
						If _lSigaVei
							SE1->(DbGoTo(aParcelas[nX][4])) //4 = Recno do Título a ser desvinculado do borderô - SIGAVEI
							U_F0121302()
						EndIf
						cParcela := StrZero(nX, nTamParc)
						If !IncTitulo(aParcelas[nX][2], cParcela, cCliente, cLoja, cNaturez, cPrefixo, cNum,;
										dEmisTit, dVencTit, IIf(_lSigaVei, aParcelas[nX][3], "") , cD2Doc, cNumPVM)
							//Alert("Erro na divisão dos NCC, será gerado uma NCC com o valor total.")
							Help(Nil, Nil, "TOTVS", Nil, "Erro na divisão dos NCC, será gerado uma NCC com o valor total.",;
								1, 0, Nil, Nil, Nil, Nil, Nil, {"Entre em contato com o Adminitrador do Sistema Protheus"})
							cAvisoPVM := ""	//Chamado 001038 - a transacao desfeita volta tambem o cancelamento das MEMO
							DisarmTransaction()
							Exit
						EndIf
					Next
				EndIf
			END TRANSACTION

			//Chamado 001038 - aviso do cancelamento das MEMO (PVM) fora da transacao
			If !Empty(cAvisoPVM)
				cAvisoPVM := "MEMO (PVM) da venda devolvida (transação " + AllTrim(cTransacao) + "):" + CRLF + cAvisoPVM
				FWLogMsg("INFO", , "MT103FIM", "MT103FIM", "", "001038", cAvisoPVM, 0, 0, {})
				If !IsBlind()
					FWAlertInfo(cAvisoPVM, "Cancelamento da MEMO")
				EndIf
			EndIf
		EndIf
	EndIf

	FwRestArea(aAreaSE)
	FwRestArea(aAreaSF2)

Return Nil

/*/{Protheus.doc} IncTitulo
Incluir Titulo via execauto.

@author		Claudio Guidi
@since		09/04/2025
@version	1.0
@type		Static Function
/*/
Static Function IncTitulo(nValTitulo, cParcela, cCliente, cLoja, cNaturez, cPrefixo, cNum, dEmisTit,;
	dVencTit, cE1_XFORMA, cD2Doc, cNumPVM)

	Local lRet 		:= .T.
	Local aAreaSE1  := SE1->(FwGetArea())
	Local aAreaSA3  := SA3->(FwGetArea())
	Local aVetor    := {}
	//Local cNumTr	:= ""
	Local cXVend1   := ""
	Local aTitulo	:= {}

	Private lMsErroAuto := .F.

	SA3->(DbSetOrder(1))
	//Posiciona no vendedor para pegar o nome
	If SA3->(MsSeek(FWxFilial("SA3")+ _cE1VEND1))
		cXVend1 := SA3->A3_NOME
	EndIf

	aVetor    := {}

	aVetor := {	{"E1_PREFIXO",	cPrefixo,			Nil},;
				{"E1_NUM",		cNum,				Nil},;
				{"E1_PARCELA",	cParcela,			Nil},;
				{"E1_FILIAL",	FwXFilial("SE1"),	Nil},;
				{"E1_NATUREZ",	cNaturez,			Nil},;
				{"E1_CLIENTE",	cCliente,			Nil},;
				{"E1_LOJA",		cLoja,				Nil},;
				{"E1_EMISSAO",	dEmisTit,			Nil},;
				{"E1_VENCTO",	dVencTit,			Nil},;
				{"E1_VALOR",	nValTitulo,			Nil},;
				{"E1_TIPO",		"NCC",				Nil}}

	If !_lSigaVei
		AAdd(aVetor, {"E1_XTPSAP",	'NC',	Nil})
	Else
		_cE1XNUMATR	:= cNumPVM + cParcela

		AAdd(aVetor, {"E1_XFORMA",	cE1_XFORMA,		Nil})
		AAdd(aVetor, {"E1_XTPSAP",	'DV',			Nil})
		AAdd(aVetor, {"E1_XEMP",	_cE1XEMP,		Nil})
		AAdd(aVetor, {"E1_XDIVIS",	_cE1XDIVIS,		Nil})
		AAdd(aVetor, {"E1_XFIL",	_cE1XFIL,		Nil})
		AAdd(aVetor, {"E1_XNUMATR",	_cE1XNUMATR,	Nil})
		AAdd(aVetor, {"E1_XREFER",	_cE1XREFER,		Nil})
		AAdd(aVetor, {"E1_XCHASSI",	_cE1XCHASSI,	Nil})
		AAdd(aVetor, {"E1_HIST",	_cE1HIST,		Nil})
		AAdd(aVetor, {"E1_VEND1",	_cE1VEND1,		Nil})
		AAdd(aVetor, {"E1_XVEND",	cXVend1,		Nil})
		AAdd(aVetor, {"E1_VEND2",	_cE1VEND2,		Nil})
		AAdd(aVetor, {"E1_VEND3",	_cE1VEND3,		Nil})
		AAdd(aVetor, {"E1_VEND4",	_cE1VEND4,		Nil})
		AAdd(aVetor, {"E1_VEND5",	_cE1VEND5,		Nil})
	EndIf

	aTitulo := FwVetByDic(aVetor, "SE1")

	MSExecAuto({|titulo, operacao| FINA040(titulo, operacao)}, aTitulo, 3)

	If lMsErroAuto
		MostraErro()
		lRet := .F.
	EndIf

	FwRestArea(aAreaSE1)
	FwRestArea(aAreaSA3)

Return lRet

/*/{Protheus.doc} BuscaTitVRL
Rotina para buscar a atribuição vindo do SIGAVEI.

@author	Ronaldo Dantas
@update Rafael Riego, ajuste na rotina para trazer títulos da NF correta
@since	27/01/2026
@Return	array, retorna os recno dos títulos provisórios caso existam
/*/
Static Function BuscaTitVRL(cCliente As Character, cLoja As Character, cTransacao As Character, cNumPVM As Character) As Array

	//Declarando variáveis
	Local cAliasSE1		As Character
	Local aRecnosSE1	As Array

	aRecnosSE1 := {}

	If !(Empty(cTransacao))
		cAliasSE1 := MPSysOpenQuery(QryTitulo(cCliente, cLoja, cTransacao))

		While (cAliasSE1)->(!(EoF()))
			AAdd(aRecnosSE1, (cAliasSE1)->SE1RECNO)
			cNumPVM := (cAliasSE1)->NUMPVM
			(cAliasSE1)->(DbSkip())
		End

		(cAliasSE1)->(DbCloseArea())
	EndIf

Return aRecnosSE1

/*/{Protheus.doc} DelNCC
Excluir NCC via execauto para garantir contabilização.

@author		Patini
@since		23/01/2026
@version	1.0
@type		Static Function
/*/
Static Function DelNCC(cPrefixo, cNum, cParcela, cCliente, cLoja)

	Local lRet 		:= .T.
	Local aAreaSE1  := SE1->(FwGetArea())
	Local aVetor    := {}

	Private lMsErroAuto := .F.

	// Posiciona no registro do NCC a ser excluí­do
	SE1->(DbSetOrder(1)) // E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
	If SE1->(DbSeek(xFilial("SE1") + cPrefixo + cNum + cParcela + "NCC"))

		// Valida se o registro encontrado é do cliente/loja correto
		If SE1->E1_CLIENTE == cCliente .And. SE1->E1_LOJA == cLoja

			aVetor := {	{"E1_PREFIXO" , SE1->E1_PREFIXO  , Nil},;
						{"E1_NUM"     , SE1->E1_NUM      , Nil},;
						{"E1_PARCELA" , SE1->E1_PARCELA  , Nil},;
						{"E1_TIPO"    , SE1->E1_TIPO     , Nil},;
						{"E1_CLIENTE" , SE1->E1_CLIENTE  , Nil},;
						{"E1_LOJA"    , SE1->E1_LOJA     , Nil}}

			// Executa a exclusão via ExecAuto (opção 5 = Exclusão)
			MSExecAuto({|x, y| FINA040(x, y)}, aVetor, 5)

			If lMsErroAuto
				MostraErro()
				lRet := .F.
			EndIf
		Else
			//Alert("NCC encontrado pertence a outro cliente: " + SE1->E1_CLIENTE + "/" + SE1->E1_LOJA)
			Help(Nil, Nil, "TOTVS", Nil, "NCC encontrado pertence a outro cliente: " + SE1->E1_CLIENTE + "/" +;
				SE1->E1_LOJA, 1, 0, Nil, Nil, Nil, Nil, Nil, {"Entre em contato com o Adminitrador do Sistema Protheus"})
			lRet := .F.
		EndIf
	Else
		lRet := .F.
	EndIf

	FwRestArea(aAreaSE1)

Return lRet

/*/{Protheus.doc} RetSE1Vei
Retorna as parcela a receber da nota faturada.

@type	function
@author Renato B
@since	13/01/2026
@return	Nil
/*/
Static Function RetSE1Vei()

	Local _cAliasVei	:= GetNextAlias() As CHARACTER
	Local aParcVei		:= {}
	Local lPrivez		:= .T.

	//Carregar Retorno
	BeginSql Alias _cAliasVei //Define o nome do alias temporário
        SELECT R_E_C_N_O_ RECSE1
        FROM %Table:SE1% SE1
       	WHERE SE1.E1_FILIAL 	= %xFilial:SE1%
		AND SE1.E1_PREFIXO = %Exp:SD2->D2_SERIE%
		AND SE1.E1_NUM     = %Exp:SD2->D2_DOC%
		AND SE1.E1_CLIENTE = %Exp:SD2->D2_CLIENTE%
		AND SE1.E1_LOJA    = %Exp:SD2->D2_LOJA%
		AND SE1.%NotDel%
	EndSql

	(_cAliasVei)->(DbGotop())
	While ! (_cAliasVei)->(Eof())
		SE1->(DbGoTo((_cAliasVei)->RECSE1))
		If lPrivez
			lPrivez	:= .F.
			_cE1XDIVIS	:= SE1->E1_XDIVIS
			_cE1XNUMATR := SE1->E1_XNUMATR
			_cE1VEND1	:= SE1->E1_VEND1
			_cE1VEND2	:= SE1->E1_VEND2
			_cE1VEND3	:= SE1->E1_VEND3
			_cE1VEND4	:= SE1->E1_VEND4
			_cE1VEND5	:= SE1->E1_VEND5
		EndIf
		AAdd(aParcVei, { "", SE1->E1_VALOR, SE1->E1_XFORMA, SE1->(RecNo())})
		(_cAliasVei)->(DbSkip())
	End

	If Select((_cAliasVei)) <> 0
		(_cAliasVei)->(DbCloseArea())
	EndIf

Return aParcVei

/*/{Protheus.doc} CancBorder
Cancela borderô dos títulos provisórios do SIGAVEI.

@type	Static Function
@author Rafael Riego
@since	26/11/2026
@return	character, retorna número do título das parcelas canceladas
@history 03/12/2026; Joni; Chamado 001038 (Devolução Parcelada, cenário 181) - a MEMO (PVM) da venda devolvida
         segue a mesma regra do DealerNet (fCancMemo): sem remessa CNAB é excluída na hora; com remessa
         recebe E1_INSTR1 '02' + Z20 '7' e o job da CAOA68 envia o pedido de baixa e a exclui da SE1.
         Antes ia para o U_F0121302, que só gerava a instrução (Z20 '5') e o título ficava na SE1.
/*/
Static Function CancBorder(cCliente As Character, cLoja As Character, cTransacao As Character, cAviso As Character)

	Local aSE1xVRL	:= {}	As Array
	Local cNumPVM	:= ""	As Character
	Local nRecnoSE1	:= 0	As Numeric

	Default cAviso := ""

	If Len(aSE1xVRL := BuscaTitVRL(cCliente, cLoja, cTransacao, @cNumPVM)) > 0
		For nRecnoSE1 := 1 To Len(aSE1xVRL)
			SE1->(DbGoTo(aSE1xVRL[nRecnoSE1]))
			//Chamado 001038 - era U_F0121302(): gerava a instrucao 02 (Z20 '5') e a MEMO ficava na SE1
			cAviso += fCancMemo(aSE1xVRL[nRecnoSE1])
		Next nRecnoSE1
	EndIf

Return If(cNumPVM == Nil, "", cNumPVM)

/*/{Protheus.doc} fCancMemo
Chamado 001038 (Devolução Parcelada, cenário 181) - Cancela a MEMO (E1_PREFIXO = PVM) da venda
devolvida com a mesma regra do DealerNet (xCadZ07.prw, U_xPrcZ07) e do cancelamento da NF
(MS520DEL_PE.PRW, fCancPVM - chamado 001000):
 - MEMO com baixa: não mexe e avisa.
 - Fora de borderô, ou em borderô ainda sem remessa CNAB (Z20 sem registro, 1 ou 2): exclui pela
   FINA040 (opção 5). Em borderô sem remessa sai do borderô antes (U_C68CANCT / F040BLQ).
 - Em borderô com remessa CNAB gerada (Z20_STATUS 3 em diante): grava E1_INSTR1 = '02' e
   Z20_STATUS = '7'. O job da CAOA68 (U_CAO68JB, fProcCancDealer) gera a instrução 02 (pedido de
   baixa) na remessa, retira o título do borderô e o exclui da SE1 (C68DelDev), com o log de
   exclusão do FA040DEL (monitor de títulos excluídos).
Roda dentro da transação do DivideNCC; não desarma a transação.

@type	Static Function
@author	Joni
@since	03/12/2026
@history	22/12/2026; Wanderley M Silva; Chamado 001078 - MEMO com remessa: o cancelamento marcado aciona o envio imediato da CAOA68 (U_C68CANIM).
@param	nRecSE1, Numeric, RECNO do título PVM
@return	Character, linha do aviso ao usuário
/*/
Static Function fCancMemo(nRecSE1 As Numeric) As Character

	Local cTit		:= ""	As Character
	Local cStatZ20	:= ""	As Character
	Local cErro		:= ""	As Character
	Local cRet		:= ""	As Character

	SE1->(DbGoTo(nRecSE1))

	If SE1->(EoF()) .Or. SE1->(Deleted()) .Or. AllTrim(SE1->E1_PREFIXO) <> "PVM"
		Return ""
	EndIf

	cTit := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA)

	If !Empty(SE1->E1_BAIXA) .Or. SE1->E1_SALDO <> SE1->E1_VALOR
		cRet := cTit + ": possui baixa e não foi cancelada. Estornar a baixa e cancelar pelo Contas a Receber." + CRLF
	Else
		cStatZ20 := fZ20Memo(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

		If Empty(SE1->E1_NUMBOR) .Or. Empty(cStatZ20) .Or. cStatZ20 $ "1/2"
			//Sem remessa CNAB (ou fora do bordero): exclui direto, como o xPrcZ07 e o fCancPVM
			cErro := ""
			If fExcMemo(nRecSE1, cStatZ20, @cErro)
				cRet := cTit + ": excluída do Contas a Receber." + CRLF
			Else
				cRet := cTit + ": não foi excluída - " + cErro + CRLF
			EndIf
		Else
			//Remessa CNAB ja gerada: mesma marca do DealerNet (xPrcZ07 + fAltZ20). O job da CAOA68
			//gera a instrucao 02, retira do bordero e exclui o titulo (fProcCancDealer > C68DelDev)
			If AllTrim(SE1->E1_INSTR1) <> "02"
				RecLock("SE1", .F.)
					SE1->E1_INSTR1 := "02"	//Habilita o titulo para a remessa de cancelamento
				SE1->(MsUnlock())
			EndIf
			U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "02", "7")

			//Chamado 001078 - envia o cancelamento em segundo plano, sem esperar o Schedule da CAOA68
			If FindFunction("U_C68CANIM")
				U_C68CANIM(nRecSE1)
			EndIf

			cRet := cTit + ": no borderô " + AllTrim(SE1->E1_NUMBOR) + " com remessa CNAB. Cancelamento (instrução 02) " + ;
			        "aguardando o job da remessa, que envia o pedido de baixa, retira do borderô e exclui o título." + CRLF
		EndIf
	EndIf

Return cRet

/*/{Protheus.doc} fZ20Memo
Chamado 001038 - Status do controle bancário (Z20, CAOA68) do título. Vazio quando não tem Z20.
@type	Static Function
@author	Joni
@since	03/12/2026
/*/
Static Function fZ20Memo(cFilTit As Character, cPref As Character, cNum As Character, cParc As Character, cTipo As Character) As Character

	Local cAliasZ20	:= GetNextAlias()	As Character
	Local cStatus	:= ""				As Character

	BeginSql Alias cAliasZ20
		SELECT Z20.Z20_STATUS AS STATUS
		  FROM %Table:Z20% Z20
		 WHERE Z20.Z20_FILIAL = %Exp:cFilTit%
		   AND Z20.Z20_PREFIX = %Exp:cPref%
		   AND Z20.Z20_TITULO = %Exp:cNum%
		   AND Z20.Z20_PARCEL = %Exp:cParc%
		   AND Z20.Z20_TIPO   = %Exp:cTipo%
		   AND Z20.%NotDel%
	EndSql

	If (cAliasZ20)->(!Eof())
		cStatus := AllTrim((cAliasZ20)->STATUS)
	EndIf

	(cAliasZ20)->(DbCloseArea())

Return cStatus

/*/{Protheus.doc} fExcMemo
Chamado 001038 - Exclui a MEMO pela FINA040 (opção 5), como o fExcPVM do MS520DEL_PE.PRW
(chamado 001000) e o U_xPrcZ07 do DealerNet: perguntas FIN040 sem contabilizar, E1_LA limpo e
E1_ORIGEM = "FINA040" antes do ExecAuto. Em borderô sem Z20 (ou Z20 1) sai do borderô aqui
(U_C68CANCT); com Z20 2 o F040BLQ (fValidaExcCAOA) retira. As perguntas do documento de
entrada (MV_PAR) são preservadas.
@type	Static Function
@author	Joni
@since	03/12/2026
@param	nRecSE1, Numeric, RECNO do título PVM
@param	cStatus, Character, Z20_STATUS do título
@param	cErro, Character, (referência) motivo da falha
@return	Logical, .T. se excluiu
/*/
Static Function fExcMemo(nRecSE1 As Numeric, cStatus As Character, cErro As Character) As Logical

	Local lRet		:= .T.	As Logical
	Local aTit		:= {}	As Array
	Local aLog		:= {}	As Array
	Local aParAnt	:= {}	As Array
	Local aVarTmp	:= {}	As Array
	Local cLAAnt	:= ""	As Character
	Local cOrigAnt	:= ""	As Character
	Local nI		:= 0	As Numeric

	Private lMsErroAuto		:= .F.
	Private lMsHelpAuto		:= .T.
	Private lAutoErrNoFile	:= .T.

	SE1->(DbGoTo(nRecSE1))

	//Em bordero sem controle bancario (ou pendente): retira antes (mesmo recurso do C68DelDev)
	If !Empty(SE1->E1_NUMBOR) .And. Val(cStatus) < 2
		If !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
			cErro := "falha ao retirar o título do borderô " + AllTrim(SE1->E1_NUMBOR)
			Return .F.
		EndIf
		SE1->(DbGoTo(nRecSE1))
	EndIf

	//Guarda as perguntas do documento de entrada: o Pergunte("FIN040") sobrescreve os MV_PAR
	For nI := 1 To 60
		If Type("MV_PAR" + StrZero(nI, 2)) == "U"
			Exit
		EndIf
		AAdd(aParAnt, &("MV_PAR" + StrZero(nI, 2)))
	Next nI

	//Perguntas FIN040 sem contabilizacao, como no U_xPrcZ07 (xCadZ07.prw)
	Pergunte("FIN040", .F.)
	aVarTmp := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)	//Mostra Lanc Contab  ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR02", 2)	//Contab.Tit.Provisor ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR03", 2)	//Contabiliza on Line ? 1=Sim;2=Nao

	cLAAnt   := SE1->E1_LA
	cOrigAnt := SE1->E1_ORIGEM

	RecLock("SE1", .F.)
		SE1->E1_LA     := " "
		SE1->E1_ORIGEM := "FINA040"	//PVM nasce com MATA460 - mesma tecnica do FValidPVM/fExcPVM
	SE1->(MsUnlock())

	AAdd(aTit, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
	AAdd(aTit, {"E1_NUM"    , SE1->E1_NUM    , Nil})
	AAdd(aTit, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
	AAdd(aTit, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
	AAdd(aTit, {"E1_NATUREZ", SE1->E1_NATUREZ, Nil})
	AAdd(aTit, {"E1_CLIENTE", SE1->E1_CLIENTE, Nil})
	AAdd(aTit, {"E1_LOJA"   , SE1->E1_LOJA   , Nil})

	lMsErroAuto := .F.
	MsExecAuto({|x, y| FINA040(x, y)}, aTit, 5)

	If lMsErroAuto
		lRet := .F.
		aLog := GetAutoGRLog()
		For nI := 1 To Len(aLog)
			cErro += AllTrim(aLog[nI]) + " "
		Next nI
		If Empty(cErro)
			cErro := "falha na exclusão (FINA040)"
		EndIf

		//Titulo continua em aberto: devolve os campos alterados acima
		SE1->(DbGoTo(nRecSE1))
		If SE1->(!EoF()) .And. SE1->(!Deleted())
			RecLock("SE1", .F.)
				SE1->E1_LA     := cLAAnt
				SE1->E1_ORIGEM := cOrigAnt
			SE1->(MsUnlock())
		EndIf
	EndIf

	//Restaura as perguntas FIN040 do usuario
	For nI := 1 To Len(aVarTmp)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nI, 2), aVarTmp[nI])
	Next nI

	//Restaura as perguntas do documento de entrada
	For nI := 1 To Len(aParAnt)
		&("MV_PAR" + StrZero(nI, 2)) := aParAnt[nI]
	Next nI

Return lRet

Static function QryTitulo(cCliente As Character, cLoja As Character, cTransacao As Character) As Character

	Local nParam	As Numeric
	Local oQuery	As Object

	cQuery := " SELECT DISTINCT(SE1.R_E_C_N_O_) SE1RECNO, SE1.E1_PARCELA, VRL.VRL_E1NUM NUMPVM "
	cQuery += " FROM " + RetSQLName("VRL") + " VRL "
	cQuery += " INNER JOIN " + RetSQLName("VRK") + " VRK ON  "
	cQuery +=     " VRK.VRK_PEDIDO = VRL.VRL_PEDIDO "
	cQuery += " AND VRK.VRK_NUMTRA = ? "				//#01
	cQuery += " AND VRK.VRK_FILIAL = ? "				//#02
	cQuery += " AND VRK.VRK_ITEPED = VRL.VRL_ITEPED "
	cQuery += " AND VRK.D_E_L_E_T_ = ? "				//#03
	cQuery += " INNER JOIN " + RetSQLName("VV0") + " VV0 ON  "
	cQuery +=     " VV0.VV0_FILIAL = ? "				//#04
	cQuery += " AND VV0.VV0_NUMTRA = VRK.VRK_NUMTRA "
	cQuery += " AND VV0.VV0_CODCLI = VRL.VRL_E1CLIE "
	cQuery += " AND VV0.VV0_LOJA = VRL.VRL_E1LOJA "
	cQuery += " AND VV0.D_E_L_E_T_ = ? "				//#05
	cQuery += " INNER JOIN " + RetSQLName("SD2") + " SD2 ON "
	cQuery +=     " SD2.D2_FILIAL = ? "					//#06
	cQuery += " AND SD2.D2_CLIENTE = VRL.VRL_E1CLIE "
	cQuery += " AND SD2.D2_LOJA = VRL.VRL_E1LOJA "
	cQuery += " AND SD2.D2_DOC = VV0.VV0_NUMNFI "
	cQuery += " AND SD2.D2_SERIE = VV0.VV0_SERNFI "
	cQuery += " AND SD2.D_E_L_E_T_ = ? "				//#07
	cQuery += " INNER JOIN " + RetSQLName("SF2") + " SF2 ON "
	cQuery +=     " SF2.F2_FILIAL = SD2.D2_FILIAL "
	cQuery += " AND SF2.F2_DOC = SD2.D2_DOC "
	cQuery += " AND SF2.F2_SERIE = SD2.D2_SERIE "
	cQuery += " AND SF2.F2_CLIENTE = SD2.D2_CLIENTE "
	cQuery += " AND SF2.F2_LOJA = SD2.D2_LOJA "
	cQuery += " AND SF2.D_E_L_E_T_ = ? "				//#08
	cQuery += " INNER JOIN " + RetSQLName("SE1") + " SE1 ON  "
	cQuery +=     " SE1.E1_FILIAL = ? "					//#09
	cQuery += " AND SE1.E1_NUM = VRL.VRL_PEDIDO "
	cQuery += " AND SE1.E1_CLIENTE = SD2.D2_CLIENTE "
	cQuery += " AND SE1.E1_LOJA = SD2.D2_LOJA "
	cQuery += " AND SE1.E1_PREFIXO = ? "				//#10
	cQuery += " AND SE1.D_E_L_E_T_ = ? "				//#11
	cQuery += " INNER JOIN " + RetSQLName("VS9") + " VS9 ON  "
	cQuery +=     " VS9.VS9_FILIAL = ? "				//#12
	cQuery += " AND VS9.VS9_NUMIDE = VRK.VRK_NUMTRA "
	//cQuery += " AND VS9.VS9_SEQUEN = VRL.VRL_E1PARC " - TODO retirado pois parcelas estão com números iguais
	cQuery += " AND VS9.VS9_PARCEL = SE1.E1_PARCELA "
	cQuery += " AND VS9.D_E_L_E_T_ = ? "				//#13
	cQuery += " WHERE VRL.VRL_FILIAL = ? "				//#14
	cQuery +=   " AND VRL.D_E_L_E_T_ = ? "				//#15
	cQuery +=   " AND VRL.VRL_E1CLIE = ? "				//#16
	cQuery +=   " AND VRL.VRL_E1LOJA = ? "				//#17
	cQuery +=   " AND VRL.VRL_CANCEL = ? "				//#18
	cQuery +=   " AND VRL.VRL_GERTIT = ? "				//#19
	cQuery += " ORDER BY SE1.E1_PARCELA "

	oQuery := FwExecStatement():New(ChangeQuery(cQuery))

	nParam := 1

	oQuery:SetString(nParam++, cTransacao)			//#01
	oQuery:SetString(nParam++, FwXFilial("VRK"))	//#02
	oQuery:SetString(nParam++, Space(1))			//#03
	oQuery:SetString(nParam++, FwXFilial("VV0"))	//#04
	oQuery:SetString(nParam++, Space(1))			//#05
	oQuery:SetString(nParam++, FwXFilial("SD2"))	//#06
	oQuery:SetString(nParam++, Space(1))			//#07
	oQuery:SetString(nParam++, Space(1))			//#08
	oQuery:SetString(nParam++, FwXFilial("SE1"))	//#09
	oQuery:SetString(nParam++, "PVM")				//#10
	oQuery:SetString(nParam++, Space(1))			//#11
	oQuery:SetString(nParam++, FwXFilial("VS9"))	//#12
	oQuery:SetString(nParam++, Space(1))			//#13
	oQuery:SetString(nParam++, FwXFilial("VRL"))	//#14
	oQuery:SetString(nParam++, Space(1))			//#15
	oQuery:SetString(nParam++, cCliente)			//#16
	oQuery:SetString(nParam++, cLoja)				//#17
	oQuery:SetString(nParam++, "0")					//#18
	oQuery:SetString(nParam++, "1")					//#19

Return oQuery:GetFixQuery()
