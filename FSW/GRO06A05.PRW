#INCLUDE "TOTVS.CH"
/*
Função para criação da Tabela para conciliação Bancária
Protheus.
Alan Oliveira
12.05.20
*/
User Function GRO06A05(_cId,_cIDPORTl,_dEmissao,_nBruto,_nTaxa1,_nTaxa2,_nLiquido,_cStatus,_cMeio,_cParcPago,_cNomeArq,_cNomeApi,_cDatehora,_cTransa,_cTpCap,_cNumCar,_cRede,_cSeqProc,_dDTlanc,_cFilori,_cCnpj,_OperPag,_TxAntec)

	Local _cQuery       := ""
	Local _trbP14       := ""
	Local _cStatu       := "A"
	Local _cObs         := ""
	Local _cFilaux	    := ""
	Local _cCnpjFil     := ""

	Default _cId        := ""
	Default _cIDPORTl  := ""
	Default _dEmissao   := Dtos(dDataBase)
	Default _nBruto     := 0
	Default _nTaxa1     := 0
	Default _nTaxa2     := 0
	Default _nLiquido   := 0
	Default _cStatus    := ""
	Default _cMeio      := ""
	Default _cParcPago  := ""
	Default _cNomeArq   := ""
	Default _cNomeApi   := ""
	Default _cDatehora  := ""
	Default _cTransa    := ""
	Default _cNumCar    := ""
	Default _cRede      := ""
	Default _cSeqProc   := ""
	Default _dDTlanc    := Dtos(dDataBase)
	Default _cCnpj      := ""
	Default _cFilori    := ""
	Default _OperPag    := ""
	Default _TxAntec    := 0

	_trbP14 := GetNextAlias()
	BEGINSQL ALIAS _trbP14
		SELECT P14_ID,R_E_C_N_O_ AS RECP14
		FROM %table:P14% P14
		WHERE   P14.P14_FILIAL = %xFilial:P14%
			AND P14.P14_NOMEAP = %exp:_cNomeApi%
			AND P14.P14_ID     = %exp:_cId%
			AND P14.P14_PARCPA = %exp:_cParcPago%
			AND P14.P14_SEQPRO = %exp:_cSeqProc%
			AND P14.P14_FILORI <> ' '
			AND P14.%NotDel%
	ENDSQL

	If Empty((_trbP14)->P14_ID)

		If Empty(_cId)
			_cStatu := "N"
			_cObs   := "ID do Titulo Vazio, gravado ID de transação, verificar registro"
			_cId    := _cIDPORTl
		Else
			//Caso a Fiilial esteja em branco, ele busca a filial do titulo com o mesmo nsu
			if Empty(_cFilori)
				_cQuery := " SELECT NVL(P14_FILORI,'') P14FILORI FROM " +RetSqlName("P14") + " WHERE P14_FILIAL  = '"+xFilial("P14") +"' AND P14_ID = '"+aLLTRIM(_cId)+"' AND D_E_L_E_T_ = ' ' "
				_cFilaux:= MPSysExecScalar(_cQuery,"P14FILORI")
				_cFilori:= _cFilaux
			EndIf
		Endif

		//Verifica Filial de Captura para os casos de POS BANCO SAFRA e pix BRADESCO
		If Empty(_cFilori)
			_cQuery  := "SELECT NVL(M0_CODFIL,'') CNPJFIL FROM SYS_COMPANY WHERE M0_CGC = '"+_cCnpj+"'"
			_cCnpjFil:= MPSysExecScalar(_cQuery,"CNPJFIL")
			_cFilori := _cCnpjFil
		Endif

		//incluindo informações na primeira tabela temporaria com inforções do titulo
		Reclock("P14",.T.)
		P14->P14_FILIAL := xFilial("P14")
		P14->P14_ID     := _cId
		P14->P14_IDPIX  := _cIDPORTl
		P14->P14_EMISSA := sTod(_dEmissao)
		P14->P14_BRUTO  := _nBruto
		P14->P14_TAXA1  := _nTaxa1
		P14->P14_TAXA2  := _nTaxa2
		P14->P14_LIQUID := _nLiquido
		P14->P14_STATUS := _cStatus
		P14->P14_MEIO   := _cMeio
		P14->P14_PARCPA := _cParcPago
		P14->P14_NOMEAR := _cNomeArq
		P14->P14_NOMEAP := _cNomeApi
		P14->P14_DATEHO := _cDatehora
		P14->P14_PROCES := _cStatu
		P14->P14_TPCAPT := _cTpCap
		P14->P14_NUMCAR := _cNumCar
		P14->P14_REDE   := _cRede
		P14->P14_SEQPRO := _cSeqProc
		P14->P14_DTLANC := sTod(_dDTlanc)
		P14->P14_OBS    := _cObs
		P14->P14_FILORI := _cFilori
		P14->P14_OPERPG := _OperPag  //Número da Operação de Pagamento
		P14->P14_TXANTE := _TxAntec  //Percentual da Taxa de Antecipação
		P14->(MsUnlock())
		cTextoErro += "GRO06A05 - Registro incluído na tabela P14. Data Emissão: "+DTOC(P14->P14_EMISSA)+" - ID: "+Alltrim(P14->P14_ID)+" Parcela: "+P14->P14_PARCPA+" Meio: "+P14->P14_MEIO+ CRLF
	Else
		P14->(DbGoTo((_trbP14)->RECP14))
		If !P14->(Eof())
			//Se já foi realizado a baixa e o arquivo é o mesmo, não altera o conteúdo do campo P14_PROCES
			If P14->P14_STATUS == 'B' .and. Alltrim(P14->P14_NOMEAR) == Alltrim(_cNomeArq)
				cTextoErro += "GRO06A05 - Registro já foi baixado na tabela P14. Data Emissão: "+DTOC(P14->P14_EMISSA)+" - ID: "+Alltrim(P14->P14_ID)+" Parcela: "+P14->P14_PARCPA+" Meio: "+P14->P14_MEIO+ CRLF
			Else
				Reclock("P14",.F.)
				P14->P14_PROCES := 'N' //N=Não processar
				P14->(MsUnlock())
				cTextoErro += "GRO06A05 - Registro atualizado na tabela P14. Data Emissão: "+DTOC(P14->P14_EMISSA)+" - ID: "+Alltrim(P14->P14_ID)+" Parcela: "+P14->P14_PARCPA+" Meio: "+P14->P14_MEIO+ CRLF
			Endif
		Endif
	Endif

	//Fechando a area temporaria
	(_trbP14)->(DbCloseArea())

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GRAVAP15
Função para gravação ou atualização de registros na tabela P15 (Conciliação Detalhada).
A função realiza uma busca pela chave P15_NUMOPE. Caso o registro já exista, os valores
de VLTOT e VLAJUS são acumulados aos valores atuais. Caso contrário, um novo registro é inserido.

@param   _cIdLoja,  Character, ID da Loja/Estabelecimento (P15_IDLOJA)
@param   _dTrans,   Date,      Data da Transação (P15_DTRANS)
@param   _cBandei,  Character, Código da Bandeira (P15_BANDEI)
@param   _cNumOper, Character, Número da Operação/NSU - Chave de busca (P15_NUMOPE)
@param   _nVlTot,   Numeric,   Valor Total a ser somado/gravado (P15_VLTOT)
@param   _nVlAjus,  Numeric,   Valor de Ajuste a ser somado/gravado (P15_VLAJUS)

@type    function
@author  Wanderley M Silva
@since   25/03/2026
@version 1.0
/*/
//-----------------------------------------------------------------------------
User Function GRAVAP15(_cIdLoja, _dTrans, _cBandei, _cNumOper, _nVlTot, _nVlAjus)

    Local _trbP15   := ""
    
    // Garantir valores padrão para evitar erros de tipo
    Default _cIdLoja  := ""
    Default _dTrans   := dDataBase
    Default _cBandei  := ""
    Default _cNumOper := ""
    Default _nVlTot   := 0
    Default _nVlAjus  := 0

    _trbP15 := GetNextAlias()

	_cBandei := Substr(_cBandei,1,TamSx3("P15_BANDEI")[1]) // corrigindo tamanho do campo que vem com 4 posições

    // Busca se o número da operação já existe para a filial corrente
    BEGINSQL ALIAS _trbP15
        SELECT R_E_C_N_O_ AS RECP15, P15_VLTOT, P15_VLAJUS
        FROM %table:P15% P15
        WHERE P15_FILIAL  = %xFilial:P15%
          AND P15_IDLOJA  = %exp:_cIdLoja%
		  AND P15_DTRANS  = %exp:_dTrans%
		  AND P15_BANDEI  = %exp:_cBandei%
		  AND P15_NUMOPE = %exp:_cNumOper%
          AND P15.%NotDel%
    ENDSQL

	//MemoWrite("C:\TEMP\"+FunName()+"-03-"+DTOS(Date())+"-"+StrTran(Time(),":")+".TXT",GetLastQuery()[2])
	
    If (_trbP15)->(Eof())
        // --- CASO NÃO ENCONTRE: INCLUSÃO ---
        Reclock("P15", .T.)
        P15->P15_FILIAL  := xFilial("P15")
        P15->P15_IDLOJA  := _cIdLoja
        P15->P15_DTRANS  := STOD(_dTrans)
        P15->P15_BANDEI  := _cBandei
        P15->P15_NUMOPE := _cNumOper
        P15->P15_VLTOT   := _nVlTot
        P15->P15_VLAJUS  := _nVlAjus
		P15->P15_PROCES  := "N"
        P15->(MsUnlock())	
		P15->(DbCommit())
		cTextoErro += "GRAVAP15 - Registro incluído na tabela P15. Data Transação: "+DTOC(P15->P15_DTRANS)+" - Num Opr: "+Alltrim(P15->P15_NUMOPE)+" Bandeira: "+P15->P15_BANDEI+ CRLF
    Else
        // --- CASO ENCONTRE: SOMA NOS VALORES EXISTENTES ---
        // Posiciona no registro encontrado via Recno
        P15->(DbGoTo((_trbP15)->RECP15))
        
        Reclock("P15", .F.)
        P15->P15_VLTOT   := P15->P15_VLTOT  + _nVlTot
        P15->P15_VLAJUS  := P15->P15_VLAJUS + _nVlAjus
        //P15->P15_DTRANS  := _dTrans 
        P15->(MsUnlock())
		P15->(DbCommit())
		cTextoErro += "GRAVAP15 - Registro atualizado na tabela P15. Data Transação: "+DTOC(P15->P15_DTRANS)+" - Num Opr: "+Alltrim(P15->P15_NUMOPE)+" Bandeira: "+P15->P15_BANDEI+ CRLF
    EndIf

    (_trbP15)->(DbCloseArea())

Return


