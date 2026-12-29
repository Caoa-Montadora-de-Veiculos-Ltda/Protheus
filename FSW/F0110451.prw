#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

//Posições do vetor de baixas (fBaixas)
#Define BX_ID		1	//FK2_IDFK2
#Define BX_DATA		2	//FK2_DATA
#Define BX_VALOR	3	//FK2_VALOR
#Define BX_MOTIVO	4	//FK2_MOTBX
#Define BX_REINF	5	//FK2_REINF
#Define BX_FKY		6	//A baixa já tem a natureza de rendimento (FKY)

/*/{Protheus.doc} F0110451
LSMW - Natureza de rendimento (FKF_NATREN) em título a pagar já gravado.
Confere a linha da carga, grava pelo Complemento do Título padrão (modelo FINA986 e Fa986grava), que gera a FKF e
a FKW (natureza de rendimento x imposto), e relê o título antes de devolver sucesso. Não altera a SE2.
Em título já baixado, grava também a natureza nas baixas existentes (FKY), como a baixa padrão gravaria se o título já a
tivesse. Não altera saldo, banco, impostos nem contabilidade, e recusa pagamento já integrado ao TAF ou de mês transmitido.
Chamada pela PA100002 (U_PA10002B) na ação Alteração, quando o arquivo traz a coluna FKF_NATREN.
@type    User function
@author  Joni Lima
@since   06/12/2026
@version 12.1.2510
@param   aDados , array    , Campos da linha no formato do ExecAuto {campo, valor, Nil}, com a chave do título
@param   cNatRen, character, Natureza de rendimento (FKX_CODIGO)
@param   cMsgOk , character, Por referência: mensagem de sucesso para o log da carga
@return  character, Motivo da recusa (vazio = sucesso)
@history 06/12/2026; Joni Lima; Chamado 001045 - criação
@history 07/12/2026; Joni Lima; Chamado 001045 - nome do programa conforme o ID (era F01NRE01)
@history 07/12/2026; Joni Lima; Chamado 001045 - título já baixado: grava a natureza também nas baixas (FKY)
/*/
User Function F0110451(aDados as array, cNatRen as character, cMsgOk as character)

	Local aArea		as array
	Local aBaixas	as array
	Local bErro		as codeblock
	Local cErro		as character
	Local cErroExe	as character
	Local cFotoSE2	as character
	Local cIdDoc	as character
	Local cNatAnt	as character
	Local lBaixado	as logical
	Local lNatOk	as logical
	Local nBaixas	as numeric
	Local nRecSE2	as numeric

	Private INCLUI	:= .F.		//FINA986 só gera a FKW com INCLUI ou ALTERA verdadeiro
	Private ALTERA	:= .T.

	Default cMsgOk	:= ""

	aArea		:= {SE2->(FWGetArea()), FKF->(FWGetArea()), FKW->(FWGetArea()), FWGetArea()}
	cErroExe	:= ""
	cNatAnt		:= ""
	cMsgOk		:= ""
	nBaixas		:= 0
	cNatRen		:= PadR(AllTrim(cNatRen), TamSX3("FKX_CODIGO")[1])
	cErro		:= fPosSE2(aDados)

	If Empty(cErro)
		nRecSE2		:= SE2->(Recno())
		cIdDoc		:= FINBuscaFK7(fChaveFK7(), "SE2")
		cNatAnt		:= fNatAtual(cIdDoc)
		lNatOk		:= !Empty(cNatRen) .And. cNatAnt == cNatRen .And. fTemFKW(cIdDoc, cNatRen)
		aBaixas		:= fBaixas(cIdDoc)
		lBaixado	:= !(SE2->E2_TIPO $ MVPAGANT) .And. (Len(aBaixas) > 0 .Or. SE2->E2_SALDO <> SE2->E2_VALOR)	//PA vai ao Reinf pela FKW
		If lNatOk .And. !(lBaixado .And. fFaltaFKY(cIdDoc, aBaixas))
			cMsgOk := "Natureza de rendimento " + cNatRen + " já estava preenchida. Nada foi alterado."
		Else
			cErro := fValida(aDados, cNatRen, cIdDoc, lNatOk)
			If Empty(cErro)
				Begin Transaction
					bErro := ErrorBlock({|e| cErroExe := "Erro: [ " + AllTrim(e:Description) + " ] " + AllTrim(e:ErrorStack), Break(e)})
					Begin Sequence
						cFotoSE2 := fFotoSE2(nRecSE2)
						If !lNatOk
							cErro := fGrava(cNatRen, lBaixado)
						EndIf
						If Empty(cErro) .And. lBaixado
							If fFotoSE2(nRecSE2) <> cFotoSE2
								cErro := "Erro: [ A gravação da natureza de rendimento mudaria o título já baixado. Nada foi alterado ]"
							Else
								cErro := fGravaFKY(FINBuscaFK7(fChaveFK7(), "SE2"), cNatRen, aBaixas, @nBaixas)
							EndIf
						EndIf
					End Sequence
					ErrorBlock(bErro)
					If !Empty(cErroExe)
						cErro := cErroExe
					EndIf
					If !Empty(cErro)
						DisarmTransaction()
					EndIf
				End Transaction
			EndIf
			If Empty(cErro)
				If lNatOk
					cMsgOk := "Natureza de rendimento " + cNatRen + " já estava no título."
				ElseIf Empty(cNatAnt) .Or. cNatAnt == cNatRen
					cMsgOk := "Natureza de rendimento " + cNatRen + " gravada no título."
				Else
					cMsgOk := "Natureza de rendimento alterada de " + cNatAnt + " para " + cNatRen + "."
				EndIf
				If nBaixas > 0
					cMsgOk += " Baixas que receberam a natureza: " + cValToChar(nBaixas) + "."
				ElseIf lBaixado
					cMsgOk += " Imposto só na emissão: a baixa não recebe a natureza."
				EndIf
			EndIf
		EndIf
	EndIf

	F986LimpaVar()		//Estáticas do FINA986: a próxima linha da carga começa limpa
	aEval(aArea, {|x| FWRestArea(x)})

Return cErro

/*/{Protheus.doc} F0110452
Confere a natureza de rendimento de um título recém-incluído pela LSMW (coluna FKF_NATREN no arquivo de inclusão).
@type    User function
@author  Joni Lima
@since   06/12/2026
@param   aDados , array    , Campos da linha no formato do ExecAuto
@param   cNatRen, character, Natureza de rendimento informada no arquivo
@return  character, Problema encontrado (vazio = a FKF e a FKW estão gravadas)
/*/
User Function F0110452(aDados as array, cNatRen as character)

	Local aArea		as array
	Local cErro		as character
	Local cIdDoc	as character

	aArea	:= {SE2->(FWGetArea()), FKF->(FWGetArea()), FKW->(FWGetArea()), FWGetArea()}
	cNatRen	:= PadR(AllTrim(cNatRen), TamSX3("FKX_CODIGO")[1])
	cErro	:= fPosSE2(aDados)

	If Empty(cErro)
		cIdDoc := FINBuscaFK7(fChaveFK7(), "SE2")
		If fNatAtual(cIdDoc) <> cNatRen .Or. !fTemFKW(cIdDoc, cNatRen)
			cErro := "Erro: [ Título incluído, mas a natureza de rendimento " + cNatRen + " não ficou gravada. " + ;
				"Não importe o título de novo: use a ação Alteração, com a coluna FKF_NATREN ]"
		EndIf
	EndIf

	aEval(aArea, {|x| FWRestArea(x)})

Return cErro

//Posiciona a SE2 pela chave primária que veio no arquivo
Static Function fPosSE2(aDados as array) as character

	Local aChave	as array
	Local cChave	as character
	Local cErro		as character
	Local nI		as numeric

	aChave	:= {"E2_FILIAL", "E2_PREFIXO", "E2_NUM", "E2_PARCELA", "E2_TIPO", "E2_FORNECE", "E2_LOJA"}
	cChave	:= ""
	cErro	:= ""

	For nI := 1 To Len(aChave)
		cChave += PadR(fValor(aDados, aChave[nI]), TamSX3(aChave[nI])[1])
	Next

	SE2->(DbSetOrder(1))	//E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
	If !SE2->(DbSeek(cChave))
		cErro := "Erro: [ Título não cadastrado ]" + CRLF + "Verifique a chave : " + cChave
	EndIf

Return cErro

//Valor de um campo da linha
Static Function fValor(aDados as array, cCampo as character) as character

	Local nPos	as numeric

	nPos := aScan(aDados, {|x| AllTrim(x[1]) == cCampo})

Return IIf(nPos > 0, aDados[nPos][2], "")

//Chave do título na FK7, com a SE2 posicionada
Static Function fChaveFK7() as character
Return SE2->(E2_FILIAL + "|" + E2_PREFIXO + "|" + E2_NUM + "|" + E2_PARCELA + "|" + E2_TIPO + "|" + E2_FORNECE + "|" + E2_LOJA)

//Natureza de rendimento gravada hoje no complemento do título (deixa a FKF posicionada)
Static Function fNatAtual(cIdDoc as character) as character

	Local cRet	as character

	cRet := ""
	FKF->(DbSetOrder(1))	//FKF_FILIAL+FKF_IDDOC
	If !Empty(cIdDoc) .And. FKF->(DbSeek(xFilial("FKF") + cIdDoc))
		cRet := FKF->FKF_NATREN
	EndIf

Return IIf(Empty(cRet), "", cRet)

//O título tem vínculo com a natureza (FKW, carteira a pagar) e nenhum com outra natureza
Static Function fTemFKW(cIdDoc as character, cNatRen as character) as logical

	Local cChave	as character
	Local lRet		as logical

	lRet := .F.
	If !Empty(cIdDoc)
		cChave := xFilial("FKW") + cIdDoc + "1"
		FKW->(DbSetOrder(2))	//FKW_FILIAL+FKW_IDDOC+FKW_CARTEI+FKW_TPIMP+FKW_NATREN
		FKW->(DbSeek(cChave))
		While FKW->(!Eof()) .And. FKW->(FKW_FILIAL + FKW_IDDOC + FKW_CARTEI) == cChave
			lRet := (FKW->FKW_NATREN == cNatRen)
			If !lRet
				Exit
			EndIf
			FKW->(DbSkip())
		EndDo
	EndIf

Return lRet

//Recusas que dependem só do cadastro e do título. As demais são do próprio FINA986 (F986VlNat)
//lNatOk: o título já tem esta natureza e só faltam as baixas; as marcas do TAF que valem são as de cada baixa (fVldBaixa)
Static Function fValida(aDados as array, cNatRen as character, cIdDoc as character, lNatOk as logical) as character

	Local cErro		as character
	Local cFilOri	as character
	Local cTipos	as character

	cErro	:= ""
	cFilOri	:= AllTrim(fValor(aDados, "E2_FILORIG"))
	cTipos	:= MVABATIM + "|" + MV_CRNEG + "|" + MVTXA + "|" + MV_CPNEG + "|" + MVPROVIS + "|" + MVCSABT + "|" + MVCFABT + "|" + MVPIABT + ;
		"|" + MVTAXA + "|" + MVINSS + "|" + MVISS + "|" + MVIRF + "|SES|CID|INA|PIS|CSL|COF"	//Tipos que o FINA986 não aceita

	FKX->(DbSetOrder(1))	//FKX_FILIAL+FKX_CODIGO
	Do Case
		Case Empty(cNatRen)
			cErro := "Erro: [ Natureza de rendimento não informada ]"
		Case !FKX->(DbSeek(xFilial("FKX") + cNatRen))
			cErro := "Erro: [ Natureza de rendimento não encontrada: " + cNatRen + " ]"
		Case AllTrim(SE2->E2_FILORIG) <> cFilOri
			cErro := "Erro: [ Filial de origem do arquivo (" + cFilOri + ") diferente da do título (" + AllTrim(SE2->E2_FILORIG) + ") ]"
		Case SE2->E2_TIPO $ cTipos
			cErro := "Erro: [ Tipo de título não permitido: " + AllTrim(SE2->E2_TIPO) + " ]"
		Case AllTrim(SE2->E2_ORIGEM) $ "MATA103|MATA100"
			cErro := "Erro: [ Título de nota fiscal de entrada: a natureza de rendimento fica no item da nota ]"
		Case lNatOk
			cErro := ""
		Case !Empty(cIdDoc) .And. FKF->(DbSeek(xFilial("FKF") + cIdDoc)) .And. FKF->FKF_REINF == "1"
			cErro := "Erro: [ Título já integrado ao TAF. A natureza de rendimento não foi alterada ]"
		Case !Empty(cIdDoc) .And. FindFunction("FTemFKY") .And. FTemFKY(cIdDoc)
			cErro := "Erro: [ A baixa deste título já tem natureza de rendimento: cancele a baixa ou ajuste no TAF ]"
	EndCase

Return cErro

//Grava a FKF pelo modelo do FINA986 e a FKW pela Fa986grava, como a tela Complemento do Título. Roda dentro da transação
Static Function fGrava(cNatRen as character, lBaixado as logical) as character

	Local cErro		as character
	Local cIdDoc	as character
	Local lFKF		as logical
	Local oModel	as object

	cErro := ""

	RegToMemory("SE2", .F., .F.)						//As validações do FINA986 leem o título da memória
	F986LimpaVar()
	F986ExAut("SE2", {}, {}, MODEL_OPERATION_VIEW)		//Só inicializa as variáveis do FINA986: em visualização não lê nem grava

	cIdDoc := FINGrvFK7("SE2", fChaveFK7())
	FKF->(DbSetOrder(1))
	lFKF := FKF->(DbSeek(xFilial("FKF") + cIdDoc))

	oModel := FWLoadModel("FINA986")
	oModel:SetOperation(IIf(lFKF, MODEL_OPERATION_UPDATE, MODEL_OPERATION_INSERT))
	If oModel:Activate()
		If !lFKF
			oModel:SetValue("FKFMASTER", "FKF_IDDOC", cIdDoc)
		EndIf
		If oModel:GetValue("FKFMASTER", "FKF_NATREN") == cNatRen
			oModel:LoadValue("FKFMASTER", "FKF_NATREN", "")		//Mesmo código sem vínculo: força as validações do campo
		EndIf
		If lBaixado
			//O F986VlNat recusa a natureza em título baixado com imposto no pagamento, porque não grava a FKY. Aqui a FKY é gravada
			//em seguida (fGravaFKY), então só essa recusa é dispensada; as demais continuam. Só na memória: a SE2 não muda
			M->E2_SALDO := M->E2_VALOR
		EndIf
		If oModel:SetValue("FKFMASTER", "FKF_NATREN", cNatRen) .And. oModel:VldData()
			FwFormCommit(oModel)
		Else
			cErro := fErroMod(oModel)
		EndIf
	Else
		cErro := fErroMod(oModel)
	EndIf
	oModel:DeActivate()
	oModel:Destroy()
	oModel := Nil
	M->E2_SALDO := SE2->E2_SALDO

	If Empty(cErro)
		If !Fa986grava("SE2", "FINA050")
			cErro := "Erro: [ O Complemento do Título não gravou a natureza de rendimento ]"
		ElseIf fNatAtual(cIdDoc) <> cNatRen .Or. !fTemFKW(cIdDoc, cNatRen)
			cErro := "Erro: [ A natureza de rendimento não ficou vinculada ao título. Nada foi alterado ]"
		EndIf
	EndIf

Return cErro

//Mensagem de erro do modelo: problema e solução
Static Function fErroMod(oModel as object) as character

	Local aErro	as array
	Local cRet	as character

	aErro	:= oModel:GetErrorMessage()
	cRet	:= ""
	If ValType(aErro) == "A" .And. Len(aErro) >= 7
		cRet := AllTrim(cValToChar(aErro[MODEL_MSGERR_MESSAGE]))
		If !Empty(aErro[MODEL_MSGERR_SOLUCTION])
			cRet += " " + AllTrim(cValToChar(aErro[MODEL_MSGERR_SOLUCTION]))
		EndIf
	EndIf
	If Empty(cRet)
		cRet := "o Complemento do Título recusou a natureza de rendimento"
	EndIf

Return "Erro: [ " + StrTran(StrTran(cRet, Chr(13), ""), Chr(10), "") + " ]"

//Conteúdo da SE2 posicionada, para provar que o título não mudou
Static Function fFotoSE2(nRecSE2 as numeric) as character

	Local cRet	as character
	Local nI	as numeric

	cRet := ""
	SE2->(DbGoTo(nRecSE2))
	For nI := 1 To SE2->(FCount())
		cRet += cValToChar(SE2->(FieldGet(nI))) + "|"
	Next

Return cRet

//Pagamentos ativos do título, pelo critério do extrator do Reinf (FINA989, MntQryBx). Devolução não é pagamento
Static Function fBaixas(cIdDoc as character) as array

	Local aRet		as array
	Local cAliasFK2	as character

	aRet := {}

	If !Empty(cIdDoc)
		cAliasFK2 := GetNextAlias()

		BeginSql Alias cAliasFK2
			COLUMN FK2_DATA AS DATE
			SELECT FK2.FK2_IDFK2, FK2.FK2_DATA, FK2.FK2_VALOR, FK2.FK2_MOTBX, FK2.FK2_REINF
			FROM %table:FK2% FK2
			WHERE FK2.FK2_FILIAL = %xFilial:FK2%
				AND FK2.FK2_IDDOC = %exp:cIdDoc%
				AND FK2.FK2_RECPAG = 'P'
				AND FK2.FK2_TPDOC NOT IN ('DC','D2','JR','J2','TL','MT','M2','CM','C2','TR','TE','E2','CH','ES')
				AND FK2.FK2_MOTBX <> 'DEV'
				AND FK2.%notDel%
				AND NOT EXISTS (
					SELECT EST.FK2_IDFK2 FROM %table:FK2% EST
					WHERE EST.FK2_FILIAL = FK2.FK2_FILIAL
						AND EST.FK2_IDDOC = FK2.FK2_IDDOC
						AND EST.FK2_SEQ = FK2.FK2_SEQ
						AND EST.FK2_TPDOC = 'ES'
						AND EST.%notDel%)
			ORDER BY FK2.FK2_SEQ
		EndSql

		DbSelectArea("FKY")
		FKY->(DbSetOrder(3))	//FKY_FILIAL+FKY_IDFK2+FKY_NATREN+FKY_TPIMP
		While (cAliasFK2)->(!Eof())
			aAdd(aRet, {(cAliasFK2)->FK2_IDFK2, (cAliasFK2)->FK2_DATA, (cAliasFK2)->FK2_VALOR, (cAliasFK2)->FK2_MOTBX, ;
				(cAliasFK2)->FK2_REINF, FKY->(DbSeek(xFilial("FKY") + (cAliasFK2)->FK2_IDFK2))})
			(cAliasFK2)->(DbSkip())
		EndDo
		(cAliasFK2)->(DbCloseArea())
	EndIf

Return aRet

//Existe baixa sem a natureza de rendimento, e o título vai ao Reinf pelo pagamento
Static Function fFaltaFKY(cIdDoc as character, aBaixas as array) as logical
Return aScan(aBaixas, {|x| !x[BX_FKY]}) > 0 .And. Len(fImpBaixa(cIdDoc)) > 0

//O que o título informa ao Reinf pelo pagamento: {imposto, FKW_IDFKW, base, sem rateio/dedução/suspensão}
//Vazio: só há imposto na emissão. Deixa a SA2 e a SED do título posicionadas
Static Function fImpBaixa(cIdDoc as character) as array

	Local aRet		as array
	Local cChave	as character
	Local cImp		as character
	Local lPccBx	as logical

	aRet	:= {}
	cChave	:= xFilial("FKW") + cIdDoc + "1"
	lPccBx	:= SuperGetMV("MV_BX10925", .T., "2") == "1"	//PIS, COFINS e CSLL no pagamento

	SA2->(DbSetOrder(1))	//A2_FILIAL+A2_COD+A2_LOJA
	SA2->(DbSeek(xFilial("SA2") + SE2->(E2_FORNECE + E2_LOJA)))
	SED->(DbSetOrder(1))	//ED_FILIAL+ED_CODIGO
	SED->(DbSeek(xFilial("SED") + SE2->E2_NATUREZ))

	FKW->(DbSetOrder(2))	//FKW_FILIAL+FKW_IDDOC+FKW_CARTEI+FKW_NATREN+FKW_TPIMP
	FKW->(DbSeek(cChave))
	While FKW->(!Eof()) .And. FKW->(FKW_FILIAL + FKW_IDDOC + FKW_CARTEI) == cChave
		cImp := AllTrim(FKW->FKW_TPIMP)
		If cImp == "SEMIMP" .Or. (lPccBx .And. cImp $ "PIS|COF|CSL") .Or. (cImp == "IRF" .And. SA2->A2_CALCIRF == "2")
			aAdd(aRet, {cImp, FKW->FKW_IDFKW, FKW->FKW_BASETR, FKW->FKW_PERC == 100 .And. FKW->FKW_BASENR == 0 .And. Empty(FKW->FKW_CGC)})
		EndIf
		FKW->(DbSkip())
	EndDo

Return aRet

//Grava a FKY das baixas que ainda não têm a natureza de rendimento. Roda dentro da transação: qualquer recusa desfaz tudo
Static Function fGravaFKY(cIdDoc as character, cNatRen as character, aBaixas as array, nQtd as numeric) as character

	Local aFKY		as array
	Local aImp		as array
	Local cErro		as character
	Local lTotal	as logical
	Local nI		as numeric
	Local nX		as numeric

	aFKY	:= {}
	aImp	:= fImpBaixa(cIdDoc)
	cErro	:= ""
	lTotal	:= Len(aBaixas) == 1 .And. SE2->E2_SALDO == 0
	nQtd	:= 0

	If Len(aImp) == 0
		Return cErro	//Imposto só na emissão: o título vai ao Reinf pela FKW
	EndIf

	Do Case
		Case Len(aBaixas) == 0
			cErro := "Erro: [ Título com o saldo alterado, mas sem pagamento para receber a natureza de rendimento ]"
		Case SE2->E2_MOEDA > 1
			cErro := "Erro: [ Título já baixado em moeda estrangeira: ajuste no TAF ]"
		Case !Empty(SE2->E2_FATURA) .Or. !Empty(SE2->E2_NUMLIQ)
			cErro := "Erro: [ Título já baixado de fatura ou liquidação: ajuste no TAF ]"
		Case aScan(aImp, {|x| !x[4]}) > 0
			cErro := "Erro: [ Título já baixado com rateio, dedução ou suspensão de imposto, ou sem base de cálculo: ajuste no TAF ]"
		Case aScan(aImp, {|x| x[1] == "IRF"}) > 0 .And. (SA2->A2_TIPO == "F" .Or. SA2->A2_IRPROG == "1")
			cErro := "Erro: [ Título já baixado de pessoa física com IR no pagamento: ajuste no TAF ]"
		Case Len(FinImpConf("1", SE2->E2_FILORIG, SE2->E2_FORNECE, SE2->E2_LOJA, SE2->E2_NATUREZ, cIdDoc, SE2->E2_EMISSAO)) > 0
			cErro := "Erro: [ Título já baixado com imposto do configurador de tributos: ajuste no TAF ]"
	EndCase

	For nI := 1 To Len(aBaixas)
		If !Empty(cErro)
			Exit
		EndIf
		If aBaixas[nI][BX_FKY]
			Loop
		EndIf

		cErro := fVldBaixa(aBaixas[nI])
		If Empty(cErro)
			cErro := fMontaFKY(aBaixas[nI], cNatRen, aImp, lTotal, @aFKY)
		EndIf
		If Empty(cErro)
			For nX := 1 To Len(aFKY)
				RecLock("FKY", .T.)
					FKY->FKY_FILIAL	:= aFKY[nX][1]
					FKY->FKY_IDFKY	:= FWUUIDV4()
					FKY->FKY_IDDOC	:= aFKY[nX][2]
					FKY->FKY_IDFK2	:= aBaixas[nI][BX_ID]
					FKY->FKY_TABORI	:= aFKY[nX][3]
					FKY->FKY_IDORIG	:= aFKY[nX][4]
					FKY->FKY_TPIMP	:= aFKY[nX][5]
					FKY->FKY_NATREN	:= aFKY[nX][6]
					FKY->FKY_BASETR	:= aFKY[nX][7]
					FKY->FKY_VLIMP	:= aFKY[nX][8]
					FKY->FKY_BASENR	:= aFKY[nX][9]
					FKY->FKY_VLIMPN	:= aFKY[nX][10]
					FKY->FKY_NUMPRO	:= aFKY[nX][11]
					FKY->FKY_TPPROC	:= aFKY[nX][12]
					FKY->FKY_CODSUS	:= aFKY[nX][13]
					FKY->FKY_VLBRUT	:= aFKY[nX][14]
				FKY->(MsUnlock())
			Next

			//Relê antes do sucesso: cada imposto da baixa com a natureza
			FKY->(DbSetOrder(3))	//FKY_FILIAL+FKY_IDFK2+FKY_NATREN+FKY_TPIMP
			For nX := 1 To Len(aImp)
				If !FKY->(DbSeek(xFilial("FKY") + aBaixas[nI][BX_ID] + cNatRen + PadR(aImp[nX][1], TamSX3("FKY_TPIMP")[1])))
					cErro := "Erro: [ A natureza de rendimento não ficou gravada na baixa de " + DToC(aBaixas[nI][BX_DATA]) + ". Nada foi alterado ]"
				EndIf
			Next
			nQtd++
		EndIf
	Next

	If !Empty(cErro)
		nQtd := 0
	EndIf

Return cErro

//Recusas de cada baixa: o que não é pagamento deste título e o que já foi ao TAF ou à Receita
Static Function fVldBaixa(aBaixa as array) as character

	Local cData		as character
	Local cErro		as character
	Local dCorte	as date

	cData	:= DToC(aBaixa[BX_DATA])
	cErro	:= ""
	dCorte	:= SToD(SuperGetMV("FS_C010451", .F., ""))	//Opcional (AAAAMMDD): recusa pagamento anterior à data. Sem o parâmetro, não há corte

	Do Case
		Case aBaixa[BX_MOTIVO] == "CMP"
			cErro := "Erro: [ Baixa de " + cData + " por compensação: a natureza vai no adiantamento, ou ajuste no TAF ]"
		Case aBaixa[BX_MOTIVO] $ "FAT|LIQ|DSD|AGL"
			cErro := "Erro: [ Baixa de " + cData + " por fatura, liquidação, desdobramento ou aglutinação: informe a natureza no título gerado ]"
		Case aBaixa[BX_MOTIVO] $ "PCC|IRF|ISS|IMR"
			cErro := "Erro: [ Baixa de imposto em " + cData + " pelo borderô: ajuste no TAF ]"
		Case aBaixa[BX_REINF] == "1"
			cErro := "Erro: [ Pagamento de " + cData + " já integrado ao TAF: ajuste no TAF ]"
		Case aBaixa[BX_DATA] < dCorte
			cErro := "Erro: [ Pagamento de " + cData + " anterior à data de corte (" + DToC(dCorte) + "): ajuste no TAF ]"
		Case fMesTransm(aBaixa[BX_DATA])
			cErro := "Erro: [ Pagamento de " + cData + " em mês já transmitido no Reinf: ajuste no TAF ]"
	EndCase

Return cErro

//O TAF tem evento da série R-4000 do mês já transmitido: fechamento (R-4099), pessoa física (R-4010) ou jurídica (R-4020)
Static Function fMesTransm(dPagto as date) as logical

	Local aTab		as array
	Local cQuery	as character
	Local cTab		as character
	Local lRet		as logical
	Local nI		as numeric

	aTab	:= {{"V3W", "V3W_ATIVO = '1' AND V3W_SITPER = '0'"}, {"V4Q", "V4Q_EVENTO <> 'E'"}, {"V5C", "V5C_EVENTO <> 'E'"}}
	lRet	:= .F.

	For nI := 1 To Len(aTab)
		cTab := aTab[nI][1]
		If !lRet .And. AliasInDic(cTab) .And. TCCanOpen(RetSqlName(cTab))
			cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName(cTab)
			cQuery += " WHERE " + cTab + "_FILIAL LIKE '" + AllTrim(xFilial("SE2")) + "%'"		//Estabelecimentos da mesma empresa
			cQuery += " AND " + cTab + "_PERAPU = '" + StrZero(Month(dPagto), 2) + StrZero(Year(dPagto), 4) + "'"
			cQuery += " AND " + cTab + "_STATUS IN ('2', '4')"		//2=Transmitido, aguardando retorno; 4=Transmitido
			cQuery += " AND " + aTab[nI][2]
			cQuery += " AND D_E_L_E_T_ = ' '"
			lRet := MPSysExecScalar(ChangeQuery(cQuery), "QTD") > 0
		EndIf
	Next

Return lRet

//Monta a FKY de uma baixa como a baixa padrão (FINM020): junta os impostos calculados e retidos e chama a GetPropImp (FINXREINF)
Static Function fMontaFKY(aBaixa as array, cNatRen as character, aImp as array, lTotal as logical, aFKY as array) as character

	Local aImpBx	as array
	Local cChave	as character
	Local cErro		as character
	Local lIguais	as logical
	Local lParcial	as logical
	Local nI		as numeric
	Local nImpBx	as numeric
	Local nPos		as numeric

	aFKY		:= {}
	aImpBx		:= {}
	cErro		:= ""
	lParcial	:= .F.
	nImpBx		:= 0

	DbSelectArea("FK3")
	cChave := xFilial("FK3") + "FK2" + aBaixa[BX_ID]
	FK3->(DbSetOrder(2))	//FK3_FILIAL+FK3_TABORI+FK3_IDORIG+FK3_IMPOS
	FK3->(DbSeek(cChave))
	While FK3->(!Eof()) .And. FK3->(FK3_FILIAL + FK3_TABORI + FK3_IDORIG) == cChave
		If fPosFK4(aBaixa[BX_ID], FK3->FK3_IDRET)	//Retido nesta baixa
			nImpBx += FK4->FK4_VALOR
			aAdd(aImpBx, {FK4->FK4_IMPOS, FK4->FK4_IDFK4, FK3->FK3_BASIMP, FK4->FK4_VALOR, aBaixa[BX_VALOR], "FK4", {}, 0})
		Else	//Só calculado: a base vem da FKW e depende da proporção da baixa
			aAdd(aImpBx, {FK3->FK3_IMPOS, FK3->FK3_IDFK3, FK3->FK3_BASIMP, 0, aBaixa[BX_VALOR], "FK3", {}, 0})
			lParcial := !lTotal
		EndIf
		FK3->(DbSkip())
	EndDo

	If aImp[1][1] == "SEMIMP" .And. Len(aImpBx) == 0
		aAdd(aImpBx, {"SEMIMP", aImp[1][2], aBaixa[BX_VALOR], 0, aBaixa[BX_VALOR], "FKW", {}, 0})
	EndIf

	lIguais := Len(aImpBx) == Len(aImp)
	For nI := 1 To Len(aImp)
		lIguais := lIguais .And. aScan(aImpBx, {|x| AllTrim(x[1]) == aImp[nI][1]}) > 0
	Next

	Do Case
		Case !lIguais
			cErro := "Erro: [ Os impostos calculados na baixa de " + DToC(aBaixa[BX_DATA]) + " não são os do título: ajuste no TAF ]"
		Case lParcial
			cErro := "Erro: [ Baixa parcial de " + DToC(aBaixa[BX_DATA]) + " com imposto calculado e não retido: ajuste no TAF ]"
		Otherwise
			GetPropImp(fChaveFK7(), aImpBx, nImpBx, @aFKY)
			If Len(aFKY) <> Len(aImpBx)
				cErro := "Erro"
			EndIf
			For nI := 1 To Len(aFKY)
				nPos := aScan(aImp, {|x| x[1] == AllTrim(aFKY[nI][5])})
				If Len(aFKY[nI]) < 14 .Or. nPos == 0 .Or. aFKY[nI][6] <> cNatRen .Or. aFKY[nI][7] <= 0
					cErro := "Erro"
				ElseIf aFKY[nI][3] == "FK3" .And. Abs(aFKY[nI][7] - aImp[nPos][3]) >= 0.01	//Baixa total: a base é a do título
					cErro := "Erro"
				EndIf
			Next
			If !Empty(cErro)
				cErro := "Erro: [ O Protheus não calculou a base da natureza de rendimento para a baixa de " + DToC(aBaixa[BX_DATA]) + ": ajuste no TAF ]"
			EndIf
	EndCase

Return cErro

//Posiciona a retenção (FK4) feita na própria baixa. O FK4_IDFK4 se repete entre filiais e a retenção pode ser de outra baixa
Static Function fPosFK4(cIdFK2 as character, cIdFK4 as character) as logical

	Local lRet	as logical

	lRet := .F.
	If !Empty(cIdFK4)
		DbSelectArea("FK4")
		FK4->(DbSetOrder(1))	//FK4_FILIAL+FK4_IDFK4
		lRet := FK4->(DbSeek(xFilial("FK4") + cIdFK4)) .And. FK4->FK4_IDORIG == cIdFK2
	EndIf

Return lRet
