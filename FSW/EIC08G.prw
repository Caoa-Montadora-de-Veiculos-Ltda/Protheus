
#INCLUDE "Totvs.ch"
#INCLUDE "Protheus.ch"
#INCLUDE "Topconn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO ASSOCIACAO EM MASSA DE PO'S NA CARTDA DE CREDITO (EICLC100)
*/

#DEFINE _ENTER CHR(13)+CHR(10)


//Funcao para associar PO's em massa
User Function EIC08G()

    //MsAdvSize() - 1 -> Linha inicial área trabalho.       | _aSize[1] = 0
    //MsAdvSize() - 2 -> Coluna inicial área trabalho.      | _aSize[2] = 30
    //MsAdvSize() - 3 -> Linha final área trabalho.         | _aSize[3] = 953
    //MsAdvSize() - 4 -> Coluna final área trabalho.        | _aSize[4] = 450
    //MsAdvSize() - 5 -> Coluna final dialog (janela).      | _aSize[5] = 1906
    //MsAdvSize() - 6 -> Linha final dialog (janela).       | _aSize[6] = 900
    //MsAdvSize() - 7 -> Linha inicial dialog (janela).     | _aSize[7] = 0
    Local _aSize := MsAdvSize(.T.)
    Local nAltura := _aSize[6]
    Local nLargura := _aSize[5]
    Local nTamV := _aSize[4]
    Local nTamH := _aSize[3] 

	//Variaveis Locais
	Local cNmuLC := SWC->WC_LC_NUM
	
	Private aDadosPO := {}
	Private aBkpDados := {}
	Private nValor := 0

	//MARCADORES
	Private _oOk 		 := LoadBitmap( GetResources(), "LBOK" )
	Private _oNo 		 := LoadBitmap( GetResources(), "LBNO" )

    //Fontes
    Private    cFontUti   := "Tahoma"
    Private    oFontSub   := TFont():New(cFontUti,,-20)

    //Objetos
    Private oDlgAssoc
	Private oLbxPO
	Private oVar02

	aDadosPO := fGetDadosPO()
	aBkpDados := aClone(aDadosPO)

	IF fValidTit() //VALIDA SE A CARTA ORIGEM POSSUI TITULO GERADO.

		oDlgAssoc := TDialog():New(0,0,nAltura,nLargura,'CAOA - Associacao em Massa',,,,nOr(WS_VISIBLE,WS_POPUP),,,,,.T.,,,,,,.F.)        
			
			@ 005, 003 SAY "CAOA | "                       		SIZE 200, 030 FONT oFontSub OF oDlgAssoc COLORS RGB(149,179,215) PIXEL
			@ 005, 040 SAY " Associacao em Massa "     			SIZE 200, 030 FONT oFontSub OF oDlgAssoc COLORS RGB(031,073,125) PIXEL

			@ 030, 010 SAY oTit01 PROMPT "Carta de Credito "	SIZE 070, 020 OF oDlgAssoc PIXEL
			@ 027, 055 MSGET oVar01 VAR cNmuLC             	 	SIZE 050, 011 PIXEL OF oDlgAssoc WHEN .F. Picture "@!"

			@ 030, 125 SAY oTit01 PROMPT "Valor Total " 		SIZE 070, 020 OF oDlgAssoc PIXEL
			@ 027, 165 MSGET oVar02 VAR nValor             		SIZE 050, 011 PIXEL OF oDlgAssoc WHEN .F. Picture "@E 9,999,999,999,999.99 "

			@ 045,005 LISTBOX oLbxPO FIELDS HEADER " ","Filial","No.P.O.","DataP.O.","DtImport.","Cod.Forneced","Loja","Moeda","Valor","Origem","Destino","Cond.Pagto ","Dias.Pagto ","No.Proforma","DtProforma" SIZE nTamH-5,nTamV-65 OF oDlgAssoc PIXEL ON DBLCLICK(fMarcaBox())

			oLbxPO:SetArray( aDadosPO )
			oLbxPO:bLine := {|| {Iif(aDadosPO[oLbxPO:nAt,01],_oOk,_oNo),aDadosPO[oLbxPO:nAt,02],aDadosPO[oLbxPO:nAt,03],aDadosPO[oLbxPO:nAt,04],aDadosPO[oLbxPO:nAt,05],aDadosPO[oLbxPO:nAt,06],aDadosPO[oLbxPO:nAt,07],aDadosPO[oLbxPO:nAt,08],aDadosPO[oLbxPO:nAt,09],aDadosPO[oLbxPO:nAt,10],aDadosPO[oLbxPO:nAt,12],aDadosPO[oLbxPO:nAt,12],aDadosPO[oLbxPO:nAt,13],aDadosPO[oLbxPO:nAt,14],aDadosPO[oLbxPO:nAt,15]}}
			oLbxPO:Refresh()

			TButton():New( 027, 225 , "Filtro"		   	,oDlgAssoc,{|| fFiltro() }, 	050,011, ,,,.T.,,,,,,)
			TButton():New( 027, 285 , "Marcar Todos"   	,oDlgAssoc,{|| fAllMark(.T.) }, 050,011, ,,,.T.,,,,,,)
			TButton():New( 027, 345 , "Desmarcar Todos"	,oDlgAssoc,{|| fAllMark(.F.) }, 050,011, ,,,.T.,,,,,,)
			TButton():New( 005, (nTamH-100), "Salvar"	,oDlgAssoc,{|| fSalva()},040,015, ,,,.T.,,,,,,)
			TButton():New( 005, (nTamH-50),  "Voltar"	,oDlgAssoc,{|| oDlgAssoc:End()},040,015, ,,,.T.,,,,,,)

		ACTIVATE DIALOG oDlgAssoc CENTER

	ENDIF

Return

//VALIDA SE CARTA DE CREDITO JA POSSUI TITULOS
Static Function fValidTit()

	Local lRet := .T.
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	cQuery := " SELECT SE2.R_E_C_N_O_ AS RECNOSE2 "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
	cQuery += " WHERE 1=1 " 
	cQuery += " AND SE2.D_E_L_E_T_ 	= ' ' " 
	cQuery += " AND SE2.E2_TIPO 	= 'PR ' "
	cQuery += " AND SE2.E2_FILIAL 	= '" + SUBSTR(SWC->WC_FILIAL,1,4) + "' "
	cQuery += " AND SE2.E2_FILORIG 	= '" + SWC->WC_FILIAL + "' "
	cQuery += " AND SE2.E2_XLC 		= '" + SWC->WC_LC_NUM + "' "
	
	TCQUERY cQuery NEW ALIAS (cAlias)

	If (cAlias)->(!Eof())

		MsgInfo("Carta de Credito possui Titulo gerado. N�o poder� ser Associada PO's em massa.", "Caoa - Renovar Carta de Credito.")
		lRet := .F.

	Endif

Return lRet

//Funcao para marcar o browser
Static Function fMarcaBox()

	if oLbxPO:ColPos() == 1
		aDadosPO[oLbxPO:nAt, 1] := !aDadosPO[oLbxPO:nAt, 1]
		oLbxPO:refresh()
		
		IF aDadosPO[oLbxPO:nAt, 1] = .T.
			nValor := nValor + aDadosPO[oLbxPO:nAt, 9]
			oVar02:refresh()
		ELSE
			nValor := nValor - aDadosPO[oLbxPO:nAt, 9]
			oVar02:refresh()
		ENDIF

	endif

Return

//Funcao para marcar/desmarcar totalmente o browser
Static Function fAllMark(lMark)

    Local nCont

	For nCont := 1 To Len(aDadosPO)
		IF lMark = .T.
			aDadosPO[nCont, 1] := .T.
			nValor :=  nValor + aDadosPO[nCont, 9]
			oVar02:refresh()
		ELSE
			aDadosPO[nCont, 1] := .F.
			nValor :=  nValor - aDadosPO[nCont, 9]
			oVar02:refresh()
		ENDIF
	Next

	oLbxPO:refresh()

Return

//Busca os dados do PO para montar a listagem
Static function fGetDadosPO()

	Local aRet as Array
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	cQuery := " SELECT  "
	cQuery += " SW2.W2_FILIAL	AS W2_FILIAL, "
	cQuery += " SW2.W2_PO_NUM	AS W2_PO_NUM, "
	cQuery += " SW2.W2_PO_DT	AS W2_PO_DT, "
	cQuery += " SW2.W2_DT_IMP	AS W2_DT_IMP, "
	cQuery += " SW2.W2_FORN		AS W2_FORN, "
	cQuery += " SW2.W2_FORLOJ	AS W2_FORLOJ, "
	cQuery += " SW2.W2_FOB_TOT	AS W2_FOB_TOT, "
	cQuery += " SW2.W2_MOEDA	AS W2_MOEDA, "
	cQuery += " SW2.W2_ORIGEM  	AS W2_ORIGEM, "
	cQuery += " SW2.W2_DEST    	AS W2_DEST, "
	cQuery += " W2_COND_PA  	AS W2_COND_PA, "
	cQuery += " W2_DIAS_PA  	AS W2_DIAS_PA, "
	cQuery += " SW2.W2_NR_PRO  	AS W2_NR_PRO, "
	cQuery += " SW2.W2_DT_PRO 	AS W2_DT_PRO, "
	cQuery += " SW2.R_E_C_N_O_  AS RECNOSW2 "
	cQuery += " FROM " + RetSqlName("SW2") + " SW2 "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SW2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SW2.W2_FILIAL = '"+SWC->WC_FILIAL+"' "
	cQuery += " AND NOT EXISTS (SELECT SYH.YH_PO_GI FROM SYH010 SYH WHERE 1=1 AND SYH.D_E_L_E_T_ = ' ' AND SYH.YH_FILIAL = SW2.W2_FILIAL AND SYH.YH_PO_GI = SW2.W2_PO_NUM)  "

	TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
		
		aRet := {}
		
		While (cAlias)->(!Eof())

			//aadd(aRet, {.F.,(cAlias)->W2_FILIAL,(cAlias)->W2_PO_NUM,Substr((cAlias)->W2_PO_DT,7,2) + "/" + Substr((cAlias)->W2_PO_DT,5,2) + "/" + Substr((cAlias)->W2_PO_DT,1,4),Substr((cAlias)->W2_DT_IMP,7,2) + "/" + Substr((cAlias)->W2_DT_IMP,5,2) + "/" + Substr((cAlias)->W2_DT_IMP,1,4),(cAlias)->W2_FORN,(cAlias)->W2_FORLOJ,(cAlias)->W2_MOEDA,Alltrim(Transform((cAlias)->W2_FOB_TOT,"@E 999,999,999.99")),(cAlias)->W2_ORIGEM,(cAlias)->W2_DEST,(cAlias)->W2_COND_PA,(cAlias)->W2_DIAS_PA,(cAlias)->W2_NR_PRO,(cAlias)->W2_DT_PRO,(cAlias)->RECNOSW2})
			aadd(aRet, {.F.,(cAlias)->W2_FILIAL,(cAlias)->W2_PO_NUM,Substr((cAlias)->W2_PO_DT,7,2) + "/" + Substr((cAlias)->W2_PO_DT,5,2) + "/" + Substr((cAlias)->W2_PO_DT,1,4),Substr((cAlias)->W2_DT_IMP,7,2) + "/" + Substr((cAlias)->W2_DT_IMP,5,2) + "/" + Substr((cAlias)->W2_DT_IMP,1,4),(cAlias)->W2_FORN,(cAlias)->W2_FORLOJ,(cAlias)->W2_MOEDA,(cAlias)->W2_FOB_TOT,(cAlias)->W2_ORIGEM,(cAlias)->W2_DEST,(cAlias)->W2_COND_PA,(cAlias)->W2_DIAS_PA,(cAlias)->W2_NR_PRO,(cAlias)->W2_DT_PRO,(cAlias)->RECNOSW2})

			(cAlias)->(dBskip())

		EndDo

	ELSE

		aRet := {}

		aAdd(aRet,{.F.,"","","","","","","","","","","","","",""})

	ENDIF

	(cAlias)->(DbCloseArea())

Return aRet

//Filtro da listagem
Static Function fFiltro()

	//Local aBkpDados := aDadosPO
	Local cQuery := ""
	Local cAlias := GetNextAlias()

	aDadosPO := {} //Reset da listagem

 	Pergunte("EIC08AM",.T.)

	cQuery := " SELECT "
	cQuery += " SW2.W2_FILIAL	AS W2_FILIAL, "
	cQuery += " SW2.W2_PO_NUM	AS W2_PO_NUM, "
	cQuery += " SW2.W2_PO_DT	AS W2_PO_DT, "
	cQuery += " SW2.W2_DT_IMP	AS W2_DT_IMP, "
	cQuery += " SW2.W2_FORN		AS W2_FORN, "
	cQuery += " SW2.W2_FORLOJ	AS W2_FORLOJ, "
	cQuery += " SW2.W2_FOB_TOT	AS W2_FOB_TOT, "
	cQuery += " SW2.W2_MOEDA	AS W2_MOEDA, "
	cQuery += " SW2.W2_ORIGEM  	AS W2_ORIGEM, "
	cQuery += " SW2.W2_DEST    	AS W2_DEST, "
	cQuery += " W2_COND_PA  	AS W2_COND_PA, "
	cQuery += " W2_DIAS_PA  	AS W2_DIAS_PA, "
	cQuery += " SW2.W2_NR_PRO  	AS W2_NR_PRO, "
	cQuery += " SW2.W2_DT_PRO 	AS W2_DT_PRO, "
	cQuery += " SW2.R_E_C_N_O_  AS RECNOSW2 "
	cQuery += " FROM " + RetSqlName("SW2") + " SW2 "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SW2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SW2.W2_PO_NUM >= '"+MV_PAR01+"' "
	cQuery += " AND SW2.W2_PO_NUM <= '"+MV_PAR02+"' "
	cQuery += " AND SW2.W2_PO_DT >= '"+DTOS(MV_PAR03)+"' "
	cQuery += " AND SW2.W2_PO_DT <= '"+DTOS(MV_PAR04)+"' "
	cQuery += " AND SW2.W2_FORN >= '"+MV_PAR05+"' "
	cQuery += " AND SW2.W2_FORN <= '"+MV_PAR06+"' "
	cQuery += " AND NOT EXISTS (SELECT SYH.YH_PO_GI FROM SYH010 SYH WHERE 1=1 AND SYH.D_E_L_E_T_ = ' ' AND SYH.YH_FILIAL = SW2.W2_FILIAL AND SYH.YH_PO_GI = SW2.W2_PO_NUM)  "

	TCQUERY cQuery NEW ALIAS (cAlias)

	IF (cAlias)->(!Eof())
	
		While (cAlias)->(!Eof())
	
			//aadd(aDadosPO, {.F.,(cAlias)->W2_FILIAL,(cAlias)->W2_PO_NUM,Substr((cAlias)->W2_PO_DT,7,2) + "/" + Substr((cAlias)->W2_PO_DT,5,2) + "/" + Substr((cAlias)->W2_PO_DT,1,4),Substr((cAlias)->W2_DT_IMP,7,2) + "/" + Substr((cAlias)->W2_DT_IMP,5,2) + "/" + Substr((cAlias)->W2_DT_IMP,1,4),(cAlias)->W2_FORN,(cAlias)->W2_FORLOJ,(cAlias)->W2_MOEDA,Alltrim(Transform((cAlias)->W2_FOB_TOT,"@E 999,999,999.99")),(cAlias)->W2_ORIGEM,(cAlias)->W2_DEST,(cAlias)->W2_COND_PA,(cAlias)->W2_DIAS_PA,(cAlias)->W2_NR_PRO,(cAlias)->W2_DT_PRO,(cAlias)->RECNOSW2})
			aadd(aDadosPO, {.F.,(cAlias)->W2_FILIAL,(cAlias)->W2_PO_NUM,Substr((cAlias)->W2_PO_DT,7,2) + "/" + Substr((cAlias)->W2_PO_DT,5,2) + "/" + Substr((cAlias)->W2_PO_DT,1,4),Substr((cAlias)->W2_DT_IMP,7,2) + "/" + Substr((cAlias)->W2_DT_IMP,5,2) + "/" + Substr((cAlias)->W2_DT_IMP,1,4),(cAlias)->W2_FORN,(cAlias)->W2_FORLOJ,(cAlias)->W2_MOEDA,(cAlias)->W2_FOB_TOT,(cAlias)->W2_ORIGEM,(cAlias)->W2_DEST,(cAlias)->W2_COND_PA,(cAlias)->W2_DIAS_PA,(cAlias)->W2_NR_PRO,(cAlias)->W2_DT_PRO,(cAlias)->RECNOSW2})
			
			(cAlias)->(dBskip())

		EndDo

	ELSE

		//aDadosPO := aBkpDados
		aadd(aDadosPO, {.F.,"","", "  /  /    " ,"","","",0,"","","","","","",0})

	ENDIF

	(cAlias)->(DbCloseArea())

	oLbxPO:SetArray( aDadosPO )
	oLbxPO:bLine := {|| {Iif(aDadosPO[oLbxPO:nAt,01],_oOk,_oNo),aDadosPO[oLbxPO:nAt,02],aDadosPO[oLbxPO:nAt,03],aDadosPO[oLbxPO:nAt,04],aDadosPO[oLbxPO:nAt,05],aDadosPO[oLbxPO:nAt,06],aDadosPO[oLbxPO:nAt,07],aDadosPO[oLbxPO:nAt,08],aDadosPO[oLbxPO:nAt,09],aDadosPO[oLbxPO:nAt,10],aDadosPO[oLbxPO:nAt,12],aDadosPO[oLbxPO:nAt,12],aDadosPO[oLbxPO:nAt,13],aDadosPO[oLbxPO:nAt,14],aDadosPO[oLbxPO:nAt,15]}}
	oLbxPO:Refresh()

Return

//Salva e grava o vinculo do PO com a carta
Static Function fSalva()
	
	Local nI := 1

	IF nValor > SWC->WC_PER_FOB
		MsgInfo("Valores ultrapassam o saldo da carta." + _ENTER + _ENTER + "Saldo: " + Alltrim(Transform(SWC->WC_PER_FOB,"@E 999,999,999.99")) + _ENTER + "Valor Marcado: " + Alltrim(Transform(nValor,"@E 999,999,999.99")), "Caoa - Associacao em Massa")
		Return
	ENDIF

	For nI := 1 to Len(aDadosPO)
		
		IF aDadosPO[nI][1] = .T. // .T. = MARCADO
			
			RecLock("SYH", .T.)
				SYH->YH_FILIAL	:= SWC->WC_FILIAL
				SYH->YH_LC_NUM	:= SWC->WC_LC_NUM
				SYH->YH_PO_GI	:= Alltrim(aDadosPO[nI][3])
			SYH->(MsUnlock())

		ENDIF

	Next nI

	//ATUALIZA OS DADOS DA CARTA APOS VINCULO REALIZADO
	RecLock("SWC", .F.)
		SWC->WC_VLR_ABE	:= SWC->WC_VLR_ABE + nValor
		SWC->WC_PER_FOB	:= SWC->WC_VLRCART - (SWC->WC_VLR_ABE + nValor) 
	SWC->(MsUnlock())

	MsgInfo("PO's vinculados com sucesso.", "Caoa - Associacao em Massa")
	oDlgAssoc:End()

	//AADD(aCampos,"W3_PO_NUM")
	//AADD(aCampos,"W5_PGI_NUM")
	//AADD(aCampos,"WP_REGIST")
	//AADD(aCampos,"W4_PGI_DT")
	//AADD(aCampos,"WC_VLR_ABE") // ESSE
	//AADD(aCampos,"WC_PER_FOB") //EESSE
	//AADD(aCampos,"W4_INLAND")
	//AADD(aCampos,"W4_PACKING")
	//AADD(aCampos,"W4_FRETEIN")
	//AADD(aCampos,"W4_DESCONT")
	//AADD(aCampos,"W2_OUT_DES")
	//AADD(aCampos,"W2_COND_PA")
	//AADD(aCampos,"W2_DIAS_PA")
	//AADD(aCampos,"WB_PGTANT") //VERIFICAR ESSE

Return
