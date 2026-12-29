#INCLUDE "PROTHEUS.CH" 
#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE 'parmtype.ch'

/*/{Protheus.doc} U_ZFATF043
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
User Function ZFATF043(_cOper,_cProd,_cForn,_cLoja)
	Local _aArea      := GetArea()
	Local _cAls01	  := GetNextAlias()
	Local cResult     := ""
	Local _cQuery     := ""
	Local _cFilial    := SuperGetMV( "CMV_TESINT" ,,"20102001")
	Local cUfOrig     := Posicione("SA2",1,XFILIAL("SA2")+_cForn+_cLoja,"A2_EST")
	Local _cGrupo     := ''
	Local _cCC        := ''
	Local _cGpBem     := ''
	Local _TpProc     := ''


	If (AllTrim(FwCodEmp())+AllTrim(FwFilial()) ) $ Alltrim(_cFilial)

		SB1->(DbSetOrder(1))
		IF SB1->(DbSeek(xFilial("SB1")+_cProd))

			_cGrupo     := SB1->B1_GRUPO
			_cCC        := SB1->B1_CC
			_cGpBem     := SB1->B1_XGPBEM
			_TpProc     := Posicione("CTT",1,xFilial("CTT")+_cCC,"CTT_XTPROC")

			_cQuery := " SELECT B1_COD, FM_TE, B1_GRUPO, FM_XCC "
			_cQuery += " FROM " + RetSQLName("SB1") + " SB1 "
			_cQuery += " INNER JOIN " + RetSQLName("SFM") + " SFM "
			_cQuery += "     ON SFM.FM_FILIAL  = '"+xFilial("SFM")+"' "
			_cQuery += "     AND SFM.FM_XGRUPO = SB1.B1_GRUPO "
			_cQuery += "     AND SFM.D_E_L_E_T_ = ' ' "
			_cQuery += " INNER JOIN " + RetSQLName("CTT") + " CTT "
			_cQuery += "     ON CTT.CTT_FILIAL  = '"+xFilial("CTT")+"' "
			_cQuery += "     AND CTT.CTT_CUSTO = SB1.B1_CC "
			_cQuery += "     AND CTT.D_E_L_E_T_ = ' ' "
			_cQuery += " WHERE SB1.D_E_L_E_T_ = ' ' "
			_cQuery += "     AND SB1.B1_FILIAL = '" + xFilial("CTT") + "' "
			_cQuery += "     AND SB1.B1_COD = '"+Alltrim(_cProd)+"' "
			_cQuery += "     AND SFM.FM_TIPO = '"+Alltrim(_cOper)+"' "
			IF !Empty(_cGrupo)
				_cQuery += "     AND SFM.FM_XGRUPO  = SB1.B1_GRUPO "
			EndIf
			//IF !Empty(_cCC)
			//	_cQuery += "     AND SFM.FM_XCC     = SB1.B1_CC "
			//EndIf
			IF !Empty(_cGpBem)
				_cQuery += "     AND SFM.FM_XGPBEM  = SB1.B1_XGPBEM "
			EndIf
			IF !Empty(_TpProc)
				_cQuery += "     AND SFM.FM_XTPROCD = CTT.CTT_XTPROC "
			EndIf


			DbUseArea(.T.,"TOPCONN",TCGENQRY(,,_cQuery),_cAls01,.T.,.T.)
			dbSelectArea(_cAls01)
			(_cAls01)->(dbGoTop())
			cResult := (_cAls01)->FM_TE
			(_cAls01)->(DbCloseArea())
		EndIf
	EndIf

	If Empty(cResult)

		cResult := sfTesInt(1,_cOper,_cForn,_cLoja,"F",_cProd,"C8_TES",,cUfOrig)
	EndIf

	RestArea(_aArea)

Return cResult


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
/*/
Static Function sfTesInt(nEntSai,cTpOper,cClieFor,cLoja,cTipoCF,cProduto,cCampo,cTipoCli,cEstOrig,cOrigem)
Local aArea		:= GetArea()
Local aAreaSA1	:= SA1->(GetArea())
Local aAreaSA2	:= SA2->(GetArea())
Local aAreaSB1	:= SB1->(GetArea())
//Local aAreaSX3	:= SX3->(GetArea())
Local aTes		:= {}
//Local aDadosCfo	:= {}
Local cTesRet	:= "   "
Local cGrupo	:= ""
Local cGruProd	:= ""
Local cQuery	:= ""
Local cQuery1	:= ""
//Local cProg		:= "MT100"
Local cNCM		:= ""
Local cEstado	:= ""
Local cAliasSFM	:= "SFM"
Local cTabela	:= ""
Local lQuery	:= .F.
//Local nPosCpo	:= 0
//Local nPosCfo	:= 0
Local nFM_POSIPI:= SFM->(FieldPos("FM_POSIPI"))
Local nFM_EST	:= SFM->(FieldPos("FM_EST"))
Local nFM_MSBLQL:= SFM->(FieldPos("FM_MSBLQL"))
Local nFM_TIPOMO:= SFM->(FieldPos("FM_TIPOMOV"))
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
//Local cGrupoTI	:= ""
//Local cTpCliFor	:= ""
Local c_GRPTI	:= ""
Local cGrpTi	:= ""
//Local cTipFrete := Iif(Type("M->C5_TPFRETE")<>"U",M->C5_TPFRETE,"")
Local lTipPed	:= Type("M->C5_TIPO") <> "U"
//Local cMVA089FAC := GetNewPar("MV_A089FAC","")
Local aCndTesInt	:= {} //Array com informações da condição do Tes inTeligente.
Local nQtdeEnq	:= 0
Local cPrOrdClie	:= "{1,2,3,4,5,6,7,8,9,10,11,12}" 
Local cPrOrdForn	:= "{1,2,3,4,5,6,7,8,9,10}" 
Local cOrdClie	:= GetNewPar("MV_OTICLI",cPrOrdClie) //Ordem dos campos da SFM Cliente
Local cOrdForn	:= GetNewPar("MV_OTIFOR",cPrOrdForn) //Ordem dos campos da SFM Fornecedor
Local aOrdSFM	:= {}
//Local aOrdForn	:= {}
Local nCont		:= 0
Local cLogTes	:= ""
Local nQtdEmp	:= 0
Local nPosQtdEnq	:= 0
Local lFmId			:= SFM->(FieldPos("FM_ID")) > 0
Local cIdFM		:= '' 
Local cRecno	:= ''
Local nFM_ORIGEM:= SFM->(FieldPos("FM_ORIGEM"))
Local lOrigLote := FindFunction("OrigemLote") .And. SuperGetMV("MV_ORILOTE",.F.,.F.)
Local oStatement 
//Local cFinalQuery
Local aSetParam := {}
Local nJ := 0

DEFAULT cTpOper  := &(ReadVar())
DEFAULT cClieFor := ""
DEFAULT cProduto := ""
DEFAULT nEntSai  := 0
DEFAULT cTipoCF  := "C"
DEFAULT cCampo   := ""
DEFAULT cTipoCli := Iif(Type("M->C5_TIPOCLI")<>"U",M->C5_TIPOCLI,"")
DEFAULT cEstOrig := ""
DEFAULT cOrigem  := "" 	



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

bIRWhile		:=	{||((cAliasSFM)->(!Empty(FM_GRTRIB) .And. !Empty(FM_GRPROD)) .And. AllTrim(cGrupo)+AllTrim(cGruProd)==(cAliasSFM)->(AllTrim(FM_GRTRIB)+AllTrim(FM_GRPROD))) .Or.;
					(cAliasSFM)->(Empty(FM_GRTRIB) .Or. Empty(FM_GRPROD))}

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

		cQuery += Iif(!Empty(cQuery1),cQuery1+") QTDREGRA, ","")+"SFM.* FROM " + RetSqlName("SFM") + " SFM "
		cQuery += "WHERE SFM.FM_FILIAL = '" + xFilial("SFM") + "' "
		If nFM_MSBLQL > 0
			cQuery += "AND FM_MSBLQL <> '1'"
		EndIf
		cQuery += "AND SFM.FM_TIPO = ?"
		cQuery += "AND SFM.D_E_L_E_T_=' ' "
		cQuery += "ORDER BY "+Iif(!Empty(cQuery1),"QTDREGRA DESC,","")+SqlOrder(SFM->(IndexKey()))
		Aadd(aSetParam, cTpOper)
	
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
								nFM_ORIGEM, cOrigem)

		nQtdeEnq	:= aCndTesInt[2]
		lAddTes	:= aCndTesInt[1]
	EndIF

	IF lAddTes .AND. Eval(bCondAux)
		If Eval(bIRWhile) .And. Eval(bIFWhile)
			Eval(bAddTes)//Adiciono o conteudo original da rotina
			Eval(bAtTes) //Caso o ponto de entrada MT089CD esteja ativo, adiciono o retorno dele
		EndIf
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
	cTesRet := M->C8_TES
EndIf
//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³ Restaura a integridade da rotina                             ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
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
						nFM_ORIGEM, cOrigem)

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
Local nQtdeEnq := 0

//---------------------------------------------------------------------------
//INICIALIZA AS TODAS VARIÁVEIS COM .T. CASO A INFORMAÇÃO DA SFM ESTEJA VAZIA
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

//----------------------------------------------------------------------------------------------------------------------
//SE TODOS OS CAMPOS DA SFM ESTIVEREM VAZIOS, ENTÃO IRÁ ADICIONAR E NÃO TERÁ NENHUM ENQUADRAMENTO, É UMA REGRA GENÉRICA
//----------------------------------------------------------------------------------------------------------------------
If lCLILOJA .AND. lFORLOJA .AND. lEST   	.AND. lGRTRIB  .AND. lPRODUTO .AND. lGRPROD  .AND. ;
	lPOSIPI .AND. lREFGRD  .AND. lTIPOMOV  .AND. lGRPTI  .AND. lTIPOCLI .AND. lGRPCST .AND. lORIGEM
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

	//------------------------------------------------------------
	//FAZ VERIFICAÇÃO SE AS INFORMAÇÕES DA SFM PODERÁ SER SUGERIDA
	//------------------------------------------------------------
	If (Iif(cTipoCF == 'C',lCLILOJA,lFORLOJA)).AND. lEST   .AND. lGRTRIB  .AND. lPRODUTO .AND. lGRPROD  .AND. ;
		lPOSIPI .AND. lREFGRD  .AND. Iif(cTipoCF == 'C',lTIPOMOV,.T.) .AND. lGRPTI  .AND. Iif(cTipoCF == 'C',lTIPOCLI,.T.) .AND. lGRPCST .AND. lORIGEM 
		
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
