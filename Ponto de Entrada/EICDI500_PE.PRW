#Include "Protheus.ch"
#INCLUDE "RWMAKE.CH"

/*
=====================================================================================
Programa.:              EICDI500
Autor....:              Atilio Amarilla
Data.....:              20/12/2018
Descricao / Objetivo:   PE na rotina de manutenção de Embarques
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos - GAP EIC004
Obs......:              - U_CMVEIC02() - Gravação de Lotes e informações adicionais
Alteracao:              08/11/2026 Joni - EIC03: EXEC_ESTORNO_A recusa excluir embarque com titulo INV
                        bloqueado na P55 (U_F0121610); chaveado so avisa
=====================================================================================
*/
User Function EICDI500()

Local cParam 	:= IIF(Type("PARAMIXB") == "A", PARAMIXB[1], IIF(Type("PARAMIXB") == "C", PARAMIXB, ""))
Local lRet 		:= .T.
Local aAreaWORK := ''
Local cIntFin   := ""
Local aAreaW6   := {}


MV_PAR60 += TIME() + " " + cParam + " " + Char(13) + Char(10)

If cParam == "AROTINA"
    aAdd( aRotina, { '>>> CAOA - Incluir CFOP DUIMP', "U_ZEICF028()"   ,0 ,3 } )
    aAdd( aRotina, { '>>> CAOA - Integração ASIA', "U_ZEICF022()"   ,0 ,3 } )
	aAdd( aRotina, { '>>> CAOA - Integração ASIA-FOLLOWUP', "U_ZEICF025()"   ,0 ,3 } )

ElseIf cParam == "DI500LOTES_ALT_CPOSENC"
	//If FindFunction("U_CMVEIC02")
	//	lRet := U_CMVEIC02()
	//Endif		

ElseIf cParam == "FIM_GERA_ADICOES"

	If Findfunction("U_ZEICF013")
		FWMsgRun(, {|| U_ZEICF013() }, "", "Sincronizando adições..." )
	Endif	

ElseIf cParam == "GRV_WORK_INVOICE"	

	//MsgStop("GRV_WORK_INVOICE")
	If FindFunction("U_CMVEIC03")
		lRet := U_CMVEIC03()
	Endif		
ElseIf cParam == "POS_GRAVA_TUDO" 
	IF ExistBlock("GRVDI500")
		MsgRun("Atualizando Informações Específicas de Importação CAOA","TOTVS",{|| ExecBlock("GRVDI500", .F., .F.) })
	EndIF
	If FindFunction("U_CMVEIC02")
		lRet := U_CMVEIC02()
	Endif
ElseIf cParam == "EXEC_ESTORNO_A"
	//EIC07: embarque com parcela de câmbio vinculada a Contrato FINIMP não é excluído
	If !Empty(cIntFin := U_F0108310(M->W6_HAWB))
		Help(Nil, Nil, "Contrato FINIMP", Nil, "Embarque com parcela de câmbio vinculada ao Contrato FINIMP " + cIntFin + ".",;
			1, 0, Nil, Nil, Nil, Nil, Nil, {"Desvincule as parcelas do contrato antes de excluir o embarque."})
		lSair := .T.
	EndIf
	//EIC03: embarque com titulo INV bloqueado nao e excluido; chaveado so avisa (08/11/2026)
	If Type("lSair") == "L" .And. !lSair .And. FindFunction("U_F0121610") .And. Type("M->W6_HAWB") == "C" .And. !Empty(M->W6_HAWB)
		aAreaW6 := SW6->(GetArea())
		SW6->(DbSetOrder(1))
		If SW6->(DbSeek(xFilial("SW6") + M->W6_HAWB)) .And. !U_F0121610()
			lSair := .T.
		EndIf
		RestArea(aAreaW6)
	EndIf
ElseIf cParam == "VALID_OK_PEDIDO_PLI"
    	lValidPOPLI := .T.
ElseIf cParam == "BROWSE_SELECIONA"
    If isInCallStack("EICDI503") .And. (INCLUI .Or. ALTERA)
     	AADD(aBotaoItem,{"PROC"      ,{|| Proc_Chassi() },'Procura Chassi'}) 
     	aAreaWORK	:= WORK->( GetArea() )
		WORK->( dbGoTop() )
		While WORK->( !Eof() )
			WORK->W7_XCHASSI	:= Ret_Dados(1)
			WORK->W7_XMOTOR	:= Ret_Dados(2)			
			WORK->( dbSkip() )
		EndDo
		WORK->( RestArea( aAreaWORK ) )
    EndIF
ElseIF cParam == "ADD_TB_CAMPOS"
    If isInCallStack("EICDI503") .And. (INCLUI .Or. ALTERA)
		 AADD(aTB_Campos,{"W7_XCHASSI"  ,,AVSX3("EW5_XVIN",5)})
		 AADD(aTB_Campos,{"W7_XMOTOR"  ,,AVSX3("EW5_XMOTOR",5)})
			
	EndIF
ElseIF cParam == "CARGA_PO_PLI"
	If FunName() == "EICDI503"
		//MsgStop(cParam)
	
		lInvAnt	:= .F.

	EndIf
ElseIF cParam == "TELA_SELECAO"
	If FunName() == "EICDI503"
	/*	MsgStop(cParam)
	
        oDlgSelec:nRight += 150
        @ 1.5,21 SAY "Invoice Ent." OF oPanel//STR0621 
        @ 1.5,25 MSGET cInv F3 "EW4CMV" SIZE 55,8 Picture "@!" VALID ValidInv(cInv) OF oPanel
        @ 2.5,25 LISTBOX oLbxInv VAR cInv ITEMS aInv SIZE 50,80 OF oPanel UPDATE

        lInvAnt	:= .T.
        */
	EndIf
ElseIF .F. // cParam == "BROWSE_WORK_SW9"//"GRV_WORK_ITEM"//"CRIA_VAR_MEM"
	MsgStop(cParam)

	//If FindFunction("U_CMVEIC06")
	//	lRet := U_CMVEIC06()
	//Endif		

ElseIF .F. //cParam == "VALIDA_MANUT_INV"
	MsgStop(cParam)

	MsgStop("WORK_CWV")
	dbSelectArea("WORK_CWV")
	COPY TO WORKCWV1

	MsgStop("WORK_SWV")
	dbSelectArea("WORK_SWV")
	COPY TO WORKSWV1

	MsgStop("WORK_SW8")
	dbSelectArea("WORK_SW8")
	COPY TO WORKSW81

	MsgStop("WORK_SW9")
	dbSelectArea("WORK_SW9"	)
	MsgStop(LastRec())
	MsgStop(bof())
	MsgStop(eof())
	COPY TO WORKSW91

ElseIF cParam == "VISUAL_CAMPOS"
	If isInCallStack("EICDI503")
		aAdd(aSemSX3,{"W7_XCHASSI" ,"C",AVSX3("EW5_XVIN" ,3),0}) 
		aAdd(aSemSX3,{"W7_XMOTOR" ,"C",AVSX3("EW5_XMOTOR" ,3),0}) 
	Endif
ElseIF cParam == "STRU_WORKS"
	If isInCallStack("EICDI503") .And. (INCLUI .Or. ALTERA)
		aAdd(aSemSX3SW7,{"W7_XCHASSI" ,"C",AVSX3("EW5_XVIN" ,3),0}) 
		aAdd(aSemSX3SW8,{"W7_XCHASSI" ,"C",AVSX3("EW5_XVIN" ,3),0})
		aAdd(aSemSX3SW7,{"W7_XMOTOR" ,"C",AVSX3("EW5_XMOTOR" ,3),0}) 
		aAdd(aSemSX3SW8,{"W7_XMOTOR" ,"C",AVSX3("EW5_XMOTOR" ,3),0})
		
	Endif
	
ElseIf cParam == "AADD_BROWSE_ITEM"
    If isInCallStack("EICDI503")
     	AADD(aCamposItem,{"W7_XCHASSI"  ,,AVSX3("EW5_XVIN",5)})
     	AADD(aCamposItem,{"W7_XMOTOR"  ,,AVSX3("EW5_XMOTOR",5)})
    EndIF


/* =====================================================================================
Autor....:              CAOA - Valter Carvalho
Data.....:              07/12/2020
Descricao / Objetivo:   inclusão do menu de remover todas
Solicitante:            CAOA - Montadora - Anápolis
Uso......:              ANTES_TELA_DESP
Obs......:				ponto de entrada usado ao montar a tela de despesas.	
						fonte do padrão eicdi501.prw
===================================================================================== */
ElseIf cParam == "ANTES_TELA_DESP"

	Aadd(aBotoesDesp, {"", {|| zRemoveDesp()}, " >> CAOA - Excluir Todas", " >> CAOA - Excluir Todas" }    )

/* =====================================================================================
Autor....:              CAOA - Valter Carvalho
Data.....:              07/12/2020
Descricao / Objetivo:   Efetua ajuste do campo integra financeiro para respeitar o campo  YB_XINTFIN
Solicitante:            CAOA - Montadora - Anápolis
Uso......:              ANTES_TELA_DESP
Obs......:				ponto de entrada usado ao montar a tela de despesas.	
						fonte do padrão eicdi501.prw
===================================================================================== */
ElseIf cParam == "TELA_TOTAIS_DESP"

	TRB->(DbGoTop())

	While TRB->(Eof()) = .F.
		cIntFin := Posicione("SYB", 1, XFilial("SYB") + WD_DESPESA, "YB_XINTFIN")	
		
		If Empty(cIntFin) = .T. // se não for preenchido, então não faço nada
			TRB->(DbSkip())
			Loop
		End		

		RecLock("TRB", .F.)
		TRB->WD_GERFIN := cIntFin
		TRB->(MsUnlock())
		TRB->(DbSkip())
	EndDo

	TRB->(DbGoTop())

ElseIf cParam == "INV_CARREGA_SW8"
	Work_SW8->W8_XCASE:= SW8->W8_XCASE
	Work_SW8->W8_XLOTE:= SW8->W8_XLOTE
	Work_SW8->W8_XCONT:= SW8->W8_XCONT

ElseIf cParam == "MANUT_SW9"
	If Type("nTipoW9Manut") == "N"
		If nTipoW9Manut == 2 .Or. nTipoW9Manut == 3
			If FwIsInCallStack("EICDI501") .Or. FwIsInCallStack("EICDI502")
				If FindFunction("U_F0121610") .And. !U_F0121610()
					lSair := .T.
				EndIf
			EndIf
		EndIf
	EndIf

ElseIf cParam == "ENCHOICE_ITENS"
	If Type("oMark") == "O"
		If FwIsInCallStack("EICDI501") .Or. FwIsInCallStack("EICDI502")
			oMark:bAval := {|x| EIC500Mark(x)}
		EndIf
	EndIf
EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Mark
Executa o desmarque padrao do item. Se o usuario confirmar a invoice
e a P55 bloquear, devolve a work ao estado anterior.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param x, variant, foco recebido pelo browse
@return nil
/*/
//-------------------------------------------------------------------
Static Function EIC500Mark(x)
	Local oFoco
	Local lMarc := .F.
	Local lInv := .F.
	Local lMsg := .F.
	Local lTemMsg := .F.
	Local nRecW := 0
	Local nPeso := 0
	Local nLenD := 0
	Local nOrd7 := 0
	Local nRec7 := 0
	Local nOrd8 := 0
	Local nRec8 := 0
	Local nOrd9 := 0
	Local nRec9 := 0
	Local cFil8 := ""
	Local cFil9 := ""
	Local cAdic := ""
	Local aCpoW := {}
	Local aSw8 := {}
	Local aSw9 := {}
	Local aFoto := {}

	oFoco := GetFocus()

	If Select("WORK") > 0
		If FwIsInCallStack("EICDI501") .Or. FwIsInCallStack("EICDI502")
			lMarc := Work->WKFLAG
			lInv := (Work->WKDISPINV # Work->WKQTDE)
		EndIf
	EndIf

	If lMarc .And. lInv
		nRecW := Work->(RecNo())
		aCpoW := EIC500Cpo("WORK")
		If Type("W6_PESOL") == "N"
			nPeso := M->W6_PESOL
		EndIf
		If Type("W6_ADICAOK") == "C"
			cAdic := M->W6_ADICAOK
		EndIf
		If Type("aDesmarc") == "A"
			nLenD := Len(aDesmarc)
		EndIf
		lTemMsg := (Type("lMsgEnv") == "L")
		If lTemMsg
			lMsg := lMsgEnv
		EndIf
		If Select("SW7") > 0
			nOrd7 := SW7->(IndexOrd())
			nRec7 := SW7->(RecNo())
		EndIf
		aFoto := EIC500Cap()
		aSw8 := aFoto[1]
		aSw9 := aFoto[2]
		If Select("WORK_SW8") > 0
			cFil8 := Work_SW8->(DbFilter())
			nOrd8 := Work_SW8->(IndexOrd())
			nRec8 := Work_SW8->(RecNo())
		EndIf
		If Select("WORK_SW9") > 0
			cFil9 := Work_SW9->(DbFilter())
			nOrd9 := Work_SW9->(IndexOrd())
			nRec9 := Work_SW9->(RecNo())
		EndIf
	EndIf

	DI500MarkItem()

	If lMarc .And. lInv .And. nRecW > 0 .And. Select("WORK") > 0
		DbSelectArea("WORK")
		Work->(DbGoTo(nRecW))
		If Work->(RecNo()) == nRecW .And. !Work->WKFLAG
			If FindFunction("U_F0121610") .And. !U_F0121610()
				EIC500Put("WORK", nRecW, .F., aCpoW)
				EIC500Res("WORK_SW8", aSw8)
				EIC500Res("WORK_SW9", aSw9)
				If Type("W6_PESOL") == "N"
					M->W6_PESOL := nPeso
				EndIf
				If Type("W6_ADICAOK") == "C"
					M->W6_ADICAOK := cAdic
				EndIf
				If Type("aDesmarc") == "A"
					If Len(aDesmarc) > nLenD
						aSize(aDesmarc, nLenD)
					EndIf
				EndIf
				If lTemMsg
					lMsgEnv := lMsg
				EndIf
				If nOrd7 > 0 .And. Select("SW7") > 0
					SW7->(DbSetOrder(nOrd7))
					SW7->(DbGoTo(nRec7))
				EndIf
				If Select("WORK_SW8") > 0
					EIC500Fil("WORK_SW8", cFil8, nOrd8, nRec8)
				EndIf
				If Select("WORK_SW9") > 0
					EIC500Fil("WORK_SW9", cFil9, nOrd9, nRec9)
				EndIf
				Work->(DbGoTo(nRecW))
				If Type("oMark") == "O"
					oMark:oBrowse:Refresh()
				EndIf
			EndIf
		EndIf
	EndIf

	aCpoW := aSize(aCpoW, 0)
	aSw8 := aSize(aSw8, 0)
	aSw9 := aSize(aSw9, 0)
	aFoto := aSize(aFoto, 0)

	If ValType(oFoco) == "O"
		SetFocus(oFoco)
	EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Cap
Copia as linhas da work da invoice ligadas ao item posicionado.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@return array, linhas da SW8 e da SW9
/*/
//-------------------------------------------------------------------
Static Function EIC500Cap()
	Local aArea := GetArea()
	Local aSw8 := {}
	Local aSw9 := {}
	Local cForn := ""
	Local cLoja := ""
	Local cPo := ""
	Local cPos := ""
	Local cPgi := ""
	Local cInv := ""
	Local cChave := ""
	Local cFil8 := ""
	Local nOrd8 := 0
	Local nRec8 := 0
	Local nOrd9 := 0
	Local nRec9 := 0
	Local nI := 0

	If Select("WORK") == 0
		RestArea(aArea)
		Return {aSw8, aSw9}
	EndIf

	cForn := Work->WKFORN
	cLoja := Work->W7_FORLOJ
	cPo := Work->WKPO_NUM
	cPos := Work->WKPOSICAO
	cPgi := Work->WKPGI_NUM

	If Select("WORK_SW8") > 0
		cFil8 := Work_SW8->(DbFilter())
		nOrd8 := Work_SW8->(IndexOrd())
		nRec8 := Work_SW8->(RecNo())
		Work_SW8->(DbClearFilter())
		Work_SW8->(DbGoTop())
		While Work_SW8->(!Eof())
			If Work_SW8->WKFORN == cForn .And. Work_SW8->W8_FORLOJ == cLoja .And. ;
				Work_SW8->WKPO_NUM == cPo .And. Work_SW8->WKPOSICAO == cPos .And. ;
				Work_SW8->WKPGI_NUM == cPgi
				aAdd(aSw8, { Work_SW8->(RecNo()), Work_SW8->(Deleted()), EIC500Cpo("WORK_SW8"), Work_SW8->WKINVOICE })
			EndIf
			Work_SW8->(DbSkip())
		EndDo
		EIC500Fil("WORK_SW8", cFil8, nOrd8, nRec8)
	EndIf

	If Select("WORK_SW9") > 0 .And. Len(aSw8) > 0
		nOrd9 := Work_SW9->(IndexOrd())
		nRec9 := Work_SW9->(RecNo())
		Work_SW9->(DbSetOrder(1))
		For nI := 1 To Len(aSw8)
			cInv := aSw8[nI][4]
			cChave := cInv + cForn + cLoja
			If Type("W6_HAWB") == "C"
				cChave += M->W6_HAWB
			EndIf
			If Work_SW9->(MsSeek(cChave))
				If aScan(aSw9, {|x| x[1] == Work_SW9->(RecNo()) }) == 0
					aAdd(aSw9, { Work_SW9->(RecNo()), Work_SW9->(Deleted()), EIC500Cpo("WORK_SW9") })
				EndIf
			EndIf
		Next
		Work_SW9->(DbSetOrder(nOrd9))
		Work_SW9->(DbGoTo(nRec9))
	EndIf

	RestArea(aArea)

Return {aSw8, aSw9}

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Res
Devolve as linhas copiadas para a work.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param cAlias, character, work que recebe a copia
@param aLinhas, array, copia com recno, deletado e campos
/*/
//-------------------------------------------------------------------
Static Function EIC500Res(cAlias, aLinhas)
	Local nI := 0

	For nI := 1 To Len(aLinhas)
		If Len(aLinhas[nI]) >= 3
			EIC500Put(cAlias, aLinhas[nI][1], aLinhas[nI][2], aLinhas[nI][3])
		EndIf
	Next

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Cpo
Le os campos do alias posicionado.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param cAlias, character, alias aberto
@return array, valores dos campos
/*/
//-------------------------------------------------------------------
Static Function EIC500Cpo(cAlias)
	Local aCpo := {}
	Local nI := 0
	Local nQtd := 0

	If Select(cAlias) == 0
		Return aCpo
	EndIf

	nQtd := (cAlias)->(FCount())
	For nI := 1 To nQtd
		aAdd(aCpo, (cAlias)->(FieldGet(nI)))
	Next

Return aCpo

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Put
Grava a copia de volta no registro.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param cAlias, character, alias aberto
@param nRec, numeric, recno da linha
@param lDel, logical, registro estava deletado
@param aCpo, array, valores dos campos
/*/
//-------------------------------------------------------------------
Static Function EIC500Put(cAlias, nRec, lDel, aCpo)
	Local nI := 0

	If Select(cAlias) == 0 .Or. nRec <= 0
		Return Nil
	EndIf

	DbSelectArea(cAlias)
	(cAlias)->(DbGoTo(nRec))
	If (cAlias)->(RecNo()) <> nRec
		Return Nil
	EndIf
	If (cAlias)->(Deleted()) .And. !lDel
		(cAlias)->(DbRecall())
	EndIf
	For nI := 1 To Len(aCpo)
		If nI <= (cAlias)->(FCount())
			(cAlias)->(FieldPut(nI, aCpo[nI]))
		EndIf
	Next

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC500Fil
Restaura ordem, filtro e registro da work.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param cAlias, character, alias aberto
@param cFil, character, filtro anterior
@param nOrd, numeric, ordem anterior
@param nRec, numeric, recno anterior
/*/
//-------------------------------------------------------------------
Static Function EIC500Fil(cAlias, cFil, nOrd, nRec)
	Local bFil

	If Select(cAlias) == 0
		Return Nil
	EndIf

	DbSelectArea(cAlias)
	(cAlias)->(DbSetOrder(nOrd))
	If Empty(cFil)
		(cAlias)->(DbClearFilter())
	Else
		bFil := &("{|| " + cFil + "}")
		(cAlias)->(DbSetFilter(bFil, cFil))
	EndIf
	If nRec > 0
		(cAlias)->(DbGoTo(nRec))
	EndIf

Return Nil


Static Function Ret_Dados(nTipo)

Local cRet := ''
Local aAreaSW3	:= SW3->( GetArea() )

SW3->(DbSetOrder(8))
IF SW3->(DbSeek(xFilial("SW3")+PADR(Work->WKPO_NUM,TAMSX3('W3_PO_NUM')[1])+Work->WKPOSICAO))              
   	IF nTipo == 1
     	cRet := SW3->W3_XVIN
    ElseIf nTipo == 2
     	cRet := SW3->W3_XMOTOR
    EndIF
EndIF
SW3->( RestArea( aAreaSW3 ) )

Return cRet
********************************************************************************************************************8
Static Function Proc_Chassi
Local aParambox	  := {}                 
Local aRet        := {}                                                                                    
Local nRecWork    := WORK->(Recno())
 

AAdd(aParamBox, {1, "Chassi:"      ,Space(TamSx3('W3_XVIN')[01]) , "@!","" ,"","", 070, .T.	})
IF ParamBox(aParambox, "Procura Chassi"	, @aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
    WORK->(dbGoTop())
    While WORK->(!EOF())
        IF Alltrim(MV_PAR01) $ WORK->W7_XCHASSI
            nRecWork  := WORK->(Recno())
            Exit
        EndIF
        WORK->(dbSkip())
    End
    WORK->(dbGoto(nRecWork))
    oMark:oBrowse:Refresh()
EndIF
Return


/* =====================================================================================
Programa.:              zRemoveDesp
Autor....:              CAOA - Valter Carvalho
Data.....:              05/11/2020
Descricao / Objetivo:   Efetua o preenchimento dos titulos das despesas do embarque
Uso......:              
===================================================================================== */
Static Function zRemoveDesp()
	Local cErr  := ""

	//Verifica nota
	DbSelectArea("SF1")
	SF1->(DbSetOrder(5))
	IF SF1->(DBSEEK(xFilial() + SW6->W6_HAWB))
		cErr += ' Existe nota fiscal para esse embarque: <font color="RED">' + Alltrim(SF1->F1_SERIE) + '-' + SF1->F1_DOC + '</font>' + CRLF 
	ENDIF
	SF1->(DbCloseArea())

	SE2->(DbSetOrder(1))

	// Verificar se ha titulo de despesa ja baixado
	TRB->(DbGoTop())
	While TRB->(Eof()) = .F.

		// Despesas que não são removiveis
		If TRB->WD_DESPESA $ "101|102"
			TRB->(DbSkip())
			Loop
		EndIf	

		// verifica se tem titulo baixado
		If Empty(TRB->(TRB->WD_DOCTO)) = .F.
			If Empty(Posicione("SE2", 1, Xfilial("SE2") + TRB->WD_PREFIXO + TRB->WD_DOCTO, "E2_BAIXA")) = .F.
				cErr += 'Despesa <font color="RED">' + TRB->WD_DESPESA + " " + TRB->WD_DESCDES + "</font> tem titulo baixado." + CRLF	
			EndIf
		EndIf

        IF AvFlags("EIC_EAI") 
        	IF !EMPTY(TRB->WD_CODINT) .AND. TRB->WD_BASEADI == '1' .AND. TRB->WD_PAGOPOR == '1'

				IF !EMPTY(TRB->WD_CTRFIN1) .AND.  !EMPTY(TRB->WD_CTRFIN2)
					cErr += 'Despesa ' + TRB->WD_DESPESA + " " + TRB->WD_DESCDES + " Esta despesa foi compensada com adiantamento ao despachante. Para excluí-la é necessário cancelar a Prestação de Contas." + CRLF
				ENDIF

				IF (EMPTY(TRB->WD_CTRFIN1) .AND.  EMPTY(TRB->WD_CTRFIN2)) .OR.  (!EMPTY(TRB->WD_CTRFIN1) .AND.  EMPTY(TRB->WD_CTRFIN2))
					If MsgYesNo("Esta é uma despesa base de adiantamento e sua exclusão, possivelmente, deixará saldo do adiantamento realizado ao despachante. Deseja prosseguir?.") = .F.
						cErr += 'Despesa <font color="RED">' + TRB->WD_DESPESA + " " + TRB->WD_DESCDES + "</font> Esta despesa foi compensada com adiantamento ao despachante. Para excluí-la é necessário cancelar a Prestação de Contas." + CRLF
					ENDIF
				ENDIF
	        ENDIF
    	ENDIF
		TRB->(DbSkip())
	EndDo

	If Empty(cErr) = .F.
		ApMsgInfo("Inconsistência na remoção das despesas:" + CRLF + cErr, "PE_EICDI500")	
		TRB->(DbGoTop())		
		Return	
	EndIf

	If MsgYesNo("Deseja remover as despesas do embarque?","PE_EICDI500") = .F.
		TRB->(DbGoTop())		
		Return	
	EndIf

	// Se não deu erro de validação
	TRB->(DbGoTop())
	While TRB->(Eof()) = .F.
		// Despesas que não são removiveis
		If TRB->WD_DESPESA $ "101|102"
			TRB->(DbSkip())
			Loop
		EndIf	

		// Eetue a remoção do registro da swd
		SWD->(dbGoto(TRB->Recno))
		RecLock("SWD", .F. )
		SWD->(DbDelete())
		MsUnlock()

		// Remova da se2
		If Empty(TRB->(TRB->WD_DOCTO)) = .F.
			If SE2->(DbSeek(Xfilial("SE2") + TRB->WD_PREFIXO + TRB->WD_DOCTO)) = .T.
				RecLock("SE2", .F.)
				SE2->(DbDelete())
				MsUnlock()
			EndIf	
		EndIf

		// Remover a TRB
		RecLock("TRB", .F.)
		TRB->(DbDelete())
		MsUnlock()

		TRB->(DbSkip())
	EndDo

	TRB->(DbGoTop())
Return

