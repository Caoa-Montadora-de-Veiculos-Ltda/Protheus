#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

//Posições do vetor de impostos
#Define IMP_COD		1	//Imposto (FK3_IMPOS)
#Define IMP_VALOR	2	//Valor retido
#Define IMP_BASE	3	//Base
#Define IMP_NAT		4	//Natureza do imposto
#Define IMP_CODRET	5	//Código de retenção

/*/{Protheus.doc} F0119909
PIS, COFINS e CSLL do PA sem movimento bancário retidos no pagamento do PA (definição do Financeiro/Fiscal CAOA, 09/12/2026:
IRRF na inclusão do PA; PCC quando o PA movimenta o banco).
O PA sem movimento bancário nasce só com o IRRF (o pedido de compras pelo F0119902 e a inclusão manual pelo F0119910 deixam o
MVPAGANT em branco, e o padrão trata o PCC como de título comum: E2_PRETPIS = 1, para a baixa com MV_BX10925 = 1). Na geração do
movimento bancário do PA o padrão não retém o PCC (FINA090.PRX, !lIsTitPA). Esta função faz a retenção nesse momento, antes de o
padrão ler o saldo: desconta o PCC do valor do PA, grava a FK3/FK4, gera o título TX e acerta o vínculo com o pedido (FIE); o
movimento bancário sai pelo líquido.
Chamada pelo FA090TIT (Baixa Automática, também pelas Funções Contas a Pagar) e pelo F240TBOR (PA no borderô para pagamento por
CNAB), com a SE2 do PA posicionada e dentro da transação da rotina.
@type    User function
@author  Joni Lima
@since   08/12/2026
@version 12.1.2510
@param   cOrigem, character, rotina que paga o PA (FK3_ORIGEM/FK4_ORIGEM); padrão FunName()
@return  logical, .F. só se a retenção falhou (a rotina não deve pagar o PA); .T. se reteve ou se não há PCC a reter
@history 08/12/2026; Joni Lima; Chamado 001042 - criação (PCC na inclusão do PA do pedido)
@history 09/12/2026; Joni Lima; Chamado 001042 - PCC no pagamento do PA (manual e do pedido); deixa de reter na inclusão
/*/
User Function F0119909(cOrigem as character) as logical

	Local aArea		as array
	Local aCodRet	as array
	Local aImp		as array
	Local cPagAnt	as character
	Local lRet		as logical
	Local nCof		as numeric
	Local nCsl		as numeric
	Local nPcc		as numeric
	Local nPis		as numeric
	Local nRecSE2	as numeric

	Default cOrigem := FunName()

	lRet	:= .T.

	//Só PA em reais, com saldo integral, PCC deixado para a baixa (E2_PRETxxx = 1) e com MV_BX10925 = 1
	If AllTrim(SE2->E2_TIPO) <> "PA" .Or. SE2->E2_MOEDA <> 1 .Or. SE2->E2_SALDO <> SE2->E2_VALOR .Or.;
		SuperGetMV("MV_BX10925", .T., "2") <> "1" .Or. !Empty(SE2->(E2_PARCPIS + E2_PARCCOF + E2_PARCSLL))
		Return lRet
	EndIf

	nPis	:= IIf(SE2->E2_PRETPIS == "1", SE2->E2_PIS   , 0)
	nCof	:= IIf(SE2->E2_PRETCOF == "1", SE2->E2_COFINS, 0)
	nCsl	:= IIf(SE2->E2_PRETCSL == "1", SE2->E2_CSLL  , 0)
	nPcc	:= nPis + nCof + nCsl

	If nPcc <= 0 .Or. nPcc >= SE2->E2_VALOR
		Return lRet
	EndIf

	//Valor mínimo de retenção do PCC (Lei 13.137), se o título aplica o mínimo
	If SE2->E2_APLVLMN <> "2" .And. nPcc <= SuperGetMV("MV_VL13137", .T., 10)
		Return lRet
	EndIf

	//PA que já movimentou o banco não é alterado
	If F080MovPA(.T., SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_TIPO, SE2->E2_FORNECE, SE2->E2_LOJA) > 0
		Return lRet
	EndIf

	aArea	:= {SA2->(FWGetArea()), SED->(FWGetArea()), FIE->(FWGetArea()), FWGetArea()}
	nRecSE2	:= SE2->(Recno())

	SA2->(DbSetOrder(1))	//A2_FILIAL+A2_COD+A2_LOJA
	SA2->(DbSeek(xFilial("SA2") + SE2->(E2_FORNECE + E2_LOJA)))
	SED->(DbSetOrder(1))	//ED_FILIAL+ED_CODIGO
	SED->(DbSeek(xFilial("SED") + SE2->E2_NATUREZ))

	aCodRet	:= GetCodRet()
	aImp	:= {}
	fAddImp(@aImp, "PIS", nPis, SE2->E2_BASEPIS, SuperGetMV("MV_PISNAT"), aCodRet[1])
	fAddImp(@aImp, "COF", nCof, SE2->E2_BASECOF, SuperGetMV("MV_COFINS"), aCodRet[2])
	fAddImp(@aImp, "CSL", nCsl, SE2->E2_BASECSL, SuperGetMV("MV_CSLL")  , aCodRet[3])

	lRet := fGravaFK(aImp, cOrigem)
	If lRet
		RecLock("SE2", .F.)
			If GetNewPar("MV_PABRUTO", "2") <> "1"	//1 = os impostos não são descontados do PA
				SE2->E2_VALOR	-= nPcc
				SE2->E2_SALDO	-= nPcc
				SE2->E2_VLCRUZ	:= SE2->E2_VALOR
			EndIf
			If nPis > 0
				SE2->E2_VRETPIS	:= nPis
				SE2->E2_PRETPIS	:= " "
			EndIf
			If nCof > 0
				SE2->E2_VRETCOF	:= nCof
				SE2->E2_PRETCOF	:= " "
			EndIf
			If nCsl > 0
				SE2->E2_VRETCSL	:= nCsl
				SE2->E2_PRETCSL	:= " "
			EndIf
		SE2->(MsUnlock())

		//Vínculo com o pedido de compras (F0119908): acompanha o valor do PA
		If GetNewPar("MV_PABRUTO", "2") <> "1"
			fAjustaFIE(nPcc)
		EndIf

		//Título TX, com os mesmos parâmetros da Fa050GerPa (finxinc.prx)
		cPagAnt		:= MVPAGANT
		MVPAGANT	:= SE2->E2_TIPO
		FGrvImpPcc(nPis, nCof, nCsl, nRecSE2, .F., .T., "  ", "FINA080", SE2->E2_MOEDA, , 0, , , , , .F., .F., .F., .F., .F., .F.)
		MVPAGANT	:= cPagAnt
	EndIf

	AEval(aArea, {|x| FWRestArea(x)})
	SE2->(DbGoTo(nRecSE2))

Return lRet

/*/{Protheus.doc} F0119910
Inclusão de título a pagar pelo Contas a Pagar e pelas Funções Contas a Pagar (aRotina do FINA050, trocado no F050ROT).
Com as perguntas do FIN050 de PA sem movimento bancário (05 = 2 e 09 = 2), a inclusão roda com o MVPAGANT em branco, como a
do PA pelo pedido de compras (F0119902): o PA nasce só com o IRRF e o PCC fica para o pagamento (U_F0119909).
Rotina automática (ExecAuto) e o pedido de compras seguem como estão.
@type    User function
@author  Joni Lima
@since   09/12/2026
@version 12.1.2510
@param   cAlias, character, alias do browse
@param   nReg, numeric, registro posicionado
@param   nOpc, numeric, opção do aRotina
@param   xPar4, variant, quarto parâmetro repassado ao FA050Inclu
@return  variant, retorno do FA050Inclu
@history 09/12/2026; Joni Lima; Chamado 001042 - criação
/*/
User Function F0119910(cAlias, nReg, nOpc, xPar4)

	Local cPagAnt	:= MVPAGANT
	Local lSemMov	:= .F.
	Local xRet		:= Nil

	lSemMov := !IsBlind() .And. !(Type("lF050Auto") == "L" .And. lF050Auto) .And. !FWIsInCallStack("U_F0119902") .And.;
		Type("MV_PAR05") == "N" .And. Type("MV_PAR09") == "N" .And. MV_PAR05 == 2 .And. MV_PAR09 == 2 .And.;
		SuperGetMV("MV_BX10925", .T., "2") == "1"

	If lSemMov
		MVPAGANT := "  "
	EndIf

	xRet := FA050Inclu(cAlias, nReg, nOpc, xPar4)

	MVPAGANT := cPagAnt

Return xRet

/*/{Protheus.doc} F0119911
Exclusão do PA sem movimento bancário que nasceu só com o IRRF (pedido de compras e U_F0119910): como a inclusão rodou com o
MVPAGANT em branco, o título do IRRF foi gravado como TX, e a exclusão padrão do PA só apaga o IRRF do tipo TXA
(FINA050.PRX, FA050Delet: "cTipo $ MVPAGANT .And. !lIRPFBaixa"). Esta função passa o IRRF em aberto do PA para TXA (SE2 e FK7),
para a exclusão padrão apagar o título do IRRF junto com o PA.
Chamada pelo FA050B01 (dentro da transação da exclusão, antes de o padrão apagar os impostos), com a SE2 do PA posicionada.
@type    User function
@author  Joni Lima
@since   09/12/2026
@version 12.1.2510
@return  logical, .T.
@history 09/12/2026; Joni Lima; Chamado 001042 - criação
/*/
User Function F0119911() as logical

	Local aArea		as array
	Local cChvAnt	as character
	Local cIdFK7	as character
	Local cNatIRF	as character
	Local cTitPai	as character
	Local nRecPA	as numeric

	If AllTrim(SE2->E2_TIPO) <> "PA"
		Return .T.
	EndIf

	aArea	:= {SA2->(FWGetArea()), FK7->(FWGetArea()), SE2->(FWGetArea()), FWGetArea()}
	nRecPA	:= SE2->(Recno())

	//IRRF na baixa: o padrão já procura o TX
	SA2->(DbSetOrder(1))	//A2_FILIAL+A2_COD+A2_LOJA
	If SA2->(MsSeek(xFilial("SA2") + SE2->(E2_FORNECE + E2_LOJA))) .And. SA2->A2_CALCIRF == "2"
		AEval(aArea, {|x| FWRestArea(x)})
		Return .T.
	EndIf

	cNatIRF	:= PadR(&(GetMv("MV_IRF")), TamSX3("E2_NATUREZ")[1])
	cTitPai	:= SE2->(E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA)

	SE2->(DbSetOrder(17))	//E2_FILIAL+E2_TITPAI
	SE2->(MsSeek(xFilial("SE2") + cTitPai))
	While SE2->(!Eof()) .And. AllTrim(SE2->(E2_FILIAL + E2_TITPAI)) == AllTrim(xFilial("SE2") + cTitPai)
		If SE2->E2_NATUREZ == cNatIRF .And. AllTrim(SE2->E2_TIPO) == AllTrim(MVTAXA) .And. SE2->E2_SALDO == SE2->E2_VALOR
			cChvAnt	:= SE2->(E2_FILIAL + "|" + E2_PREFIXO + "|" + E2_NUM + "|" + E2_PARCELA + "|" + E2_TIPO + "|" + E2_FORNECE + "|" + E2_LOJA)
			cIdFK7	:= FINBuscaFK7(cChvAnt, "SE2")
			RecLock("SE2", .F.)
				SE2->E2_TIPO := MVTXA
			SE2->(MsUnlock())
			If !Empty(cIdFK7)
				FK7->(DbSetOrder(1))	//FK7_FILIAL+FK7_IDDOC
				If FK7->(MsSeek(xFilial("FK7") + cIdFK7))
					RecLock("FK7", .F.)
						FK7->FK7_CHAVE := SE2->(E2_FILIAL + "|" + E2_PREFIXO + "|" + E2_NUM + "|" + E2_PARCELA + "|" + E2_TIPO + "|" + E2_FORNECE + "|" + E2_LOJA)
						If FK7->(FieldPos("FK7_TIPO")) > 0
							FK7->FK7_TIPO := SE2->E2_TIPO
						EndIf
					FK7->(MsUnlock())
				EndIf
			EndIf
		EndIf
		SE2->(DbSkip())
	EndDo

	AEval(aArea, {|x| FWRestArea(x)})
	SE2->(DbGoTo(nRecPA))

Return .T.

//Acrescenta o imposto, se houver valor. Sem base gravada no título, usa o valor bruto
Static Function fAddImp(aImp as array, cImp as character, nValor as numeric, nBase as numeric, cNat as character, cCodRet as character)

	If nValor > 0
		If nBase <= 0
			nBase := SE2->(E2_VALOR + E2_IRRF + E2_INSS + E2_ISS + E2_SEST)
		EndIf
		aAdd(aImp, {cImp, nValor, nBase, PadR(AllTrim(cNat), TamSX3("ED_CODIGO")[1]), cCodRet})
	EndIf

Return

//Vínculo PA x pedido de compras (FIE) ainda não consumido: desconta o PCC retido
Static Function fAjustaFIE(nPcc as numeric)

	Local cChave	as character

	cChave := xFilial("FIE") + "P" + SE2->(E2_FORNECE + E2_LOJA + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO)

	FIE->(DbSetOrder(3))	//FIE_FILIAL+FIE_CART+FIE_FORNEC+FIE_LOJA+FIE_PREFIX+FIE_NUM+FIE_PARCEL+FIE_TIPO+FIE_PEDIDO
	If FIE->(MsSeek(cChave))
		While FIE->(!Eof()) .And. FIE->(FIE_FILIAL + FIE_CART + FIE_FORNEC + FIE_LOJA + FIE_PREFIX + FIE_NUM + FIE_PARCEL + FIE_TIPO) == cChave
			If FIE->FIE_SALDO == FIE->FIE_VALOR .And. FIE->FIE_VALOR > nPcc
				RecLock("FIE", .F.)
					FIE->FIE_VALOR	-= nPcc
					FIE->FIE_SALDO	-= nPcc
				FIE->(MsUnlock())
				Exit
			EndIf
			FIE->(DbSkip())
		EndDo
	EndIf

Return

//Grava o imposto calculado (FK3) e o retido (FK4) do título, pelo modelo padrão do PA (FINM050)
Static Function fGravaFK(aImp as array, cOrigem as character) as logical

	Local cIdFK4	as character
	Local cIdFK7	as character
	Local lMotor	as logical
	Local lRet		as logical
	Local nI		as numeric
	Local oFK3		as object
	Local oFK4		as object
	Local oModel	as object

	cIdFK7	:= FINGrvFK7("SE2", SE2->(E2_FILIAL + "|" + E2_PREFIXO + "|" + E2_NUM + "|" + E2_PARCELA + "|" + E2_TIPO + "|" + E2_FORNECE + "|" + E2_LOJA))
	lMotor	:= FindFunction("FTemMotor") .And. FTemMotor()

	oModel	:= FWLoadModel("FINM050")
	oModel:SetOperation(MODEL_OPERATION_INSERT)
	oModel:Activate()
	oModel:SetValue("MASTER", "E5_GRV", .T.)
	oModel:SetValue("MASTER", "NOVOPROC", .T.)
	oModel:GetModel("FKADETAIL"):SetValue("FKA_IDORIG", cIdFK7)
	oModel:GetModel("FKADETAIL"):SetValue("FKA_TABORI", "SE2")
	oFK3	:= oModel:GetModel("FK3DETAIL")
	oFK4	:= oModel:GetModel("FK4DETAIL")

	For nI := 1 To Len(aImp)
		If nI > 1
			oFK3:AddLine()
		EndIf
		If !oFK4:IsEmpty()	//A FK4 é filha da linha da FK3
			oFK4:AddLine()
		EndIf
		cIdFK4 := FINFKSID("FK4", "FK4_IDFK4")

		oFK3:SetValue("FK3_IDFK3" , FINFKSID("FK3", "FK3_IDFK3"))
		oFK3:SetValue("FK3_DATA"  , dDataBase)
		oFK3:SetValue("FK3_ORIGEM", cOrigem)
		oFK3:SetValue("FK3_IMPOS" , aImp[nI][IMP_COD])
		oFK3:SetValue("FK3_RECPAG", "P")
		oFK3:SetValue("FK3_MOEDA" , "01")
		oFK3:SetValue("FK3_VALOR" , aImp[nI][IMP_VALOR])
		oFK3:LoadValue("FK3_NATURE", aImp[nI][IMP_NAT])		//LoadValue como na baixa padrão: a natureza vem de parâmetro
		oFK3:SetValue("FK3_FILORI", SE2->E2_FILORIG)
		oFK3:SetValue("FK3_BASIMP", aImp[nI][IMP_BASE])
		oFK3:SetValue("FK3_IDORIG", cIdFK7)
		oFK3:SetValue("FK3_TABORI", "SE2")
		oFK3:SetValue("FK3_CODRET", aImp[nI][IMP_CODRET])
		oFK3:SetValue("FK3_IDRET" , cIdFK4)

		oFK4:SetValue("FK4_IDFK4" , cIdFK4)
		oFK4:SetValue("FK4_DATA"  , dDataBase)
		oFK4:SetValue("FK4_ORIGEM", cOrigem)
		oFK4:SetValue("FK4_IMPOS" , aImp[nI][IMP_COD])
		oFK4:SetValue("FK4_RECPAG", "P")
		oFK4:SetValue("FK4_MOEDA" , "01")
		oFK4:SetValue("FK4_VALOR" , aImp[nI][IMP_VALOR])
		oFK4:LoadValue("FK4_NATURE", aImp[nI][IMP_NAT])
		oFK4:SetValue("FK4_FILORI", SE2->E2_FILORIG)
		oFK4:SetValue("FK4_BASIMP", aImp[nI][IMP_BASE])
		oFK4:SetValue("FK4_CODRET", aImp[nI][IMP_CODRET])

		If lMotor
			oFK3:SetValue("FK3_CLIFOR", SE2->E2_FORNECE)
			oFK3:SetValue("FK3_LOJA"  , SE2->E2_LOJA)
			oFK3:SetValue("FK3_CGC"   , SA2->A2_CGC)
			oFK3:SetValue("FK3_RAICGC", SubStr(SA2->A2_CGC, 1, 8))
			oFK3:SetValue("FK3_VLMOE2", aImp[nI][IMP_VALOR])
			oFK4:SetValue("FK4_CLIFOR", SE2->E2_FORNECE)
			oFK4:SetValue("FK4_LOJA"  , SE2->E2_LOJA)
			oFK4:SetValue("FK4_CGC"   , SA2->A2_CGC)
			oFK4:SetValue("FK4_RAICGC", SubStr(SA2->A2_CGC, 1, 8))
			oFK4:SetValue("FK4_VLMOE2", aImp[nI][IMP_VALOR])
		EndIf
	Next nI

	lRet := oModel:VldData()
	If lRet
		oModel:CommitData()
	Else
		Help(, , "F0119909", , "PIS, COFINS e CSLL do PA não gerados: " + cValToChar(oModel:GetErrorMessage()[4]) + " - " + cValToChar(oModel:GetErrorMessage()[6]), 1, 0)
	EndIf
	oModel:DeActivate()
	oModel:Destroy()

Return lRet
