#Include "Totvs.ch"

/* ----------------------------------------------------------------------
User Function FA200POS
Ponto de entrada do retorno CNAB a Receber (FINA200 / FINA205).

Chamada no fonte padrao (fA200Ger):
    l200Pos := ExistBlock("FA200POS")
    ...
    If l200pos
        uRet := Execblock("FA200POS",.F.,.F.,{aValores})
        If ValType( uRet ) == 'A'
            aValores := aClone(uRet)
        Endif
    Endif
Executa uma vez por linha de detalhe, logo apos o posicionamento da SEB,
antes da localizacao do titulo na SE1 e fora do BEGIN TRANSACTION.

PARAMIXB = {aValores}:
    aValores[01] cNumTit (IDCNAB)    aValores[02] dBaixa
    aValores[14] cOcorr (banco)      aValores[15] cMotBan

MIT044/GAP019 (ID068) - repassa IDCNAB e ocorrencia para U_C68RETZ20
(CAOA68.PRW), que atualiza o Z20_STATUS e o E1_INSTR2.

Chamado 001021 (ID213 FEBA) - classifica a ZI1 gravada pelo F200VAR para esta
linha (U_FEBACLAS, FEBARECO.prw), usando a SEB ja posicionada pelo padrao:
o padrao decide baixa/rejeicao pelo SEB->EB_OCORR (codigo do sistema),
nao pelo codigo do banco (padrao:FINA200.PRX:1722, :1755).

Retorna Nil de proposito: com retorno array o padrao substitui o
aValores pelo retorno - devolver o PARAMIXB ({aValores}) quebraria o
array (ex: aValores[8] no PE FINA200). Este PE nao altera nenhuma
variavel do retorno.

Qualquer erro na atualizacao da Z20 ou na classificacao e apenas
registrado no console, para nunca interromper o processamento do arquivo
do banco. As duas partes sao independentes: a falha de uma nao impede a
outra.

@type   Function
@author Wanderley M Silva
@since  18/11/2026
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - classificacao da ZI1 da linha (ZI1_XCODST/ZI1_XTRAT/observacao) pela SEB posicionada, em Begin Sequence proprio.
@see CAOA68.prw
@see FEBARECO.prw
---------------------------------------------------------------------- */
User Function FA200POS()
	Local aVal   := {}
	Local bErro  := ErrorBlock({|e| Break(e)})
	Local oErro  := Nil

	If ValType(PARAMIXB) == "A" .And. Len(PARAMIXB) > 0 .And. ValType(PARAMIXB[1]) == "A"
		aVal := PARAMIXB[1]
	EndIf

	Begin Sequence
		If Len(aVal) >= 15 .And. FindFunction("U_C68RETZ20")
			U_C68RETZ20(aVal[1], aVal[14], aVal[2], aVal[15])
		EndIf
	Recover Using oErro
		Conout("[FA200POS > CAOA68] Falha ao atualizar Z20 no retorno CNAB: " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	// Chamado 001021 - classificacao da ZI1 (independente da Z20)
	oErro := Nil
	Begin Sequence
		If Len(aVal) >= 15
			fClassZI1(aVal)
		EndIf
	Recover Using oErro
		Conout("[FA200POS > FEBA] Falha ao classificar a ZI1 do retorno CNAB (IDCNAB " + ;
			IIf(Len(aVal) >= 1, AllTrim(cValToChar(aVal[1])), "?") + "): " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

Return Nil

/*/{Protheus.doc} fClassZI1
Chamado 001021 - classifica a ZI1 gravada pelo F200VAR para esta linha.
A ZI1 e localizada pelo RECNO guardado no F200VAR (U_F2VARZI1), conferido
pela chave IDCNAB + ocorrencia. Sem RECNO (F200VAR falhou ou nao gravou),
nao faz nada: a reconciliacao (U_FEBARECO) classifica depois.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   aVal, Array, aValores da linha
@return  Nil
/*/
Static Function fClassZI1(aVal)
	Local aAreaSEB := SEB->(FWGetArea())
	Local aAreaSE1 := SE1->(FWGetArea())
	Local aAreaZI1 := ZI1->(FWGetArea())
	Local nRecZI1  := 0
	Local lSEB     := .F.
	Local cEbOcorr := ""
	Local cDescSEB := ""
	Local cDescMot := ""

	If !FindFunction("U_F2VARZI1") .Or. !FindFunction("U_FEBACLAS")
		Return Nil
	EndIf

	nRecZI1 := U_F2VARZI1(aVal[1], aVal[14])
	If nRecZI1 == 0
		Return Nil
	EndIf

	// SEB posicionada pelo padrao (padrao:FINA200.PRX:1485-1488): confere
	// se e a ocorrencia desta linha, do banco do arquivo, tipo retorno
	lSEB := !SEB->(Eof()) .And. SEB->EB_FILIAL == xFilial("SEB") .And. ;
		AllTrim(SEB->EB_TIPO) == "R" .And. ;
		AllTrim(SEB->EB_REFBAN) == AllTrim(cValToChar(aVal[14])) .And. ;
		AllTrim(SEB->EB_BANCO) == AllTrim(FI0->FI0_BCO)

	If lSEB
		cEbOcorr := SEB->EB_OCORR
		cDescSEB := SEB->EB_DESCRI
		If SEB->(FieldPos("EB_DESCMOT")) > 0 .And. !Empty(SEB->EB_MOTBAN)
			cDescMot := SEB->EB_DESCMOT
		EndIf
	EndIf

	U_FEBACLAS(nRecZI1, cEbOcorr, lSEB, cDescSEB, cDescMot, .F.)

	ZI1->(FWRestArea(aAreaZI1))
	SE1->(FWRestArea(aAreaSE1))
	SEB->(FWRestArea(aAreaSEB))

Return Nil
