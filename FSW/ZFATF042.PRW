#INCLUDE "TOTVS.CH"
#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE 'parmtype.ch'

/*/{Protheus.doc} U_ZFATF042
@param  	
@author 	Roberto Marques
@version  	P12.1.23
@since  	07/01/25
@           Documento de Entrada
@return  	Retorna TES INTELIGENTE QUE PERCENTE AO PRODUTO AUTOMATICAMENTE
@obs       
@project    CAOA - BACKOFFICE
@history    usado como gatilho no acols do D1_COD
/*/
User Function ZFATF042()
	Local _aArea      := GetArea()
	Local cResult     := ""
	Local _nPoCodP    := Ascan(aHeader,{|x| Alltrim(x[2]) == 'D1_COD' })
	Local _nTipo      := Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_OPER'})
	Local _nTES       := aScan(aHeader,{|x| AllTrim(x[2]) == 'D1_TES'})

	cResult := U_fsTesInt(1,acols[n][_nTipo],cA100For,cLoja,If(cTipo$"DB","C","F"),acols[n][_nPoCodP],"D1_TES",,cUfOrig,,"SD1")

	If EmptY(cResult)
		cResult := SPACE(TamSX3("D1_TES")[1])
	EndIf

	acols[n][_nTES] := cResult
	M->D1_TES := cResult

	//Tratativa de melhoria no valid da SX3 para codigo fiscal
	//Chamado 000198 - Ronaldo Dantas(TOTVS) - 12/09/2025
	If !Empty(cResult)
		MaAvalTes("E",acols[n][_nTES])
		MaFisRef("IT_TES","MT100",acols[n][_nTES])
	EndIF

	RestArea(_aArea)

Return(cResult)



/*/{Protheus.doc} (ExpN1,ExcC1,ExpC2,ExpC3,ExpC4,ExpC5,ExpC6,ExpC7,ExpC8)
@param 	ExpN1 = Documento de 1-Entrada / 2-Saida                     
		ExpC1 = Tipo de Operacao Tabela "DF" do SX5                  
		ExpC2 = Codigo do Cliente ou Fornecedor                     
		ExpC3 = Codigo da Loja do Cli/Forn                          
		ExpC4 = Tipo Cliente / Fornecedor                           
		ExpC5 = Codigo do produto	                                
		ExpC6 = Campo que contem a TES                              
		ExpC7 = Tipo Cliente (F=Cons.Final;L=Prod.Rural;R=Revendedor;S=Solidario;X=Exportacao/Importacao)   
		ExpC8 = Estado de Origem do documento                        
@author 	Wanderley Silva
@version  	P12.1.23
@since  	19/02/2025
@           Calcula Tes Inteligente
@return  	Retorna TES INTELIGENTE QUE PERCENTE AO PRODUTO AUTOMATICAMENTE PARA COTACAO
@obs       
@project    CAOA - BACKOFFICE
@see MATA089
@history 08/09/2025;Wanderley M Silva;Chamado 000169 - Ajuste para quando nao encontrar a TES Customizada, deixar o resultado em Branco.
/*/
User Function fsTesInt(nEntSai,cTpOper,cClieFor,cLoja,cTipoCF,cProduto,cCampo,cTipoCli,cEstOrig,cOrigem,cTabWork,oModel)
	Local aArea		:= GetArea()
	Local aAreaSA1	:= SA1->(GetArea())
	Local aAreaSA2	:= SA2->(GetArea())
	Local aAreaSB1	:= SB1->(GetArea())
	Local aTes		:= {}
	Local cTesRet	:= "   "
	Local cGrupo	:= ""
	Local cGruProd	:= ""
	Local cQuery	:= ""
	Local cQuery1	:= ""
	Local cNCM		:= ""
	Local cEstado	:= ""
	Local cAliasSFM	:= "SFM"
	Local cTabela	:= cTabWork
	Local lQuery	:= .F.
	Local nFM_POSIPI:= SFM->(FieldPos("FM_POSIPI"))
	Local nFM_EST	:= SFM->(FieldPos("FM_EST"))
	Local nFM_MSBLQL:= SFM->(FieldPos("FM_MSBLQL"))
	Local nFM_TIPOMO:= SFM->(FieldPos("FM_TIPOMOV"))
	Local _nCC        := 0
	Local _nMovEst    := 0 //MIT031/ID237 - posicao do campo XMOVEST no acols (SD1/SC7)
	Local _cMovEst    := '' //MIT031/ID237 - valor do campo Movimenta Estoque (S/N)
	Local _nDesatv    := 0 //MIT031/ID237 - posicao do campo XDESATV no acols (SD1/SC7)
	Local _cDesatv    := '' //MIT031/ID237 - Gera controle unitário (S/N)
	Local _cTpSC      := '' //MIT031/ID244 - Classificacao do item (C7_XTPSC / CNB_XTPSC / CNE_XTPSC)
	Local _cOI        := '' //MIT031/ID244 - Ordem Interna = Item Contabil do item
	Local nFM_XTPSC   := SFM->(FieldPos("FM_XTPSC")) //MIT031/ID244 - classificacao como criterio da regra
	Local _nPos       := 0
	Local _cFilCtr    := ''
	Local cAlias	:= ""	//Tabela a ser utiliza para informacoes do produto
	Local c_GRTRIB	:= ""	//SBI->BI_GRTRIB	/	SB1->B1_GRTRIB
	Local c_POSIPI	:= ""	//SBI->BI_POSIPI	/	SB1->B1_POSIPI
	Local c_TS		:= ""
	Local c_TE		:= ""
	Local cSb1Sbz	:= SuperGetMV("MV_ARQPROD",.F.,"SB1")
	Local lArqProp	:= SuperGetMV("MV_ARQPROP",.F.,.F.)
	Local bCond		:= {||.T.}
	Local bCondAux	:= {||.T.}
	Local lAddTes	:= .F.
	Local bSort		:= {||}
	Local bAddTes	:= {||.T.}
	Local bAtTes	:= {||.T.}
	Local bIFWhile	:= {||.T.}
	Local aRet		:= {}
	Local lRet		:= .T.
	Local cTesSaiB1	:= ""
	Local cTesEntB1	:= ""
	Local lGrade	:= MaGrade()
	Local nFM_GRPTI	:= SFM->(ColumnPos("FM_GRPTI"))
	Local nFM_TPCLI	:= IIF(cPaisLoc == "BRA",SFM->(ColumnPos("FM_TIPOCLI")),0)
	Local nB1_GRPTI	:= IIF(cPaisLoc == "BRA",SB1->(ColumnPos("B1_GRPTI")),0)
	Local nFM_GRPCST:= SFM->(ColumnPos("FM_GRPCST"))
	Local nB1_GRPCST:= IIF(cPaisLoc == "BRA",SB1->(ColumnPos("B1_GRPCST")),0)
	Local cGrpcst	:= ""
	Local c_GRPCST 	:= ""
	Local c_GRPTI	:= ""
	Local cGrpTi	:= ""
	Local _cTpProc	:= "X"
	Local lTipPed	:= Type("M->C5_TIPO") <> "U"
	Local aCndTesInt	:= {} //Array com informações da condição do Tes inTeligente.
	Local nQtdeEnq	:= 0
	Local cPrOrdClie	:= "{1,2,3,4,5,6,7,8,9,10,11,12}"
	Local cPrOrdForn	:= "{1,2,3,4,5,6,7,8,9,10}"
	Local cOrdClie	:= GetNewPar("MV_OTICLI",cPrOrdClie) //Ordem dos campos da SFM Cliente
	Local cOrdForn	:= GetNewPar("MV_OTIFOR",cPrOrdForn) //Ordem dos campos da SFM Fornecedor
	Local aOrdSFM	:= {}
	Local nCont		:= 0
	Local cLogTes	:= ""
	Local nQtdEmp	:= 0
	Local nPosQtdEnq	:= 0
	Local lFmId			:= SFM->(FieldPos("FM_ID")) > 0
	Local cIdFM		:= ''
	Local cRecno	:= ''
	Local cQryFF	As Character //Chamado 198
	Local cQry		As Character //Chamado 198
	Local nFM_ORIGEM:= SFM->(FieldPos("FM_ORIGEM"))
	Local lOrigLote := FindFunction("OrigemLote") .And. SuperGetMV("MV_ORILOTE",.F.,.F.)
	Local oStatement
	Local aSetParam  := {}
	Local nJ         := 0
	Local nI         := 0
    Local oModelcnb
	Local oModelcne  

	DEFAULT cTpOper  := &(ReadVar())
	DEFAULT cClieFor := ""
	DEFAULT cProduto := ""
	DEFAULT nEntSai  := 0
	DEFAULT cTipoCF  := "C"
	DEFAULT cCampo   := ""
	DEFAULT cTipoCli := Iif(Type("M->C5_TIPOCLI")<>"U",M->C5_TIPOCLI,"")
	DEFAULT cEstOrig := ""
	DEFAULT cOrigem  := ""
	
	If cOrigem == "CNTA300"
		oModelcnb := oModel:GetModel('CNBDETAIL') 
	ElseIf cOrigem == "CNTA121"
		oModelcne := oModel:GetModel('CNEDETAIL')
	Endif

	If cTabela == "SD1"
		_nCC        := Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_CC'})
	ElseIf cTabela == "SC7"
		_nCC        := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_CC'})
	ElseIf cTabela == "CNB"
		_nCC        := oModelcnb:GetValue("CNB_CC") 
	ElseIf cTabela == "CNE"
		_nCC        := oModelcne:GetValue("CNE_CC") 
	EndIf

	//MIT031/ID237 - Campo Complementar da TES Inteligente - Movimenta Estoque (Sim/Nao)
	//No Documento de Entrada (SD1), o TES Inteligente tambem deve considerar o C7_XMOVEST e C7_XDESATV
	//do Pedido de Compra vinculado (amarracao SD1->SC7 mantida via D1_PEDIDO+D1_ITEMPC),
	//comparando o valor com FM_XMOVEST e FM_XDESATV. Caso a NF nao tenha vinculo com pedido, o campo
	//fica vazio e nao entra no criterio de pontuacao (mesmo comportamento dos demais campos X).
	If cTabela == "SD1"
		_cMovEst := Posicione("SC7",1,xFilial("SC7")+acols[n][Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_PEDIDO'})]+;
			acols[n][Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_ITEMPC'})],"C7_XMOVEST")
		   _cDesatv := Posicione("SC7",1,xFilial("SC7")+acols[n][Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_PEDIDO'})]+;
			acols[n][Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_ITEMPC'})],"C7_XDESATV")
	ElseIf cTabela == "SC7"
		_nMovEst := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_XMOVEST'})
		_nDesatv := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_XDESATV'})
	EndIf

	//MIT031/ID244 - Classificacao (criterio FM_XTPSC da regra) e Ordem Interna (Item Contabil) do item.
	//Na nota (SD1) a classificacao vem do pedido vinculado (D1_PEDIDO+D1_ITEMPC) e a OI do D1_ITEMCTA
	//(se vazio, do C7_ITEMCTA do pedido).
	If cTabela == "SD1"
		_nPos := Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_PEDIDO'})
		If _nPos > 0 .And. !Empty(acols[n][_nPos])
			_cTpSC := Posicione("SC7",1,xFilial("SC7")+acols[n][_nPos]+;
				acols[n][Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_ITEMPC'})],"C7_XTPSC")
			_cOI   := SC7->C7_ITEMCTA
		EndIf
		_nPos := Ascan(aHeader,{|x| AllTrim(x[2]) == 'D1_ITEMCTA'})
		If _nPos > 0 .And. !Empty(acols[n][_nPos])
			_cOI := acols[n][_nPos]
		EndIf
	ElseIf cTabela == "SC7"
		_nPos  := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_XTPSC'})
		_cTpSC := IIf(_nPos > 0, acols[n][_nPos], '')
		_nPos  := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_ITEMCTA'})
		_cOI   := IIf(_nPos > 0, acols[n][_nPos], '')
	ElseIf cTabela == "CNB" .And. oModelcnb <> Nil
		_cTpSC := oModelcnb:GetValue("CNB_XTPSC")
		_cOI   := oModelcnb:GetValue("CNB_ITEMCT")
	ElseIf cTabela == "CNE" .And. oModelcne <> Nil
		_cTpSC := oModelcne:GetValue("CNE_XTPSC")
		_cOI   := oModelcne:GetValue("CNE_ITEMCT")
	EndIf
	_cTpSC := AllTrim(_cTpSC)

//---------------------------------------------------
//Para nova regra irá buscar ordem dos campos da SFM.
//---------------------------------------------------
	If cTipoCF	== 'C'
		If len(cOrdClie) >= 3 .AND. substr(cOrdClie,1,1) == '{' .AND. substr(cOrdClie,Len(cOrdClie),1) == '}'
			aOrdSFM	:= &(cOrdClie)
		EndIF

	ElseIf len(cOrdForn) >= 3 .AND. substr(cOrdForn,1,1) == '{' .AND. substr(cOrdForn,Len(cOrdForn),1) == '}'
		aOrdSFM	:= &(cOrdForn)
	EndIF

//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Verifica o grupo de tributacao do cliente/fornecedor         ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ

	dbSelectArea(IIf(cTipoCF == "C","SA1","SA2"))
	dbSetOrder(1)
	MsSeek(xFilial()+cClieFor+cLoja)
	If cTipoCF == "C"
		cGrupo  := SA1->A1_GRPTRIB
		cEstado := SA1->A1_EST
		If Empty(cTipoCli)
			cTipoCli := SA1->A1_TIPO
		EndIf
	Else
		cGrupo  := SA2->A2_GRPTRIB
		cEstado := SA2->A2_EST
	EndIf
//Verifica se cEstOrig foi carregado na chamada da função. Se sim substitui o valor que há em cEstado pelo valor de cEstOrig
	If !Empty(cEstOrig) .and. cEstado <> cEstOrig
		cEstado := cEstOrig
	EndIf
//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³Verifica se o codigo do produto informado eh de grade³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	If lGrade
		MatGrdPrrf(@cProduto)
	EndIf

	If nModulo == 23 .AND. !(FindFunction("STFIsPOS") .AND. STFIsPOS()) // Se não for Totvs PDV
		dbSelectArea("SBI")
		dbSetOrder(1)
		If dbSeek(xFilial("SBI") + cProduto)
			cGruProd := SBI->BI_GRTRIB
			cNCM := SBI->BI_POSIPI
		Endif
	Else
		dbSelectArea("SB1")
		dbSetOrder(1)
		If dbSeek(xFilial("SB1") + cProduto)
			cAlias   := "SB1"
			c_GRTRIB := "SB1->B1_GRTRIB"
			c_POSIPI := "SB1->B1_POSIPI"
			c_TS     := "SB1->B1_TS"
			c_TE     := "SB1->B1_TE"
			If nB1_GRPTI > 0
				c_GRPTI := "SB1->B1_GRPTI"
			EndIf
			If nB1_GRPCST > 0
				c_GRPCST := "SB1->B1_GRPCST"
			EndIf

			_cGrupo  := SB1->B1_GRUPO			

			If cOrigem == "CNTA300"
				_cCC     := oModelcnb:GetValue("CNB_CC")
			elseif cOrigem == "CNTA121"
				_cCC     := oModelcne:GetValue("CNE_CC")
			else
				_cCC     := acols[n][_nCC]
			Endif

			_cGpBem  := SB1->B1_XGPBEM
			_TpProc  := POSICIONE("CTT",1,xFilial("CTT")+_cCC,"CTT_XTPROC")

			If cSb1Sbz == "SBZ"
				// Se existir registro no SBZ (Indicadores de Produtos) busca as informacoes desta tabela
				c_GRTRIB  := "SBZ->BZ_GRTRIB"
				dbSelectArea("SBZ")
				SBZ->(dbSetOrder(1)) //BZ_FILIAL+BZ_PRODUTO
				If DbSeek(xFilial("SBZ") + cProduto) .And. lArqProp .And.!Empty(SBZ->BZ_GRTRIB)//O parametro eh true e o campo esta preenchido?
					// sim
					cGruProd := &(c_GRTRIB)
				ElseIf !lArqProp  // O parametro eh false busca o conteudo vazio da tabela SBZ
					cGruProd := &(c_GRTRIB)
				Else // Neste caso o parametro eh true e busca as informacoes na Tabela SB1
					c_GRTRIB := "SB1->B1_GRTRIB"
					cGruProd := &(c_GRTRIB)
				EndIf
			Else // neste caso busca as informacoes na tabela SB1 apenas
				cGruProd := &(c_GRTRIB)
				cTesSaiB1:= &(c_TS)
				cTesEntB1:= &(c_TE)
				If nB1_GRPTI > 0
					cGrpTI := &(c_GRPTI)
				EndIf
				If nB1_GRPCST > 0
					cGrpcst := &(c_GRPCST)
				EndIf
			EndIf
			// Como não existe o campo NCM na SBZ, não sendo o módulo 23, será verificado na SB1
			If !Empty(c_POSIPI)
				cNCM := &(c_POSIPI)
			Endif
			//Tratamento para Preencher a origem quando a mesma não vem por parâmetro.
			//Para esse tratamento o parâmetro MV_A410OPE está como .T. (que habilita o campo FM_ORIGEM).
			//também é levado em consideração o parâmetro MV_ORILOTE que quando .T. (Traz a origem
			//do produto na ultima NF de entrada levando em consideração lote e/ou sublote).
			IF Empty(cOrigem) .And. nFM_ORIGEM > 0 .AND. IsInCallStack("MATA410") .AND. lOrigLote
				cOrigem  := A890Origem()
			EndIf
			// Como não existe o campo GRUPO TI na SBZ, não sendo o módulo 23, será verificado na SB1
			If !Empty(c_GRPTI)
				cGrpTI := &(c_GRPTI)
			Endif

		EndIf
	EndIf

	If cTipoCF == "C"
		#IFDEF TOP
			bAddTes		:=	{||aAdd(aTes, {(cAliasSFM)->FM_PRODUTO,;
				(cAliasSFM)->FM_GRPROD,;
				IIf(nFM_POSIPI>0,(cAliasSFM)->FM_POSIPI,""),;
				(cAliasSFM)->FM_CLIENTE,;
				(cAliasSFM)->FM_LOJACLI,;
				(cAliasSFM)->FM_GRTRIB,;
				IIf(nFM_EST>0,(cAliasSFM)->FM_EST,""),;
				(cAliasSFM)->FM_TE,;
				(cAliasSFM)->FM_TS,;
				Iif(lGrade,(cAliasSFM)->FM_REFGRD,""),;
				Iif(nFM_GRPTI > 0, (cAliasSFM)->FM_GRPTI, ""),;
				Iif(nFM_TPCLI > 0, (cAliasSFM)->FM_TIPOCLI, ""),;
				Iif(nFM_GRPCST > 0, (cAliasSFM)->FM_GRPCST, ""),;
				nQtdeEnq,;
				Iif(nFM_TIPOMO > 0, (cAliasSFM)->FM_TIPOMOV, ""),;
				Iif(lFmId,(cAliasSFM)->FM_ID ,''),;
				(cAliasSFM)->R_E_C_N_O_,;
				Iif(nFM_ORIGEM > 0, (cAliasSFM)->FM_ORIGEM, "")})}
		#ELSE
			bAddTes		:=	{||aAdd(aTes, {(cAliasSFM)->FM_PRODUTO,;
				(cAliasSFM)->FM_GRPROD,;
				IIf(nFM_POSIPI>0,(cAliasSFM)->FM_POSIPI,""),;
				(cAliasSFM)->FM_CLIENTE,;
				(cAliasSFM)->FM_LOJACLI,;
				(cAliasSFM)->FM_GRTRIB,;
				IIf(nFM_EST>0,(cAliasSFM)->FM_EST,""),;
				(cAliasSFM)->FM_TE,;
				(cAliasSFM)->FM_TS,;
				Iif(lGrade,(cAliasSFM)->FM_REFGRD,""),;
				Iif(nFM_GRPTI > 0, (cAliasSFM)->FM_GRPTI, ""),;
				Iif(nFM_TPCLI > 0, (cAliasSFM)->FM_TIPOCLI, ""),;
				Iif(nFM_GRPCST > 0, (cAliasSFM)->FM_GRPCST, ""),;
				nQtdeEnq,;
				Iif(nFM_TIPOMO > 0, (cAliasSFM)->FM_TIPOMOV, ""),;
				Iif(lFmId,(cAliasSFM)->FM_ID ,''),;
				(cAliasSFM)->(Recno()),;
				Iif(nFM_ORIGEM > 0, (cAliasSFM)->FM_ORIGEM, "") })}
		#ENDIF



		bSort		:=	{|x,y| x[14] > y[14]}
	Else
		#IFDEF TOP
			bAddTes		:=	{|| aAdd(aTes,{(cAliasSFM)->FM_PRODUTO,;
				(cAliasSFM)->FM_GRPROD,;
				IIf(nFM_POSIPI>0,(cAliasSFM)->FM_POSIPI,""),;
				(cAliasSFM)->FM_FORNECE,;
				(cAliasSFM)->FM_LOJAFOR,;
				(cAliasSFM)->FM_GRTRIB,;
				IIf(nFM_EST>0,(cAliasSFM)->FM_EST,""),;
				(cAliasSFM)->FM_TE,;
				(cAliasSFM)->FM_TS,;
				Iif(lGrade,(cAliasSFM)->FM_REFGRD,""),;
				Iif(nFM_GRPTI > 0, (cAliasSFM)->FM_GRPTI, ""),;
				Iif(nFM_GRPCST > 0, (cAliasSFM)->FM_GRPCST, ""),;
				nQtdeEnq,;
				Iif(lFmId,(cAliasSFM)->FM_ID ,''),;
				(cAliasSFM)->R_E_C_N_O_,;
				Iif(nFM_ORIGEM > 0, (cAliasSFM)->FM_ORIGEM, "")})}
		#ELSE
			bAddTes		:=	{|| aAdd(aTes,{(cAliasSFM)->FM_PRODUTO,;
				(cAliasSFM)->FM_GRPROD,;
				IIf(nFM_POSIPI>0,(cAliasSFM)->FM_POSIPI,""),;
				(cAliasSFM)->FM_FORNECE,;
				(cAliasSFM)->FM_LOJAFOR,;
				(cAliasSFM)->FM_GRTRIB,;
				IIf(nFM_EST>0,(cAliasSFM)->FM_EST,""),;
				(cAliasSFM)->FM_TE,;
				(cAliasSFM)->FM_TS,;
				Iif(lGrade,(cAliasSFM)->FM_REFGRD,""),;
				Iif(nFM_GRPTI > 0, (cAliasSFM)->FM_GRPTI, ""),;
				Iif(nFM_GRPCST > 0, (cAliasSFM)->FM_GRPCST, ""),;
				nQtdeEnq,;
				Iif(lFmId,(cAliasSFM)->FM_ID ,''),;
				(cAliasSFM)->(Recno()),;
				Iif(nFM_ORIGEM > 0, (cAliasSFM)->FM_ORIGEM, "")})}
		#ENDIF
		bSort		:=	{|x,y| x[13] > y[13]}
	EndIf

	bIRWhile :=	{||((cAliasSFM)->(!Empty(FM_GRTRIB) .And. !Empty(FM_GRPROD)) .And. AllTrim(cGrupo)+AllTrim(cGruProd)==(cAliasSFM)->(AllTrim(FM_GRTRIB)+AllTrim(FM_GRPROD))) .Or.;
		(cAliasSFM)->(Empty(FM_GRTRIB) .Or. Empty(FM_GRPROD) .Or. !Empty(FM_XGRUPO) .Or. !Empty(FM_XGPBEM) .Or. !Empty(FM_XCC) .Or. !Empty(FM_XTPROCD))}

//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³Ponto de entrada que permite alterar a regra de selecao do TES,³
//³alterar a ordem do array com os elementos encontrados pela     ³
//³rotina e alterar o conteudo do array com os campos do SFM.     ³
//³Todos os retornos tem que ser em forma de CodBlock.            ³
//³Caso seja incluido campo novo para ser tratado na regra, se faz³
//³necessario incluir no X2_UNICO do SFM.                         ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	
	If ExistBlock("MT089CD")
		aRet		:= Execblock("MT089CD",.T.,.T.,{bCond,bSort,bIRWhile,bAddTes,cTabela,cTpOper})
		bCondAux	:= aRet[1]
		bSort		:= aRet[2]
		bIFWhile	:= aRet[3]
		bAtTes		:= aRet[4]
		If Len(aRet) > 4
			cTpOper	:= aRet[5]
		EndIf
	EndIf

//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Pesquisa por todas as regras validas para este caso          ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	#IFDEF TOP
//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Ponto de entrada para tratar seleção da tes inteligente ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
		If (ExistBlock("MT089TES"))
			cRet := ExecBlock("MT089TES",.F.,.F.,{nEntSai,cTpOper,cClieFor,cLoja,cProduto})
			If Valtype( cRet ) == "C"
				cQuery := cRet
				lQuery := .T.
				lRet := .F.
			EndIf
		EndIf
		If(lRet)
			lQuery := .T.
			cAliasSFM := GetNextAlias()
			oStatement := FwPreparedStatement():new()
			cQuery += "SELECT
			If !Empty(cProduto)
				cQuery1 += Iif(EMPTY(cQuery1)," ( ","")+" (CASE "
				cQuery1 += "		WHEN SFM.FM_PRODUTO = ?"
				cQuery1 += "		THEN 1
				cQuery1 += "		ELSE 0
				cQuery1 += "	END)
				Aadd(aSetParam, cProduto)
			EndIf
			If !Empty(cGruProd)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	  WHEN SFM.FM_GRPROD = ?"
				cQuery1 += "	  THEN 1
				cQuery1 += "	  ELSE 0
				cQuery1 += "  END)
				Aadd(aSetParam, cGruProd)
			EndIf
			If !Empty(cGrupo)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "  WHEN SFM.FM_GRTRIB = ?"
				cQuery1 += "  THEN 1
				cQuery1 += "  ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cGrupo)
			EndIf
			If cTipoCF == "C" .And. !Empty(cClieFor) .And. !Empty(cLoja)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_CLIENTE = ? AND SFM.FM_LOJACLI = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cClieFor)
				Aadd(aSetParam, cLoja)
			EndIf
			If cTipoCF == "F" .And. !Empty(cClieFor) .And. !Empty(cLoja)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_FORNECE = ? AND SFM.FM_LOJAFOR = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cClieFor)
				Aadd(aSetParam, cLoja)
			EndIf
			If !Empty(cEstado)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_EST = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cEstado)
			EndIf
			If lTipPed .And. !Empty(M->C5_TIPO) .And. nFM_TIPOMO > 0
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_TIPOMOV = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, M->C5_TIPO)
			EndIf
			If !Empty(cNCM)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_POSIPI = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cNCM)
			EndIf
			If !Empty(cGrpTi)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_GRPTI = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cGrpTi)
			EndIf
			If !Empty(cTipoCli)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_TIPOCLI = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cTipoCli)
			EndIf
			If !Empty(cGrpcst)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_GRPCST = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cGrpcst)
			EndIf
			If !Empty(cOrigem)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_ORIGEM = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, cOrigem)
			EndIf

			_cGrupo     := Alltrim(Posicione("SB1",1,xFilial("SB1") + cProduto , "B1_GRUPO"))
			If !Empty(_cGrupo)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XGRUPO = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cGrupo)
			EndIf

			_cGpBem     := Alltrim(Posicione("SB1",1,xFilial("SB1") + cProduto , "B1_XGPBEM"))
			If !Empty(_cGpBem)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XGPBEM = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cGpBem)
			EndIf

			If cOrigem == "CNTA300"
				_cCC := oModelcnb:GetValue("CNB_CC")
			elseif cOrigem == "CNTA121"
				_cCC := oModelcne:GetValue("CNE_CC")
			else
				_cCC := acols[n][_nCC]
			Endif

			_TpProc := ""
			iF !Empty(_cCC)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XCC = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cCC)

				_TpProc     := Alltrim(POSICIONE("CTT",1,xFilial("CTT")+_cCC,"CTT_XTPROC"))

			EndIf

			//MIT031/ID237 - Campo Complementar da TES Inteligente - Movimenta Estoque (Sim/Nao)
			If cOrigem == "CNTA300"
				_cMovEst := oModelcnb:GetValue("CNB_XMOVES")
				_cDesatv := oModelcnb:GetValue("CNB_XDESAT")
			elseif cOrigem == "CNTA121"
				//MIT031/ID244 - a CNE nao tem CNE_XMOVES/CNE_XDESAT no dicionario (conferido no DESENV em 13/11/2026):
				//le do item do contrato (CNB), como o F0123701 faz para o pedido da medicao
				If oModelcne:GetStruct():HasField("CNE_XMOVES")
					_cMovEst := oModelcne:GetValue("CNE_XMOVES")
					_cDesatv := IIf(oModelcne:GetStruct():HasField("CNE_XDESAT"), oModelcne:GetValue("CNE_XDESAT"), '')
				Else
					_cFilCtr := xFilial("CNB")
					If oModel:GetModel("CNDMASTER") <> Nil
						_cFilCtr := oModel:GetValue("CNDMASTER", "CND_FILCTR")
					EndIf
					CNB->(DbSetOrder(1)) //CNB_FILIAL+CNB_CONTRA+CNB_REVISA+CNB_NUMERO+CNB_ITEM
					If CNB->(MsSeek(_cFilCtr + oModelcne:GetValue("CNE_CONTRA") + oModelcne:GetValue("CNE_REVISA") +;
							oModelcne:GetValue("CNE_NUMERO") + oModelcne:GetValue("CNE_ITEM")))
						_cMovEst := CNB->CNB_XMOVES
						_cDesatv := CNB->CNB_XDESAT
					EndIf
				EndIf
			ElseIf cTabela == "SC7"
				_cMovEst := acols[n][_nMovEst]
				_cDesatv := acols[n][_nDesatv]
			EndIf
			
			//Para SD1 o _cMovEst ja foi resolvido acima via POSICIONE no SC7 vinculado
			If !Empty(_cMovEst)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XMOVEST = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cMovEst)
			EndIf

			//Para SD1 o _cDesatv ja foi resolvido acima via POSICIONE no SC7 vinculado
			
			If !Empty(_cDesatv)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XDESATV = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cDesatv)
			EndIf

			//MIT031/ID244 - Classificacao do item (C7_XTPSC/CNB_XTPSC/CNE_XTPSC) x FM_XTPSC da regra
			If nFM_XTPSC > 0 .And. !Empty(_cTpSC)
				cQuery1 += Iif(!EMPTY(cQuery1)," + "," ( ")+" (CASE
				cQuery1 += "	WHEN SFM.FM_XTPSC = ?"
				cQuery1 += "	THEN 1
				cQuery1 += "	ELSE 0
				cQuery1 += " END)
				Aadd(aSetParam, _cTpSC)
			EndIf

			cQuery += Iif(!Empty(cQuery1),cQuery1+") QTDREGRA, ","")+"SFM.* FROM " + RetSqlName("SFM") + " SFM "
			cQuery += "WHERE SFM.FM_FILIAL = '" + xFilial("SFM") + "' "
			If nFM_MSBLQL > 0
				cQuery += "AND FM_MSBLQL <> '1'"
			EndIf
			cQuery += "AND SFM.FM_TIPO = ?"
			cQuery += "AND SFM.FM_XTPROCD = ?"
			cQuery += "AND SFM.D_E_L_E_T_=' ' "
			cQuery += "ORDER BY "+Iif(!Empty(cQuery1),"QTDREGRA DESC,","")+SqlOrder(SFM->(IndexKey()))


			//Tratativa de melhoria na TES inteligente customizada
			//Chamado 000198 - Ronaldo Dantas(TOTVS) - 12/09/2025
			cQryFF := GetNextAlias()

			cQry := "SELECT FM_XGRUPO,FM_XGPBEM,FM_XTPROCD"
			cQry += " FROM " + RetSqlName("SFM") + " SFM "
			cQry += "WHERE SFM.FM_FILIAL = '" + xFilial("SFM") + "' "
			cQry += "AND SFM.FM_TIPO = '"+cTpOper+"' "
			cQry += "AND SFM.D_E_L_E_T_=' ' "

			If Select(cQryFF) > 0
				(cQryFF)->(dbCloseArea())
			Endif

			cQryFF := MPSysOpenQuery(cQry)
			
			If !(cQryFF)->(Eof())
				(cQryFF)->(DbGoTop())
				While !(cQryFF)->(Eof())
					If (cQryFF)->FM_XGRUPO == _cGrupo .And. (cQryFF)->FM_XGPBEM == _cGpBem .And. SubStr(Alltrim((cQryFF)->FM_XTPROCD),1,1) == SubStr(Alltrim(_TpProc),1,1)
						_cTpProc	:= SubStr((cQryFF)->FM_XTPROCD,1,1)
						Exit
					Else
						If Empty((cQryFF)->FM_XTPROCD)
							_cTpProc	:= (cQryFF)->FM_XTPROCD
						EndIf		  
					EndIf
					(cQryFF)->(DbSkip())
				EndDo
				(cQryFF)->(DbCloseArea())		
			EndIf			


			If Empty(_cTpProc) .And. !Empty(_TpProc)
				_TpProc := " "
			ElseIf !Empty(_cTpProc) .And. !Empty(_TpProc)
				If Alltrim(_cTpProc) <> SubStr(Alltrim(_TpProc),1,1)
					_TpProc := " "
				EndIf			
			EndIf			
			//Fim referente ao chamado 000198

			Aadd(aSetParam, cTpOper)
			Aadd(aSetParam, _TpProc)


			cAliasSFM := GetNextAlias()

			oStatement:SetQuery(cQuery)

			for nJ := 1 to LEN(aSetParam)
				oStatement:SetString(nJ,aSetParam[nJ])
			next


			cQuery:= oStatement:GetFixQuery()

			dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSFM,.T.,.T.)


		else
			cAliasSFM := GetNextAlias()

			cQuery := ChangeQuery(cQuery)

			dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSFM,.T.,.T.)

		EndIf

			
		//FWAlertWarning(cQuery,"DEBUG")

	#ELSE
		dbSelectArea("SFM")
		dbSetOrder(1)
		MsSeek(xFilial("SFM")+cTpOper)
	#ENDIF

	lQuery1 := Iif(!Empty(cQuery1), .T., .F.)
	nQTDREGRA := Iif(lQuery1,(cAliasSFM)->QTDREGRA,0)
	
	If ValType(nQTDREGRA) == "C"
		nQTDREGRA := Val(nQTDREGRA)
	EndIf

	While (cAliasSFM)->(!Eof()) .And. (cAliasSFM)->FM_TIPO==cTpOper
		// Caso a quantidade de regras atendidas seja igual a zero, significa que
		// não existe regra de TES Inteligente que atenda ao cenário informado.
		If ( lQuery1 .AND. (cAliasSFM)->QTDREGRA == 0 ) .AND. ( !Empty( aTes ) .OR. ( Empty( aTes ) .AND. !RegraGener( cAliasSFM ) ) )
			If Empty( aTes )
				(cAliasSFM)->( dbSkip() )
				Loop
			else
				Exit
			EndIf
		EndIf

		//Será considerado como prioridade a maior quantidade de campos enquadrados
		lAddTes	:= .F.
		nQtdeEnq	:= 0
		If !Empty((cAliasSFM)->FM_TS) .Or. !Empty((cAliasSFM)->FM_TE)

			aCndTesInt	:= Condicao(cAliasSFM,	nFM_EST,	nFM_TIPOMO,	nFM_POSIPI,	nFM_GRPTI,;
				nFM_TPCLI,	nFM_GRPCST,	lGrade,		cTipoCF,	cProduto,;
				cGruProd,	cClieFor,	cLoja,		cGrupo,		cEstado,;
				cNCM,		cGrpTi,		cTipoCli,	cGrpcst,	lTipPed,;
				nFM_ORIGEM, cOrigem, _cGrupo, _cGpBem, _cCC, _TpProc, _cMovEst, _cDesatv, _cTpSC, nFM_XTPSC)

			nQtdeEnq	:= aCndTesInt[2]
			lAddTes	:= aCndTesInt[1]
		EndIF


		IF lAddTes .AND. Eval(bCondAux)
			If Eval(bIRWhile) .And. Eval(bIFWhile)
				Eval(bAddTes)//Adiciono o conteudo original da rotina
				Eval(bAtTes) //Caso o ponto de entrada MT089CD esteja ativo, adiciono o retorno dele
			EndIf
		EndIf

		If .F. //ExistBlock("MT89CAOA")
			_aRet	:= Execblock("MT89CAOA",.T.,.T.,{bCond,bSort,bIRWhile,bAddTes,cTabela,cTpOper,cAliasSFM})
			nI := 0

			For nI:= 1 to len(_aRet)
				_bCondAux	:= _aRet[nI][1]
				_bSort		:= _aRet[nI][2]
				_bIFWhile	:= _aRet[nI][3]
				_bAtTes		:= _aRet[nI][4]
				If Len(_aRet[nI]) > 4
					_cTpOper	:= _aRet[nI][5]
				EndIf

				IF lAddTes .AND. Eval(_bCondAux)
					If Eval(bIRWhile) .And. Eval(_bIFWhile)
						//Eval(bAddTes)//Adiciono o conteudo original da rotina
						Eval(_bAtTes) //Caso o ponto de entrada MT089CD esteja ativo, adiciono o retorno dele
					EndIf
				EndIf
			Next
		EndIf

		(cAliasSFM)->( dbSkip() )
	EndDo

	If ( lQuery )
		(cAliasSFM)->( dbCloseArea() )
		dbSelectArea("SFM")
	EndIf
//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Pesquisa por todas as regras validas para este caso          ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	aSort(aTES,,,bSort) //Ordena o array conforme passado na regra do bSort, podendo ser alterardo pelo PE MT089CD

//Caso utilize ponto de entrada, mantenho o legado do sistema
	If !ExistBlock("MT089CD")
		//------------------------------------------------------------------
		//Para nova regra, deverá verificar se houve empate de enquadramento
		//------------------------------------------------------------------
		//Verifica se existe empate, se existir irá desempatar pela regra do cliente
		If !Desempate(@aTes,cTipoCF,aOrdSFM, Iif(cTipoCF == 'C',cPrOrdClie ,cPrOrdForn ))

			//Se não conseguiu desempatar pela regra do cliente irá tentar desempatar pela regra padrão
			IF !Desempate(@aTes,cTipoCF,,Iif(cTipoCF == 'C',cPrOrdClie ,cPrOrdForn ))
				//Se ainda assim não conseguiu desempatar, pela regra do cliente e pela regra padrão
				//é porque existem regras cadastradas na SFM somente com tipo de movimento igual copm TES diferente ou
				//regras com mesmo campos chaves iguais, neste caso não irei sugerir nenhum TES pois este cadastro está duplicado.
				//Por este motivo irei zerar o aTES
				//Abaixo trecho de LOG para incidar regras de TES que estão empatadas e que a rotina não irá sugerir por falta de critério
				//o usuário deverá analisar estes empates para rever as regras e eliminar regras conflitantes.

				nPosQtdEnq	:= Iif(cTipoCF == "C",14,13)
				nQtdEmp	:= aTES[1][nPosQtdEnq]

				For nCont := 1 to len(aTES)

					cIdFM	:= ''
					If lFmId
						cIdFM	:= aTES[nCont][Iif(cTipoCF == "C",16,14)]
					EndIF

					cRecno	:= cvaltochar(aTES[nCont][Iif(cTipoCF == "C",17,15)])

					//Somente irei guardar LOG dos empates com maior número de enquadramento
					IF nQtdEmp ==  aTES[nCont][nPosQtdEnq]
						cLogTes	+= Iif(!Empty(cIdFM),'Código da Regra de TES Inteligente: ' + cIdFM ,'' ) + " TES: " + aTES[nCont][ Iif(nEntSai==1,8,9) ] + " Tipo de Movimentação: " +  cTpOper +" Rotina: " + FunName() + " RECNO: " + cRecno +  CHR(10)+CHR(13)	+  CHR(10)+CHR(13)
					Else
						Exit
					EndIF

				Next nCont

				aTES	:= {}
			EndIF
		EndIF
	EndIF

	If Len(aTes) <> 0
		cTesRet := If(nEntSai==1,aTes[1][8],aTes[1][9])
	EndIf

	If !Empty(cTesRet)
		dbSelectArea("SF4")
		If SF4->( MsSeek(xFilial("SF4")+cTesRet) )
			If !RegistroOK("SF4")
				cTesRet := Space(Len(cTesRet))
			EndIf
		EndIf
	Else
		//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
		//³Caso NENHUMA regra tenha sido aplicada, ao inves de retornar uma TES em ³
		//³branco, a instrucao a seguir MANTEM a TES existente no aCols, ANTES da  ³
		//³execucao do gatilho do campo ??_OPER que executou esta funcao MaTesInt()³
		//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ

		If cTabela == "SD1"
			cTesRet := M->D1_TES
		ElseIf cTabela == "SC7"
			cTesRet := M->C7_TES
		EndIf

		If Empty(cTesRet)
			cTesRet := Space(TamSX3("D1_TES")[1])
		Endif
	EndIf


//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Restaura a integridade da rotina                             ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	//MIT031/ID244 - Ativo sem Ordem Interna nao dispara TES (regra na U_F0124401 "TESOI": classificacao do Ativo, 1, sem Item Contabil)
	If !Empty(_cTpSC) .And. FindFunction("U_F0124401") .And. !U_F0124401("TESOI", _cTpSC, cTabela, _cOI)
		cTesRet := Space(TamSX3("D1_TES")[1])
	EndIf

	RestArea(aAreaSA2)
	RestArea(aAreaSA1)
	RestArea(aAreaSB1)
	RestArea(aArea)

Return(cTesRet)


//-------------------------------------------------------------------
/*/{Protheus.doc} RegraGener
Retorna se a regra de TES Inteligente é uma regra genérica
@author  Yuri F. Palacio
@since   07.05.2021
@version v1.0
/*/
//-------------------------------------------------------------------
Static Function RegraGener( cAliasSFM )
	Local lRet := .F.

	If Empty( (cAliasSFM)->FM_PRODUTO ) .AND.;
			Empty( (cAliasSFM)->FM_REFGRD ) .AND.;
			Empty( (cAliasSFM)->FM_GRPROD ) .AND.;
			Empty( (cAliasSFM)->( FM_CLIENTE + FM_LOJACLI) ) .AND.;
			Empty( (cAliasSFM)->( FM_FORNECE + FM_LOJAFOR) ) .AND.;
			Empty( (cAliasSFM)->FM_GRTRIB ) .AND.;
			Empty( (cAliasSFM)->FM_EST ) .AND.;
			Empty( (cAliasSFM)->FM_TIPOMOV ) .AND.;
			Empty( (cAliasSFM)->FM_POSIPI ) .AND.;
			Empty( (cAliasSFM)->FM_GRPTI ) .AND.;
			Empty( (cAliasSFM)->FM_TIPOCLI ) .AND.;
			Empty( (cAliasSFM)->FM_GRPCST ) .AND.;
			Empty( (cAliasSFM)->FM_ORIGEM )

		lRet := .T.
	EndIf
Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} Condicao
 
Esta função irá definir se as regras da SFM processada deverá ou não ser considerada
para sugestão de TES.
Serão consideradas as regras que tiverem informações IGUAIS da nota  


@return	{lRet , nQtdeEnq}   - Array onde a primeira posição é se SFM deverá ou não ser considerada			
@return	{lRet , nQtdeEnq}   - Array onde a segunda posição é a quantidade de campos enquadrados
@author Erick G. Dias
@since 12/05/2016
@version 11.80

/*/
//-------------------------------------------------------------------
Static Function Condicao(cAliasSFM,	nFM_EST,	nFM_TIPOMO,	nFM_POSIPI,	nFM_GRPTI,;
		nFM_TPCLI,	nFM_GRPCST,	lGrade,		cTipoCF,	cProduto,;
		cGruProd,	cClieFor,	cLoja,		cGrupo,		cEstado,;
		cNCM,		cGrpTi,		cTipoCli,	cGrpcst,	lTipPed,;
		nFM_ORIGEM, cOrigem, _cGrupo, _cGpBem, _cCC, _TpProc, _cMovEst, _cDesatv, _cTpSC, nFM_XTPSC) 

	Local lPRODUTO := .F.
	Local lREFGRD  := .F.
	Local lGRPROD  := .F.
	Local lCLILOJA := .F.
	Local lFORLOJA := .F.
	Local lGRTRIB  := .F.
	Local lEST     := .F.
	Local lTIPOMOV := .F.
	Local lPOSIPI  := .F.
	Local lGRPTI   := .F.
	Local lTIPOCLI := .F.
	Local lGRPCST  := .F.
	Local lRet     := .F.
	Local lORIGEM  := .F.
	Local lGrupo   := .F.
	Local lGpBem   := .F.
	Local lCC      := .F.
	Local lTpProc  := .F.
	Local lMovEst  := .F. //MIT031/ID237
	Local lDesatv  := .F. //MIT031/ID237
	Local lTpSC    := .T. //MIT031/ID244 - classificacao (FM_XTPSC)
	Local nQtdeEnq := 0

//---------------------------------------------------------------------------
//INICIALIZA AS TODAS VARI?VEIS COM .T. CASO A INFORMA??O DA SFM ESTEJA VAZIA
//---------------------------------------------------------------------------
	lPRODUTO := Empty((cAliasSFM)->FM_PRODUTO)
	lGRPROD  := Empty((cAliasSFM)->FM_GRPROD)
	lGRTRIB  := Empty((cAliasSFM)->FM_GRTRIB)
	lCLILOJA := Empty((cAliasSFM)->(FM_CLIENTE+FM_LOJACLI))
	lFORLOJA := Empty((cAliasSFM)->(FM_FORNECE+FM_LOJAFOR))
	lREFGRD  := Iif (cPaisLoc == "BRA" .And. Empty((cAliasSFM)->FM_REFGRD),.T.,.F.)
	lEST     := Iif((nFM_EST    > 0 .AND. Empty((cAliasSFM)->FM_EST))     .OR. nFM_EST    == 0,.T.,.F.)
	lTIPOMOV := Iif((cPaisLoc == "BRA" .And. nFM_TIPOMO > 0 .AND. Empty((cAliasSFM)->FM_TIPOMOV)) .OR. nFM_TIPOMO == 0,.T.,.F.)
	lPOSIPI  := IIf((nFM_POSIPI > 0 .AND. Empty((cAliasSFM)->FM_POSIPI))  .OR. nFM_POSIPI == 0,.T.,.F.)
	lGRPTI   := Iif((nFM_GRPTI  > 0 .AND. Empty((cAliasSFM)->FM_GRPTI))   .OR. nFM_GRPTI  == 0,.T.,.F.)
	lTIPOCLI := Iif((cPaisLoc == "BRA" .And. nFM_TPCLI  > 0 .AND. EmptY((cAliasSFM)->FM_TIPOCLI)) .OR. nFM_TPCLI  == 0,.T.,.F.)
	lGRPCST  := Iif((nFM_GRPCST > 0 .AND. Empty((cAliasSFM)->FM_GRPCST))  .OR. nFM_GRPCST == 0,.T.,.F.)
	lREFGRD  := Iif (cPaisLoc <> "BRA" ,.T.,lREFGRD)
	lORIGEM  := Iif(nFM_ORIGEM > 0,Iif(Empty((cAliasSFM)->FM_ORIGEM),.T.,.F.),.T.)
	lGrupo   := Empty((cAliasSFM)->FM_XGRUPO)
	lGpBem   := Empty((cAliasSFM)->FM_XGPBEM)
	lCC      := Empty((cAliasSFM)->FM_XCC)
	lTpProc  := .T.
	lMovEst  := Empty((cAliasSFM)->FM_XMOVEST)
	lDesatv  := Empty((cAliasSFM)->FM_XDESATV)
	lTpSC    := nFM_XTPSC == 0 .Or. Empty((cAliasSFM)->FM_XTPSC)

//----------------------------------------------------------------------------------------------------------------------
//SE TODOS OS CAMPOS DA SFM ESTIVEREM VAZIOS, ENTÃO IRÁ ADICIONAR E NÃO TERÁ NENHUM ENQUADRAMENTO, É UMA REGRA GENÉRICA
//----------------------------------------------------------------------------------------------------------------------
	If lCLILOJA .AND. lFORLOJA .AND. lEST   	.AND. lGRTRIB  .AND. lPRODUTO .AND. lGRPROD  .AND. ;
			lPOSIPI .AND. lREFGRD  .AND. lTIPOMOV  .AND. lGRPTI  .AND. lTIPOCLI .AND. lGRPCST .AND.;
			lORIGEM .AND. lGrupo .AND. lGpBem .AND. lCC .AND. lTpProc .AND. lMovEst .AND. lDesatv .AND. lTpSC
		lRet	:= .T.
	EndIF
//------------------------------------------------------------------------
//VERIFICA CAMPO POR CAMPO DA SFM COMPARANDO COM INFORMAÇÃO DA NOTA FISCAL
//SOMENTE SE ALGUM CAMPO DA SFM ESTIVER PREENCHIDO
//------------------------------------------------------------------------


	If !lRet

		If !lPRODUTO .And. Alltrim(cProduto) == Alltrim((cAliasSFM)->FM_PRODUTO)
			nQtdeEnq	++
			lPRODUTO	:= .T.
		EndIF

		If lGrade .AND. !lREFGRD .And. Alltrim((cAliasSFM)->FM_REFGRD) 	== Alltrim(cProduto)
			nQtdeEnq	++
			lREFGRD	:= .T.
		EndIF

		If !lGRPROD .AND. Alltrim(cGruProd) == Alltrim((cAliasSFM)->FM_GRPROD)
			nQtdeEnq	++
			lGRPROD	:= .T.
		EndIF

		If cTipoCF == 'C'
			If !lCLILOJA .AND. Alltrim(cClieFor+cLoja)  == Alltrim((cAliasSFM)->(FM_CLIENTE+FM_LOJACLI))
				nQtdeEnq	++
				lCLILOJA	:= .T.
			EndIF
		Else
			If !lFORLOJA .AND. Alltrim(cClieFor+cLoja) == Alltrim((cAliasSFM)->(FM_FORNECE+FM_LOJAFOR))
				nQtdeEnq	++
				lFORLOJA	:= .T.
			EndIF
		EndIF

		If !lGRTRIB .And. AllTrim(cGrupo) == AllTrim((cAliasSFM)->FM_GRTRIB)
			nQtdeEnq	++
			lGRTRIB	:= .T.
		EndIF

		If nFM_EST> 0 .And. !lEST .And. Alltrim(cEstado) == Alltrim((cAliasSFM)->FM_EST)
			nQtdeEnq	++
			lEST	:= .T.
		EndIF

		If !lTipPed .Or.(nFM_TIPOMO > 0 .And. lTipPed .And. !lTIPOMOV .And. Alltrim(M->C5_TIPO) == Alltrim((cAliasSFM)->FM_TIPOMOV))
			nQtdeEnq	++
			lTIPOMOV	:= .T.
		EndIF

		If nFM_POSIPI >0 .And. !lPOSIPI .And. Alltrim(cNCM) == Alltrim((cAliasSFM)->FM_POSIPI)
			nQtdeEnq	++
			lPOSIPI	:= .T.
		EndIF

		If nFM_GRPTI > 0 .And. !lGRPTI .And. Alltrim(cGrpTi) == Alltrim((cAliasSFM)->FM_GRPTI)
			nQtdeEnq	++
			lGRPTI	:= .T.
		EndIF

		If cTipoCF == 'C'
			If nFM_TPCLI > 0 .And. !lTIPOCLI .And. Alltrim(cTipoCli) == Alltrim((cAliasSFM)->FM_TIPOCLI)
				nQtdeEnq	++
				lTIPOCLI	:= .T.
			EndIF
		EndIF

		If nFM_GRPCST > 0 .And. !lGRPCST .And. Alltrim(cGrpcst) == Alltrim((cAliasSFM)->FM_GRPCST)
			nQtdeEnq	++
			lGRPCST	:= .T.
		EndIF

		If nFM_ORIGEM > 0 .And. !lORIGEM .And. Alltrim(cOrigem) == Alltrim((cAliasSFM)->FM_ORIGEM)
			nQtdeEnq	++
			lORIGEM	:= .T.
		EndIF

		If Alltrim(_cGrupo) == Alltrim((cAliasSFM)->FM_XGRUPO)
			nQtdeEnq	++
			lGrupo	:= .T.
		EndIF

		If Alltrim(_cGpBem) == Alltrim((cAliasSFM)->FM_XGPBEM)
			nQtdeEnq	++
			lGpBem	:= .T.
		EndIF

		If Alltrim(_cCC) == Alltrim((cAliasSFM)->FM_XCC)
			nQtdeEnq	++
			lCC	:= .T.
		EndIF
		
		If !Empty(_cCC) .AND. Alltrim(_TpProc) == Alltrim((cAliasSFM)->FM_XTPROCD)
			nQtdeEnq	++
			lTpProc	:= .T.
		EndIF

		If !Empty(_cMovEst) .AND. Alltrim(_cMovEst) == Alltrim((cAliasSFM)->FM_XMOVEST)
			nQtdeEnq	++
			lMovEst	:= .T.
		EndIF

		If !Empty(_cDesatv) .AND. Alltrim(_cDesatv) == Alltrim((cAliasSFM)->FM_XDESATV)
			nQtdeEnq	++
			lDesatv	:= .T.
		EndIF

		//MIT031/ID244 - regra com FM_XTPSC preenchido so vale para a mesma classificacao do item
		If nFM_XTPSC > 0 .And. !lTpSC .And. !Empty(_cTpSC) .AND. Alltrim(_cTpSC) == Alltrim((cAliasSFM)->FM_XTPSC)
			nQtdeEnq	++
			lTpSC	:= .T.
		EndIF

		//------------------------------------------------------------
		//FAZ VERIFICAÇÃO SE AS INFORMAÇÕES DA SFM PODERÁ SER SUGERIDA
		//------------------------------------------------------------
		If (Iif(cTipoCF == 'C',lCLILOJA,lFORLOJA)) .AND. lEST   .AND. lGRTRIB  .AND. lPRODUTO .AND. lGRPROD  .AND. ;
				lPOSIPI .AND. lREFGRD  .AND. Iif(cTipoCF == 'C',lTIPOMOV,.T.) .AND. lGRPTI  .AND. Iif(cTipoCF == 'C',lTIPOCLI,.T.) .AND. lGRPCST .AND. ;
				lORIGEM .AND. lGpBem .AND. lTpProc .AND. lGrupo .AND. lCC .AND. lMovEst .AND. lDesatv .AND. lTpSC

			lRet	:= .T.
		EndIF

	EndIF

Return {lRet , nQtdeEnq}

//-------------------------------------------------------------------
/*/{Protheus.doc} Desempate
 
Esta função é responsável por resolver possível empate das regras,
caso existam duas ou mais Tes com a mesma quantidade de campos enquadrados,
caso exista, irá definir a Tes considerando ordem dos campos prioritários da SFM,
seja pela ordem padrão ou pela ordem definida pelo cliente 
  
@param  	aTes      - Array com informações dos Tes enquadrados
			cTipoCF   -Indca operação com Cliente 'C' ou fornecedor 'F'
			lRet      - Booleano indicando que houve desempate.
			

@return	lRet 	   - Retornar booleano, indicando que campo em questão está preenchido no aTes			
@author Erick G. Dias
@since 12/05/2016
@version 11.80

/*/
//-------------------------------------------------------------------
Static Function Desempate(aTes,cTipoCF,aOrdemTes, cOrdSFM)

	Local nCont		:= 0
	Local nQtde		:= 0
	Local nContTes	:= 0
	Local bSort		:=	Iif(cTipoCF == 'C',{|x,y| x[14] > y[14]},{|x,y| x[13] > y[13]})
	Local lAlt			:= .F.
	Local lRet			:= .F.
	Local nPosATes	:= Iif(cTipoCF == 'C',14,13)

	Default aOrdemTes	:= &(cOrdSFM)  //Ordem padrão do sistema

//Verifica se existem regras empatadas no array aTes
//A variável nQtde terá a quantidade de TES empatadas
	If CheckEmpate(aTes,@nQtde,cTipoCF)

		//Aqui existem pelo menos duas regras empatadas.	Irá então processar a ordem dos campos de prioridade para desempatar e sugerir o TES
		For nCont := 1 to Len(aOrdemTes)
			lAlt	:= .F.
			//Irá verificar em todos os tes empatados a ordem dos campos
			For nContTes	:= 1 to nQtde

				If ChkOrdSFM(aTes[nContTes],aOrdemTes[nCont],cTipoCF)
					//Se atendeu a regra da ordem prioritária, irá incrementar o número de enquadramento
					aTes[nContTes][nPosATes] ++
					lAlt	:= .T.
				EndIF

			Next nContTes

			//Somente irá processar se houve alteração em alguma regra
			If lAlt
				//Após verificar o campo em todos as regras empatadas, irá então ordenar novamente para ver se
				//ainda resta regras empatadas
				aSort(aTES,,,bSort)
				//Deverá verificar aqui se desempatou
				If !CheckEmpate(aTes,,cTipoCF)
					//Não há mais empate, foi resolvido com o processamento da ordem dos campos e não deverá mais verificar os
					//demais campos da ordem de prioridade
					lRet	:= .T.
					Exit
				Endif
			EndIF

		Next nCont
	Else
		//Não houve empate, não será necessário processar ordem prioritária dos campos
		lRet	:= .T.
	EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} CheckEmpate
 
Função que irá percorrer o array aTes, verifica se existe regras com o 
mesmo número de campos enquadrados, ou seja, estão empatados.
  
@param  	aTes      - Array com informações dos Tes enquadrados
			nQtde     - Quantidade de Tes empatadas
			cTipoCF   -Indca operação com Cliente 'C' ou fornecedor 'F'
@return	(nQtde>1)  - Retornar booleano, indicando que existem Tes empatadas			
@author Erick G. Dias
@since 12/05/2016
@version 11.80

/*/
//-------------------------------------------------------------------
Static Function CheckEmpate(aTes,nQuantidad,cTipoCF)
	Local nContEmp		:= 0
	Local nQtdeEnq	:= 0
	Local nPosATes	:= Iif(cTipoCF == 'C',14,13)
	Default nQuantidad		:= 0

//Verifica se existem regras empatadas
	For nContEmp	:= 1 to Len(aTes)
		If  aTes[nContEmp][nPosATes] >= nQtdeEnq
			nQtdeEnq	:= aTes[nContEmp][nPosATes]
			nQuantidad++
		Else
			Exit
		EndIF

	Next nContEmp

Return (nQuantidad>1)

//-------------------------------------------------------------------
/*/{Protheus.doc} ChkOrdSFM
 
Função que faz a verificação se determinado campo do aTes está preenhido.
Esta função é utilizada para processar ´critério de desempate,
verificando campo por campo se está prenhido, considerando ordem de 
prioridade dos campos da SFM, seja ordem padrão ou ordem definida pelo Cliente
  
@param  	aTes      - Array com informações dos Tes enquadrados
			nOrdem    - Número que corresponde ao campo da tabela SFM
			cTipoCF   -Indca operação com Cliente 'C' ou fornecedor 'F'

@return	lRet 	   - Retornar booleano, indicando que campo em questão está preenchido no aTes			
@author Erick G. Dias
@since 12/05/2016
@version 11.80

/*/
//-------------------------------------------------------------------
Static Function ChkOrdSFM(aTes,nOrdem,cTipoCF)

	Local lRet	:= .F.

	If cTipoCF == 'C'
		//CLIENTE
		//1==FM_PRODUTO				 	== aTes 01
		//2==FM_GRPROD  					== aTes 02
		//3==FM_POSIPI 					== aTes 03
		//4==FM_CLIENTE+FM_LOJACLI		== aTes4 + aTes5
		//5==FM_GRTRIB 				 	== aTes6
		//6==FM_EST 					 	== aTes7
		//7==FM_REFGRD 			     	== aTes10
		//8==FM_GRPTI                  == aTes11
		//9==FM_TIPOCLI                == aTes 12
		//10==FM_GRPCST                == aTes 13
		//11==FM_TIPOMOV				   ==aTes 15
		//12==FM_ORIGEM                == aTes 18

		Do Case
		Case nOrdem == 1
			lRet	:= !Empty(aTes[1]) //FM_PRODUTO
		Case nOrdem == 2
			lRet	:= !Empty(aTes[2]) //FM_GRPROD
		Case nOrdem == 3
			lRet	:= !Empty(aTes[3]) //FM_POSIPI
		Case nOrdem == 4
			lRet	:= !Empty(aTes[4]+aTes[5]) //FM_CLIENTE+FM_LOJACLI
		Case nOrdem == 5
			lRet	:= !Empty(aTes[6]) //FM_GRTRIB
		Case nOrdem == 6
			lRet	:= !Empty(aTes[7])//FM_EST
		Case nOrdem == 7
			lRet	:= !Empty(aTes[10])//FM_REFGRD
		Case nOrdem == 8
			lRet	:= !Empty(aTes[11])//FM_GRPTI
		Case nOrdem == 9
			lRet	:= !Empty(aTes[12])//FM_TIPOCLI
		Case nOrdem == 10
			lRet	:= !Empty(aTes[13])//FM_GRPCST
		Case nOrdem == 11
			lRet	:= !Empty(aTes[15])//FM_TIPOMOV
		Case nOrdem == 12
			lRet	:= !Empty(aTes[18])//FM_ORIGEM
		EndCase
	Else
		//FORNECEDOR
		//1==FM_PRODUTO 			  	  	== aTes 01
		//2==FM_GRPROD  			   		== aTes 02
		//3==FM_POSIPI  			  	    == aTes 03
		//4==FM_FORNECE+FM_LOJAFOR  	== aTes 4 + aTes 5
		//5==FM_GRTRIB 			   		== aTes 6
		//6==FM_EST                   	== aTes 7
		//7==FM_REFGRD              	== aTes 10
		//8==FM_GRPTI               	== aTes 11
		//9==FM_GRPCST              	== aTes 12
		//10==FM_ORIGEM                 == aTes 16

		Do Case
		Case nOrdem == 1
			lRet	:= !Empty(aTes[1]) //FM_PRODUTO
		Case nOrdem == 2
			lRet	:= !Empty(aTes[2]) //FM_GRPROD
		Case nOrdem == 3
			lRet	:= !Empty(aTes[3]) //FM_POSIPI
		Case nOrdem == 4
			lRet	:= !Empty(aTes[4]+aTes[5]) //FM_FORNECE+FM_LOJAFOR
		Case nOrdem == 5
			lRet	:= !Empty(aTes[6]) //FM_GRTRIB
		Case nOrdem == 6
			lRet	:= !Empty(aTes[7]) //FM_EST
		Case nOrdem == 7
			lRet	:= !Empty(aTes[10]) //FM_REFGRD
		Case nOrdem == 8
			lRet	:= !Empty(aTes[11]) //FM_GRPTI
		Case nOrdem == 9
			lRet	:= !Empty(aTes[12]) //FM_GRPCST
		Case nOrdem == 10
			lRet	:= !Empty(aTes[16]) //FM_ORIGEM
		EndCase
	EndIF

Return lRet
