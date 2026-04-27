#Include "TOTVS.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE 'XMLXFUN.CH'
#INCLUDE "FWADAPTEREAI.CH"
#INCLUDE "TBICONN.CH"
#DEFINE _CEOL CHR(13)+CHR(10)   //final de linha

#DEFINE WMSA33211 "WMSA33211"
#DEFINE WMSA33216 "WMSA33216"
#DEFINE WMSA33225 "WMSA33225"



//#DEFINE CRLF chr(13) + chr(10)  //final de linha

/*/{Protheus.doc} zWmsMonitor

@author 	Reinaldo Rabelo
@since 		22/11/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/


User Function ZPCPJ004()
Local aParamBox := {}
Local aRet      := {}
Local _cOp      := Space(TamSX3("D4_OP")[1])

If MsgYesNo( "Processa o Estorno da OP do Backflush " + CRLF + CRLF + " - (Sim) Estorna OP Especifica" + CRLF +" - (Nao) Estorna OP sem Custo  " )
				
	aAdd(aParamBox,	{1, "Ord.Producao:" , _cOp ,"@!",""	,"SC2"	,""	 , 090, .F.}) // Tipo caractere
	If ParamBox(aParamBox,"Informe a OP que deseja Estornar.", @aRet )
		_cOp := aRet[01]
		Processa({|| U_zOpEstono(_cOp) } , "Realizando Estorno de OP com Custo Zerado , aguarde..." )
	Else
		MsgInfo( "Cancelado pelo Usuario" , "ATENCAO")
	EndIf

ElseIf MsgYesNo( "Sera Estornada OP's com Custo Zerado  " + CRLF + CRLF + " - Deseja Continuar?" + CRLF + "..." )

	Processa({|| U_zOpEstono()}	,"Realizando Estorno de OP com Custo Zerado  , aguarde...")

Else

	MsgInfo( "Cancelado pelo Usuario" , "ATENCAO")

EndIf	

Return		



User Function zOpEstono(_cOp)

Local nOpc          := 5 // estorno
Local cOP           := ""
Local aCabec        := {}
Local cAliasSH6     := GetNextAlias()
Local cData         :=  MVUlmes() 
Private lMsErroAuto := .F.
Private lMsHelpAuto := .T.
Private lAutomato   := .T.

Default _cOp := ""

DBSelectArea("SH6")
SH6->(DBSetOrder(1))//H6_FILIAL, H6_PRODUTO, H6_OP, H6_OPERAC, H6_LOTECTL, H6_NUMLOTE, R_E_C_N_O_, D_E_L_E_T_
SH6->(DbClearFilter())
cOp := _cOp

IF fGetSH6(cAliasSH6,cOP)
	DBSelectArea(cAliasSH6)
	
	DBSelectArea("SH6")
	
	if !empty(cOp) 
		cFilter := " SH6->H6_FILIAL == '" + xFilial("SH6") + "' .AND. SH6->H6_OP == '" + (cAliasSH6)->H6_OP + "' .AND. SH6->H6_DTAPONT >'" +  DtoS(cData) + "'"
		SH6->(DbSetFilter({|| SH6->H6_FILIAL == xFilial("SH6") .AND. SH6->H6_OP == (cAliasSH6)->H6_OP .AND. SH6->H6_DTAPONT > cData },cFilter ))
    endif
	
	SH6->(DbGoTop())
   	SH6->(DbGoTo((cAliasSH6)->RECNO ))

	While !(cAliasSH6)->(Eof())
	
		cOp := SH6->H6_OP
		aCabec := { {"H6_OP"     , SH6->H6_OP      , NIL},;
					{"H6_PRODUTO", SH6->H6_PRODUTO , NIL},;
					{"H6_OPERAC" , SH6->H6_OPERAC  , NIL},;
					{"H6_RECURSO", SH6->H6_RECURSO , NIL},;
					{"H6_DTAPONT", SH6->H6_DTAPONT , NIL},;
					{"H6_DATAINI", SH6->H6_DATAINI , NIL},;
					{"H6_HORAINI", SH6->H6_HORAINI , NIL},;
					{"H6_DATAFIN", SH6->H6_DATAFIN , NIL},;
					{"H6_HORAFIN", SH6->H6_HORAFIN , NIL},;
					{"H6_PT"     , SH6->H6_PT      , NIL},;
					{"H6_LOCAL"  , SH6->H6_LOCAL   , NIL},;
					{"H6_LOTECTL", SH6->H6_LOTECTL , NIL},;
					{"H6_QTDPROD", SH6->H6_QTDPROD , NIL},;
					{"AUTRECNO"  , SH6->(Recno())  , Nil}}

		Begin Transaction
		
			MsExecAuto({|x, y| MATA681(x, y)}, aCabec, nOpc)

			If lMsErroAuto

				If (!IsBlind())
					MostraErro()
				Else // EM ESTADO DE JOB
					cError := MostraErro("/temp", "error.log") // ARMAZENA A MENSAGEM DE ERRO
					conout(cError)
				ENDIF
				DisarmTransaction()	

			Else

				if !fSetSZZ((cAliasSH6)->D3_NUMSEQ)
					DisarmTransaction()	
				else
					DbSelectArea("D12")
					D12->(DbSetOrder(1))
					D12->(dBGotop())
					U_ProcEstorno('2',cOP)
				EndIf

			EndIf
			(cAliasSH6)->(DbSkip())
		End Transaction
	EndDo
Endif

If !empty(cOp) 
	cFilter := " SH6->H6_FILIAL == '" + xFilial("SH6") + "' "
	SH6->(DbSetFilter({|| SH6->H6_FILIAL == xFilial("SH6") },cFilter ))
	SH6->(DbGoTop())
Endif

Return
/*
----------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------
*/
Static Function fGetSH6(cAliasSH6,cOP)
Local lRet        := .T.
Local cQuery      := ""
Local cDtFecha    := DtoS(MVUlmes()) //SuperGetMV('MV_ULMES'))

Default cAliasSH6 := GetNextAlias()
Default cOP       := " "

If Select(cAliasSH6) > 0
	DbSelectArea(cAliasSH6)
	(cAliasSH6)->(DbCloseArea())
EndIf

cQuery := " SELECT " 
cQuery += "    H6.H6_OP     ,"
cQuery += "    H6.H6_PRODUTO , "
cQuery += "    H6.H6_OPERAC  , "
cQuery += "    H6.H6_RECURSO , "
cQuery += "    H6.H6_DTAPONT , "
cQuery += "    H6.H6_DATAINI , "
cQuery += "    H6.H6_HORAINI , "
cQuery += "    H6.H6_DATAFIN , "
cQuery += "    H6.H6_HORAFIN , "
cQuery += "    H6.H6_PT      , "
cQuery += "    H6.H6_LOCAL   , "
cQuery += "    H6.H6_LOTECTL , "
cQuery += "    H6.H6_QTDPROD , "
cQuery += "    H6.R_E_C_N_O_ as Recno,  "
cQuery += "    D3.D3_NUMSEQ "
cQuery += " FROM " + RetSqlName("SD3") + " D3 "
cQuery += "    INNER JOIN " + RetSqlName("SH6") + " H6 "
cQuery += "        	ON  H6.H6_FILIAL  = '" + FwxFilial("SH6") + "' "
cQuery += "        	AND H6.H6_IDENT   = D3.D3_IDENT "

IF !Empty(cOP)
	cQuery += " 		AND H6.H6_OP     = '" + cOP + "' "
Endif

cQuery += "       	AND H6.H6_PRODUTO = D3.D3_COD "
cQuery += "        	AND H6.D_E_L_E_T_ = ' ' "
cQuery += " WHERE  D3.D_E_L_E_T_ = ' ' "
cQuery += "    AND D3.D3_FILIAL  = '" + FwxFilial("SH6") + "' "
cQuery += "    AND D3.D3_ESTORNO <> 'S' "
cQuery += "    AND D3.D3_COD     <> 'MANUTENCAO' "
cQuery += "    AND D3.D3_CF      = 'PR0' "
cQuery += "    AND D3.D3_EMISSAO > '" + cDtFecha + "'  "

IF Empty(cOP)
	cQuery += "    AND D3.D3_CUSTO1  <= 0 "
EndIF

cQuery += " ORDER BY D3.R_E_C_N_O_ "

DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasSH6, .T., .T. )

If (cAliasSH6)->(EOF())
	lRet := .F.
Else
	lRet := .T.
EndIf

Return lRet

/*
----------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------
*/

Static Function fSetSZZ(_cSeqSD3)

Local cUpdate := " "
Local lRet    := .T.

cUpdate += " UPDATE " + RetSqlName("SZZ") + " ZZ "
cUpdate += "	SET ZZ.ZZ_STATUS  = ' ', "
cUpdate += "		ZZ.ZZ_USUAPON = ' ', "
cUpdate += "		ZZ.ZZ_DTAPONT = ' ', "
cUpdate += "		ZZ.ZZ_HRAPONT = ' ', "
cUpdate += "		ZZ.ZZ_NSEQD3  = ' '  "
cUpdate += "	WHERE "
cUpdate += "			ZZ.ZZ_FILIAL = '" + FwxFilial() + "' "
cUpdate += "		AND ZZ.ZZ_NSEQD3 = '" + _cSeqSD3    + "' "
cUpdate += "		AND ZZ.D_E_L_E_T_ = ' ' "

_nStatus := TcSqlExec(cUpdate)

if _nStatus < 0 
	conout("TCSQLError() " + TCSQLError())
	lRet := .F.
endif

Return lRet


/*
----------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------
*/

User Function ProcEstorno(cAcao,cOP)
Local oOrdSerRev := Nil
Local oOrdSerDel := Nil
Local oOrdSerExe := Nil
Local oRegraConv := Nil
Local aAreaAnt   := GetArea()
Local _cAlias    := GetNextAlias()
Local aAreaD12   := D12->(GetArea())
Local aAreaDCF   := DCF->(GetArea())
Local cMensagem  := ""
Local cAliasNew  := ""
Local cQuery     := ""
Local cDoctos    := ""
Local nX         := 0
Local aDoctos    := {}
Local aRecNo     := {} 
Local lRet       := .T.
//Local nPar16     := mv_par16

Default cAcao    := '2'

	if Select(_cAlias) >0 
		DbSelectArea(_cAlias)
		(_cAlias)->(DbCloseArea())
	EndIf 
	
 	BeginSql Alias _cAlias //Define o nome do alias tempor?rio 
	
		SELECT ISNULL( D12.R_E_C_N_O_, 0)  AS  NREGD12 
		FROM %Table:SZI% SZI
		INNER JOIN %Table:D12% D12
			ON  D12.D12_FILIAL = %xFilial:D12%
			AND D12.D12_DOC    = SZI.ZI_DOCEMPR
			AND D12.D12_NUMSEQ = SZI.ZI_SEQD3E
			AND D12.D12_PRODUT = SZI.ZI_CODPRD
			AND D12.D12_SERVIC = '205'
			AND D12.D12_STATUS IN ('1','2','3','4') //--0=Estornada;1=Executada;2=Interrompida;3=Em Execução;4=A Executar
			AND D12.%notDel%
		INNER JOIN %Table:DCF% DCF 
			ON  DCF.DCF_FILIAL =  %xFilial:DCF%
			AND DCF.DCF_CODPRO = SZI.ZI_CODPRD
			AND DCF.DCF_NUMSEQ = SZI.ZI_SEQD3E
			AND DCF.DCF_DOCTO  = SZI.ZI_DOCEMPR
			AND DCF.%notDel% 
		WHERE 	SZI.ZI_FILIAL = %xFilial:SZI%
			AND SZI.ZI_OPEMPR = %Exp:cOP% //'64646701001'--'64646101001'--'64392701001'
			AND SZI.%notDel% 
		ORDER BY SZI.ZI_OPEMPR, SZI.ZI_DOCEMPR DESC , SZI.ZI_CODPRD, SZI.ZI_SEQD3E, SZI.ZI_DOCPGEM, SZI.ZI_SEQD3P
	EndSql
	
	if (_cAlias)->(Eof()) .or. (_cAlias)->NREGD12 == 0
		Return
	endif
	
	If Empty(oMovimento) .And. lAutomato //execucao via ta
		oMovimento := WMSBCCMovimentoServico():New()
	EndIf
	D12->(DbGoto((_cAlias)->NREGD12))
	If !oMovimento:GoToD12(D12->(Recno()))
		WmsMessage('Movimenta??o nao encontrada para estorno'+CRLF+'Pode ter sido excluida por outro processo',WMSA33216,1) // "Movimenta??o n?o encontrada para estorno."##"Pode ter sido exclu?da por outro processo."
		lRet := .F.
	else
		aadd(aRecNo,D12->(Recno()))
	EndIf
	
	If lRet .And. oMovimento:GetStatus() == '0'
		WmsMessage('Movimentacao ja estornada por outro processo."',WMSA33216,1) // "Movimenta??o j? estornada por outro processo."
		lRet := .F.
	EndIf
	
	If lRet
		
		If cAcao == '2'
			
			cMensagem := 'Estornar o servico do documento selecionado?'+CRLF // 
			cMensagem += 'Serico'+": "+oMovimento:oMovServic:GetServico()+" - "+AllTrim(oMovimento:oMovServic:GetDesServ())+CRLF
			cMensagem += 'Documento'+AllTrim(oMovimento:oOrdServ:GetDocto())+Iif(oMovimento:oOrdServ:GetOrigem() <> "SC9",Iif(!Empty(oMovimento:oOrdServ:GetSerie())," / "+oMovimento:oOrdServ:GetSerie(),""),"")
			
			If __lAutoma .OR. WmsQuestion(cMensagem)
			
				cAliasNew := GetNextAlias()
			
				cQuery := "SELECT DISTINCT DCF2.R_E_C_N_O_ RECNODCF,"
				cQuery +=                " DCF2.DCF_DOCTO,"
				cQuery += Iif(oMovimento:oOrdServ:GetOrigem()=="SC9","'"+Space(TamSx3("DCF_SERIE")[1])+"' DCF_SERIE,","DCF2.DCF_SERIE,")
				cQuery +=                " DCF2.DCF_CLIFOR,"
				cQuery +=                " DCF2.DCF_LOJA,"
				cQuery +=                " DCF2.DCF_ID"
				cQuery += " FROM " + RetSqlName('DCR') + " DCR1, "
				cQuery +=  		RetSqlName('DCF') + " DCF1, "
				cQuery +=  		RetSqlName('DCF') + " DCF2 "
				cQuery += " WHERE DCR1.DCR_FILIAL = '" + xFilial("DCR") + "'"
				cQuery += " 	AND DCR1.DCR_IDMOV  = '" + oMovimento:GetIdMovto() + "'"
				cQuery += " 	AND DCR1.DCR_IDOPER = '" + oMovimento:GetIdOpera() + "'"
				cQuery += " 	AND DCR1.DCR_IDORI  = '" + oMovimento:oOrdServ:GetIdDCF() + "'"
				cQuery += " 	AND DCR1.D_E_L_E_T_ = ' '"
				cQuery += " 	AND DCF1.DCF_FILIAL = '" + xFilial("DCF") + "'"
				cQuery += " 	AND DCF1.DCF_ID = DCR1.DCR_IDDCF"
				cQuery += " 	AND DCF1.DCF_STSERV IN ('2','3')"
				cQuery += " 	AND DCF1.D_E_L_E_T_ = ' '"
				cQuery += " 	AND DCF2.DCF_FILIAL = '" + xFilial("DCF") + "'"
				cQuery += " 	AND DCF2.DCF_SERVIC = DCF1.DCF_SERVIC"
				cQuery += " 	AND DCF2.DCF_SEQUEN = DCR1.DCR_SEQUEN"
				cQuery += " 	AND DCF2.DCF_STSERV IN ('2','3')"
				If WmsCarga(oMovimento:oOrdServ:GetCarga())
					cQuery += " AND DCF2.DCF_CARGA = DCF1.DCF_CARGA"
				Else
					cQuery += " AND DCF2.DCF_DOCTO = DCF1.DCF_DOCTO"
					If oMovimento:oOrdServ:GetOrigem() != "SC9"
						cQuery += " AND DCF2.DCF_SERIE = DCF1.DCF_SERIE"
					EndIf
					cQuery += " AND DCF2.DCF_CLIFOR = DCF1.DCF_CLIFOR"
					cQuery += " AND DCF2.DCF_LOJA   = DCF1.DCF_LOJA"
				EndIf
				cQuery +=   " AND DCF2.D_E_L_E_T_ = ' '"
			Else
				lRet := .F.
			EndIf
		Else
			lRet := .F. // A??o n?o prevista
		EndIf

	EndIf
	
	If lRet
		//***********************************************//
		//*** VALIDA??O DE AGLUTINA??O NOS MOVIMENTOS ***//
		//***********************************************//
		cAliasNew := GetNextAlias()
		DbUseArea(.T.,'TOPCONN',TCGENQRY(,,cQuery),cAliasNew,.F.,.T.)

		If (cAliasNew)->( Eof() )
			WmsMessage('O Estorno nao sera realizado pois o sistema nao encontrou a execucao de servicos',WMSA33211,1) // . // Ok
			lRet := .F.
		Else

			cDoctos  := 'sera necessario estornar os seguintes' // Servi?o/Documento aglutinado, ser? necessario estornar os seguintes
			cDoctos  += CRLF+Trim(RetTitle('DCF_DOCTO'))+" - "+Trim(RetTitle('DCF_SERIE'))+" - "+Trim(RetTitle('DCF_CLIFOR'))+" - "+Trim(RetTitle('DCF_LOJA'))+':'

			While (cAliasNew)->(!Eof())

				If (aScan(aDoctos , {|x| x[1]+x[2]+x[3]+x[4]==(cAliasNew)->DCF_DOCTO+(cAliasNew)->DCF_SERIE+(cAliasNew)->DCF_CLIFOR+(cAliasNew)->DCF_LOJA})) == 0
				
					aAdd(aDoctos,{(cAliasNew)->DCF_DOCTO,(cAliasNew)->DCF_SERIE,(cAliasNew)->DCF_CLIFOR,(cAliasNew)->DCF_LOJA})
					cDoctos += CRLF+(cAliasNew)->DCF_DOCTO+" - "+(cAliasNew)->DCF_SERIE+" - "+(cAliasNew)->DCF_CLIFOR+" - "+(cAliasNew)->DCF_LOJA
				
				EndIf

				(cAliasNew)->( DbSkip() )
			EndDo

			If Len(aDoctos) > 1 .And. !__lAutoma
				If !WmsQuestion(cDoctos)
					lRet := .F.
				EndIf
			EndIf

		EndIf

	EndIf

	If lRet
		//************************************************//
		//*** ESTORNO DAS ORDENS DE SERVI?O PRINCIPAIS ***//
		//************************************************//
		
		// Cria??o das tabelas tempor?rias para valida??o do unitizador
		WMSCTPENDU()
		
		// Posiciona no primeiro registro selecionado
		(cAliasNew)->( DbGoTop() )
		Begin Transaction
			
			oOrdSerRev := WMSDTCOrdemServicoReverse():New()
			
			While lRet .And. (cAliasNew)->(!Eof())
			
				oOrdSerRev:GoToDCF((cAliasNew)->RECNODCF)
				// Verifica se ordem de servi?o pode ser estornada
				oOrdSerRev:SetEstSerA(.T.)//mv_par17 == 1) // Indica se as O.S originadas da O.S estorna devem ser estornadas automaticamente
			
				If (lRet := oOrdSerRev:CanReverse())
					If !(lRet := oOrdSerRev:ReverseDCF())
						Disarmtransaction()
					EndIf
				Else
					Disarmtransaction()
				EndIf
				(cAliasNew)->(dbSkip())
			
			EndDo
		
			(cAliasNew)->( dbCloseArea() )
		
		End Transaction

		//*************************************************//
		//*** EXCLUS?O DAS ORDENS DE SERVI?O AUXILIARES ***//
		//*************************************************//
		// Verifica se h? ordens de servi?o  de reabastecimento originados
		// das ordem de servi?o estornadas para efetuar o estorno.
		If lRet .And. Len(oOrdSerRev:aOrdReab) > 0
		
			oOrdSerDel := WMSDTCOrdemServicoDelete():New()
		
			For nX := 1 To Len(oOrdSerRev:aOrdReab)
		
				Begin Transaction
					oOrdSerDel:SetIdDCF(oOrdSerRev:aOrdReab[nX])
					If oOrdSerDel:LoadData()
						// Somente os servi?os que n?o forem transferencia de devolu??o
						// Se for reabastecimento com origem preenchida, ? executado
						// autom?tico independente da configura??o do servi?o utilizado.
						oOrdSerDel:oServico:SetTpExec("2")
						If oOrdSerDel:CanDelete()
							oOrdSerDel:DeleteDCF()
						Else
							oOrdSerDel:SetIdOrig("")
							oOrdSerDel:UpdateDCF()
							AAdd(oOrdSerRev:aWmsAviso, WmsFmtMsg('STR0127',{{"[VAR01]",oOrdSerDel:GetDocto()+Iif(!Empty(oOrdSerDel:GetSerie()),"/"+AllTrim(oOrdSerDel:GetSerie()),'')},{"[VAR02]",oOrdSerDel:oProdLote:GetProduto()}}) + CRLF +oOrdSerDel:GetErro()) // SIGAWMS - OS [VAR01] - Produto: [VAR02]
						EndIf
					EndIf
				End Transaction
		
			Next nX
		
		EndIf

		//***************************************************//
		//*** EXECU??O DAS ORDENS DE SERVI?O DE DEVOLU??O ***//
		//***************************************************//
		// Verifica as Ordens de servico geradas para execu??o automatica
		If lRet .And. Len(oOrdSerRev:aLibDCF) > 0
			
			oOrdSerExe := WMSDTCOrdemServicoExecute():New()
			oRegraConv := WMSBCCRegraConvocacao():New()
			
			For nX := 1 To Len(oOrdSerRev:aLibDCF)
			
				oOrdSerExe:SetIdDCF(oOrdSerRev:aLibDCF[nX])
				If oOrdSerExe:LoadData()
					oOrdSerExe:SetArrLib(oRegraConv:GetArrLib())
					oOrdSerExe:ExecuteDCF()
				EndIf
			
			Next nX
			
			If !Empty(oRegraConv:GetArrLib())
				oRegraConv:LawExecute()
			EndIf
			
			// Copiando as mensagens de aviso da execu??o para o array do objeto atual
			If !Empty(oOrdSerExe:aWmsAviso)
				AEval(oOrdSerExe:aWmsAviso, {|x| AAdd(oOrdSerRev:aWmsAviso,x)})
			EndIf

		EndIf
		// Aviso
		oOrdSerRev:ShowWarnig()
		// Ponto de Entrada DL150AEX - Apos Execucao/Estorno O.S.WMS.
		If ExistBlock("WM330AEX")
			ExecBlock("WM330AEX", .F., .F., {cAcao})
		EndIf
		
		// Exclus?o das tabelas tempor?rias
		WMSDTPENDU()
	EndIf

	if lRet
		Finalizar(aRecNo)
	endIf 
	//IF !__lAutoma
	//	TeclaAtalho(.T.)  // Reativa teclas de atalho		
	//	oBrowse:Refresh() // For?a Refresh
	//EndIf	
	RestArea(aAreaDCF)
	RestArea(aAreaD12)
	RestArea(aAreaAnt)

Return ( Nil ) 

/*
----------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------
*/

Static Function Finalizar(aRecNo)
Local aAreaAnt  := GetArea()
Local aAreaD12  := D12->(GetArea())
Local nRecno 	:= D12->(Recno())
Local cQuery    := ""
Local cAliasD12 := ""
//Local cMensagem := ""
Local lRet      := .T.
Local aAreaAnt2 := {}
Local cAcao     := '3'	
Local nX        := 1
	
	//Grava op??es selecionadas
	WmsOpc332("4")
	WmsAcao332(cAcao)
	TeclaAtalho(.F.) // Desativa teclas de atalho
	
	For nX := 1 to Len(aRecNo)
	
		If oMovimento:GoToD12(aRecNo[nX])
			// Monta Query
			cQuery := MontaQuery(cAcao)
			cAliasD12 := GetNextAlias()
			dbUseArea(.T.,'TOPCONN',TCGENQRY(,,cQuery),cAliasD12,.F.,.T.)
	
			If (cAliasD12)->(Eof())
	
				lRet := .F.
				WmsMessage(' Carga/Documento n?o possui atividades a serem finalizadas!',WMSA33225) // Carga/Documento n?o possui atividades a serem finalizadas!
		
			EndIf
	
			(cAliasD12)->(dbCloseArea())
	
		EndIf
		
		If lRet
	
			aAreaAnt2 := GetArea()
			Processa( {|| ProcRegua(0), FWExecView("Finalizar","WMSA332A", MODEL_OPERATION_UPDATE ,, { || .T. } ,, ) } , "Atividade  Carga/Doc", 'Carregando tela de confirma??o...', .F.) //Finalizar //Atividade //Tarefa // Carga/Doc //Carregando tela de confirma??o
			RestArea(aAreaAnt2)
	
		EndIf
		
		IF Existblock("WM332FIN")
			Execblock("WM332FIN",.F.,.F.,{nRecno})
		EndIf	
		
		oMovimento:oOrdServ:aWmsAviso := aMensagem
		aMensagem    := {}
		// Exibe as mensages de erro nas movimenta??es
		// Aviso
		oMovimento:oOrdServ:ShowWarnig()

		//TeclaAtalho(.T.)  // Reativa teclas de atalho
		//oBrowse:Refresh() // For?a Refresh
	Next Nx
	
	RestArea(aAreaD12)
	RestArea(aAreaAnt)
	
Return (Nil)

/*
----------------------------------------------------------------------------------------------

----------------------------------------------------------------------------------------------
*/

Static Function MontaQuery(cAcao)
Local cQuery := ""
Local cOpc   := WmsOpc332()
	
	cQuery := "SELECT D12.R_E_C_N_O_ D12RECNO"
	cQuery +=  " FROM "+RetSqlName('D12')+" D12"
	cQuery += " WHERE D12.D12_FILIAL = '"+xFilial("D12")+"'"
	cQuery +=   " AND D12.D12_SERVIC = '"+oMovimento:oMovServic:GetServico()+"'"
	// Avalia Status //0=Estornada;1=Executada;2=Interrompida;3=Em Execução;4=A Executar
	If cOpc == "1"
		cQuery +=   " AND D12.D12_STATUS IN ('3','4')"
	ElseIf cOpc == "2"
		cQuery +=   " AND D12.D12_STATUS IN ('2','3')"
	ElseIf cOpc == "4"
		cQuery +=   " AND D12.D12_STATUS IN ('2','3','4')"
	EndIf
	If cAcao == "2"
		cQuery += " AND D12.D12_TAREFA = '" + oMovimento:oMovServic:GetTarefa()  + "'"
		cQuery += " AND D12.D12_ORDTAR = '" + oMovimento:oMovServic:GetOrdem()   + "'"
		cQuery += " AND D12.D12_PRODUT = '" + oMovimento:oMovPrdLot:GetProduto() + "'"
		cQuery += " AND D12.D12_IDDCF  = '" + oMovimento:oOrdServ:GetIdDCF()     + "'"
	EndIf
	If !Empty(oMovimento:GetMapSep())
		cQuery += " AND D12.D12_MAPSEP = '" + oMovimento:GetMapSep() + "'"
	ElseIf !Empty(oMovimento:oOrdServ:GetCarga())
		cQuery += " AND D12.D12_CARGA = '"+oMovimento:oOrdServ:GetCarga()+"'"
	Else
		cQuery += " AND D12.D12_DOC = '"+oMovimento:oOrdServ:GetDocto()+"'"
		If oMovimento:oOrdServ:GetOrigem() <> "SC9"
			cQuery += " AND D12.D12_SERIE = '"+oMovimento:oOrdServ:GetSerie()+"'"
		EndIf
		cQuery += " AND D12.D12_CLIFOR = '"+oMovimento:oOrdServ:GetCliFor()+"'"
		cQuery += " AND D12.D12_LOJA = '"+oMovimento:oOrdServ:GetLoja()+"'"
	EndIf
	cQuery += " AND D12.D_E_L_E_T_ = ' '"
	cQuery := ChangeQuery(cQuery)

Return cQuery
