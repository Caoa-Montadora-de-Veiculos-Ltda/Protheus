#Include "Protheus.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA200FIL
Ponto de Entrada para localizar o título a receber (SE1) durante o processamento
do retorno CNAB (FINA200), usando uma query SQL otimizada com TCSqlToArr.
@type User Function
@author Wanderley M Silva
@since 19/08/2025
@version 2.0
@history 19/08/2025; Wanderley M Silva; Refatorada para usar TCSqlToArr para melhor performance.
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - ID CNAB ou Nosso Número vazio (ou só zeros) não entra na busca: o boleto avulso casava com os títulos sem ID CNAB e o MAX(RECNO) escolhia um deles. Sem título, o SE1 fica sem registro (Found = .F.).
@return nRecnoSE1, Number, R_E_C_N_O_ do título encontrado na SE1 ou 0 se não encontrar.

@PARAMIXB aDados[1] = Número do Título    | Variavel de origem: cNumTit
          aDados[2] = Data da Baixa       | Variavel de origem: dBaixa
          aDados[3] = Tipo do Título      | Variavel de origem: cTipo
          aDados[4] = Nosso Número        | Variavel de origem: cNsNum
          aDados[5] = Valor da Despesa    | Variavel de origem: nDespes
          aDados[6] = Valor do Desconto   | Variavel de origem: nDescont
          aDados[7] = Valor do Abatimento | Variavel de origem: nAbatim
          aDados[8] = Valor Recebido      | Variavel de origem: nValRec
          aDados[9] = Juros               | Variavel de origem: nJuros
          aDados[10] = Multa              | Variavel de origem: nMulta
          aDados[11] = Outras Despesas    | Variavel de origem: nOutrDesp
          aDados[12] = Valor do Credito   | Variavel de origem: nValCc
          aDados[13] = Data do Credito    | Variavel de origem: dDataCred
          aDados[14] = Ocorrência         | Variavel de origem: cOcorr
          aDados[15] = Motivo do banco    | Variavel de origem: cMotBan
          aDados[16] = Linha Inteira      | Variavel de origem: xBuffer
          aDados[17] = Data de Vencimento | Variavel de origem: dDtVc
/*/
//-----------------------------------------------------------------------------

User Function FA200FIL()

	Local aDados      As Array
	Local nRecnoSE1   As Number
	Local cNossoNum   As Character
	Local cIdCnab     As Character
	Local cQuery      As Character
	Local aResultado  As Array
	Local cLinha      As Character
	Local cChave      As Character
	Local lTemNN      As Logical	// Chamado 001078
	Local lTemId      As Logical	// Chamado 001078

	nRecnoSE1  := 0
	cNossoNum  := ""
	cIdCnab    := ""
	cQuery     := ""
	aResultado := {}
	aDados     := PARAMIXB
	cLinha     := Alltrim(aDados[16])


	// AJUSTE AS POSIÇÕES ABAIXO CONFORME SEU LAYOUT CNAB
	cNossoNum := aDados[4]
	cIdCnab   := aDados[1]
	// Chamado 001078 - identificador vazio ou so zeros nao identifica titulo
	lTemNN    := !Empty(StrTran(cNossoNum, "0", ""))
	lTemId    := !Empty(StrTran(cIdCnab, "0", ""))

	// Monta a query para buscar o R_E_C_N_O_ na SE1.
	// A lógica CASE/WHEN prioriza a busca pelo E1_NUMBCO.
	cQuery := " SELECT "
	cQuery += "     MAX(CASE "
	If lTemNN
		cQuery += "         WHEN E1_NUMBCO = '" + cNossoNum + "' THEN R_E_C_N_O_ "
	EndIf
	If lTemId
		cQuery += "         WHEN E1_IDCNAB = '" + cIdCnab   + "' THEN R_E_C_N_O_ "
	EndIf
	cQuery += "         ELSE 0 "
	cQuery += "     END) AS RECNO_ENCONTRADO "
	cQuery += "  FROM " + RetSqlName("SE1")
	cQuery += " WHERE E1_FILIAL = '" + FWxFilial("SE1") + "' "
	Do Case
		Case lTemNN .And. lTemId
			cQuery += "   AND (E1_NUMBCO = '" + cNossoNum + "' OR E1_IDCNAB = '" + cIdCnab + "') "
		Case lTemNN
			cQuery += "   AND E1_NUMBCO = '" + cNossoNum + "' "
		Otherwise
			cQuery += "   AND E1_IDCNAB = '" + cIdCnab + "' "
	EndCase
	cQuery += "   AND D_E_L_E_T_ = ' ' "

	// Executa a query
	If lTemNN .Or. lTemId	// Chamado 001078
		TCSqlToArr(ChangeQuery(cQuery), @aResultado)
	EndIf

	// Se a query encontrou um resultado e ele é maior que 0, atribui à variável de retorno
	If !Empty(aResultado)
		If aResultado[1, 1] > 0
			nRecnoSE1 := aResultado[1, 1]
			
			DbSelectArea("SE1")
			dbSetOrder(1)
			SE1->(DbGoTo(nRecnoSE1))
			cChave:= SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO
			dbSeek(cChave)

		EndIf
	EndIf

	// Chamado 001078 - o padrao testa SE1->(Found()) depois do PE (FINA200): sem titulo, nao herda o Found de busca anterior
	If nRecnoSE1 == 0
		SE1->(DbSetOrder(1))
		SE1->(DbSeek(Replicate("*", GetSX3Cache("E1_FILIAL", "X3_TAMANHO"))))
	EndIf

Return(NIL)
