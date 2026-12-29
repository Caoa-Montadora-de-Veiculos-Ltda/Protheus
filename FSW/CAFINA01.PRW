#include "totvs.ch"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FIVEWIN.CH"
#INCLUDE "RWMAKE.CH"
#include 'parmtype.ch'
#include "Fileio.ch"
//-------------------------------------------------------------------
/*/{Protheus.doc} CAFINA01
Tela Principal do Cockpit de Pagamentos.
Centraliza a gestão de borderôs, permitindo visualização, liberação,
aprovação e rejeição de pagamentos, com filtros por grupo, data e status.

@type User Function
@author João Victor Guimarães / Rodrigo Salomão / Wanderley M Silva
@since 15/12/2024
@version 2.0
/*/
//-------------------------------------------------------------------
#Define STR_PULA			Chr(13)+Chr(10)		//Pula linha

User Function CAFINA01()

	Local _stru    := {}
	Local _stru2   := {}
	Local aCpoBro  := {}
	Local oButton1
	Local lBtCNAB  := (Alltrim(UsrRetName(RetCodUsr())) $ SuperGetMV("COA_BTCNAB", .F., ""))

	Local cGrpLib  := SuperGetMV("CA_GRPLIBE", .F., "") // Grupo de Liberação (Diretoria)
	Local lRejDir  := SuperGetMV("COA_REJDIR", .F., .F.)
	Local cCodUsr  := RetCodUsr()

	// --- CÁLCULO DE DIMENSÕES (CORREÇÃO DE COORDENADAS) ---
	// aSize[1]=Esq, aSize[5]=Dir, aSize[6]=Baixo, aSize[7]=Topo Ajustado
	Local aSize     := MsAdvSize()

	// Altura Útil (Interna) = Fundo absoluto - Topo absoluto
	Local nAltTela  := aSize[6] / 2

	// Largura Útil (Interna) = Direita absoluta - Esquerda absoluta
	Local nLarTela  := aSize[5] / 2

	// Definições de Layout
	Local nMargem   := 5
	Local nAltCab   := 75  // Altura fixa do Cabeçalho
	Local nAltRod   := 40  // Altura reservada para Botões no rodapé

// Calcula altura restante para os grids e divide por 2
	Local nAltGrid  := (nAltTela - nAltCab - nAltRod - 15) / 2

	//Local nMeioTela := (nLarTela / 2) - nMargem
	Local nColTot := (nLarTela * 0.60) + 15 // Coluna base para os totais
	Local nLinBtn := nAltTela - 25 // Posição Y dos botões (Rodapé)
	// Posição X base para os totais
	Private oTmpTab1
	Private oTmpTab2
	Private oTmpTab3
	Private oTmpTab4

	Private lIsDirector := (cCodUsr $ cGrpLib)

	Private _stru1 := {}

	Private oGetNFor
	Private oGetNLoja

	Private oGetFor
	Private oGetLoja
	Private oGetVenct
	Private oSayVenct
	Private oGetVenc1
	Private oSayVenc1

	Private oGetEntrt
	Private oSayEntrt
	Private oGetEntr1
	Private oSayEntr1

	Private oSayFor
	Private oSayNew

	Private oSayTot
	Private oSayDsc
	Private oSayAcr
	Private oSaySal

	Private oSayBanco
	Private oGetBanco
	Private oSayAgenc
	Private oGetAgenc
	Private oSayConta
	Private oGetConta
	Private oSayNatur
	Private oGetNatur

	//apresentação dos Totais
	Private oSayVlr
	Private oSayVbr
	Private oSayQtd
	Private oSayQbr

	Static oDlg

	Private lInverte  := .F.
	Private cMark     := GetMark()
	Private cMark1    := GetMark()
	Private cMark2    := GetMark()
	Private _oMark
	Private _oMark2
	Private _oMark3
	Private cLoja     := space(tamsx3("A1_LOJA")[1])

	Private cCodGrp   := Space(02)
	Private cCodEmp   := FWCodEmp()
	Private dBordero  := space(6)
	Private aBordero  := "ZZZZZZ"
	Private dDtpgftd  := CtoD("//")
	Private dDtpgfta  := CtoD("//")

	Private dDtPgto   := Date()

	//VISUALIZAÇÃO DE TOTAIS
	Private nQtdpBor  := 0 //Quantidade de Borderôs Pendentes
	Private nQtdprBor := 0 //Quantidade de Borderôs Pré-Aprovados
	Private nQtdaBor  := 0 //Quantidade de Borderôs Aprovados
	Private nQtdrBor  := 0 ////Quantidade de Borderôs Rejeitados

	Private nTotpBor  := "0,00" // Montante de Borderôs Pendentes
	Private nTotprBor := "0,00" // Montante de Borderôs Pré-Aprovados
	Private nTotaBor  := "0,00" // Montante de Borderôs Aprovados
	Private nTotrBor  := "0,00" // Montante de Borderôs Rejeitados
	Private nTotab    := "0,00" // Montante de Totais

	Private cTotpBor  := ""
	Private cTotprBor := ""
	Private cTotaBor  := ""

	Private aCores     := {}
	Private _pEsc      := .t.
	Private lOnlyDir   := .F.

	//Estrutura Primeiro Grid
	AADD(_stru2,{ "OK"      	,"C",02	,0})
	AADD(_stru2,{ "E2_CEMP"     ,"C",04	,0})
	AADD(_stru2,{ "E2_FILIAL"	,"C",10	,0})
	AADD(_stru2,{ "E2_EMPRE"	,"C",25	,0})
	AADD(_stru2,{ "E2_CNPJ"	    ,"C",14	,0})
	AADD(_stru2,{ "E2_QTDTIT"	,"N",06	,0})
	AADD(_stru2,{ "E2_MONT"		,"N",12	,2})
	AADD(_stru2,{ "E2_BLANK"	,"C",20	,0})

	U_CriaTabelaTemp(@oTmpTab1, "TTG", _stru2, Nil)

	//Estrutura do Segundo Grid
	AADD(_stru1,{ "OK"        	,"C",02	,0})
	AADD(_stru1,{ "E2_FILIAL"	,"C",06	,0})
	AADD(_stru1,{ "E2_FILORIG"	,"C",10	,0})
	AADD(_stru1,{ "E2_NUMBOR"	,"C",06	,0})
	AADD(_stru1,{ "E2_QTDTI"	,"N",04	,0})
	AADD(_stru1,{ "E2_SALDBOR"  ,"N",12	,2})
	AADD(_stru1,{ "EA_APROVAC"  ,"C",01	,0})
	AADD(_stru1,{ "EA_PORTADO"  ,"C",03	,0})
	AADD(_stru1,{ "EA_AGEDEP"   ,"C",05	,0})
	AADD(_stru1,{ "EA_NUMCON"   ,"C",14	,0})
	AADD(_stru1,{ "EA_DESCSTA"  ,"C",40	,0})
	AADD(_stru1,{ "EA_BLANK"	,"C",20	,0})
	U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, {{"E2_FILIAL","E2_NUMBOR"}})

	//Estrutura do Terceiro Grid
	AADD(_stru,{ "OK"        	,"C",02	,0})
	AADD(_stru,{ "EA_APROVAC"   ,"C",01	,0})
	AADD(_stru,{ "EA_CONT"		,"N",12	,0})
	AADD(_stru,{ "E2_SDEMP"  	,"N",13	,2}) //AADD(_stru,{ "E2_SDEMP"  	,"N",12	,2})
	AADD(_stru,{ "E2_BLANK"	    ,"C",20	,0})
	U_CriaTabelaTemp(@oTmpTab3, "TTG3", _stru, Nil)

	//Define quais colunas (campos da TTG3) serao exibidas na MsSelect
	aCpoBro	:= {;
		{ "OK"			,, ""       		,"@!"},;
		{ "E2_CEMP"		,, "Cod.Empresa"    ,"@!"},;
		{ "E2_EMPRE"	,, "Empresa"        ,"@!"},;
		{ "E2_CNPJ"	    ,, "CNPJ"           ,PesqPict("SA2","A2_CGC")},; //
	{ "E2_QTDTIT"  ,, "Qtd.Titulos"	,"@!"},;
		{ "E2_MONT"  	,, "Montante"  		,"@E 9,999,999,999.99"},;
		{ "E2_BLANK"  	,, ""        		,"@!"}}

	aCpoBro1	:= {;
		{ "OK"			,, ""       		,"@!"},;
		{ "E2_FILIAL"	,, "Cod.Filial"     ,"@!"},;
		{ "E2_NUMBOR"	,, "Nº Bordero"     ,"@!"},;
		{ "E2_QTDTI"    ,, "Qtd. Registros"	,"@E 9999"},;
		{ "E2_SALDBOR"  ,, "Vlr. Borderô"   ,"@E 999,999,999.99"},;
		{ "EA_PORTADO"	,, "Banco"          ,"@!"},;
		{ "EA_AGEDEP"	,, "Agencia"        ,"@!"},;
		{ "EA_NUMCON"	,, "Conta"          ,"@!"},;
		{ "EA_DESCSTA"	,, "Status"    		,"@!"},;
		{ "EA_BLANK"  	,, ""        		,"@!"}}

	aCpoBro2	:= {;
		{ "OK"			,, ""       		,"@!"},;
		{ "EA_CONT"     ,, "Títulos"	,"999999999999"},;
		{ "E2_SDEMP"    ,, "Montante"   ,"@E 9,999,999,999.99"},; //SALDO DA EMPRESA // alterado por Rodrigo em 18/10/2023
	{ "E2_BLANK"  	,, ""        		,"@!"}}
	//{ "E2_SDEMP"    ,, "Montante"   ,"@E 999,999,999.99"}} //SALDO DA EMPRESA

// Cria a Dialog usando coordenadas ABSOLUTAS (Janela cheia)
	DEFINE MSDIALOG oDlg TITLE "Cockpit de Pagamentos" FROM aSize[7], aSize[1] TO aSize[6], aSize[5] COLORS 0, 16777215 PIXEL

	// --- CABEÇALHO ---
	// Grupo Consulta (60% da largura)
	@ 002, 005 GROUP oGroup2 TO nAltCab, (nLarTela * 0.60) PROMPT "Consulta" OF oDlg COLOR CLR_BLUE PIXEL

	//@ 019, 010 SAY   oSayVenct PROMPT "Grupo" SIZE 135, 006 OF oDlg COLORS 0, 16581375 PIXEL
	//@ 019, 053 MSGET oGetVenct VAR cCodGrp     SIZE 029, 010 OF oDlg F3 "SM0MRP" COLOR CLR_BLUE PIXEL
	@ 034, 010 SAY   oSayFor   PROMPT "Data de Pgto" SIZE 135, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 034, 053 MSGET oGetFor   VAR dDtPgto    SIZE 040, 010 OF oDlg COLORS 0, 16777215 PIXEL
	@ 034, 115 SAY   oSayBanco PROMPT "Pgto Futuro De" SIZE 135, 006 OF oDlg COLORS 0, 16581375 PIXEL
	@ 034, 155 MSGET oGetBanco VAR dDtpgftd  SIZE 039, 010 OF oDlg F3 COLOR CLR_BLUE PIXEL
	@ 034, 220 SAY   oSayAgenc PROMPT "Pgto Futuro Ate" SIZE 135, 006 OF oDlg COLORS 0, 16581375 PIXEL
	@ 034, 265 MSGET oGetAgenc VAR dDtpgfta  SIZE 039, 010 OF oDlg COLOR CLR_BLUE PIXEL
	@ 034, 320 BUTTON oButton1 PROMPT "Atualizar" SIZE 035, 012 OF oDlg PIXEL ACTION {|| PesqBor(_oMark, _oMark2, cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, .T.) }

	// Grupo Totais (Restante da largura)
	@ 002, (nLarTela * 0.60) + nMargem GROUP oGroup2 TO nAltCab, nLarTela - 5 PROMPT "Totais" OF oDlg COLOR CLR_BLUE PIXEL

	@ 010, nColTot       SAY oSayVlr PROMPT "Prop.Status" SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 010, nColTot + 60  SAY oSayVlr PROMPT "Títulos"     SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 010, nColTot + 120 SAY oSayVlr PROMPT "Montante"    SIZE 060, 006 OF oDlg COLORS 0, 255 PIXEL

	// ... [MANTENHA AQUI O CÁLCULO DAS VARIÁVEIS DE TOTAIS nQtdpBor, ETC] ...

	@ 020, nColTot       SAY oSayVlr PROMPT "Pendente"     SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 020, nColTot + 60  SAY oSayQbr VAR nQtdpBor          SIZE 050, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL
	@ 020, nColTot + 120 SAY oSayVbr VAR nTotpBor          SIZE 060, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL

	@ 032, nColTot       SAY oSayVlr PROMPT "Pre-Aprovado" SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 032, nColTot + 60  SAY oSayQbr VAR nQtdprBor         SIZE 050, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL
	@ 032, nColTot + 120 SAY oSayVbr VAR nTotprBor         SIZE 060, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL

	@ 044, nColTot       SAY oSayVlr PROMPT "Aprovado"     SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 044, nColTot + 60  SAY oSayQbr VAR nQtdaBor          SIZE 050, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL
	@ 044, nColTot + 120 SAY oSayVbr VAR nTotaBor          SIZE 060, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL

	@ 056, nColTot       SAY oSayVlr PROMPT "Rejeitado"    SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 056, nColTot + 60  SAY oSayQbr VAR nQtdrBor          SIZE 050, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL
	@ 056, nColTot + 120 SAY oSayVbr VAR nTotrBor          SIZE 060, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL

	@ 066, nColTot       SAY oSayVlr PROMPT "Total"        SIZE 050, 006 OF oDlg COLORS 0, 255 PIXEL
	@ 066, nColTot + 120 SAY oSayVbr VAR nTotab            SIZE 060, 010 OF oDlg COLORS RGB(149,179,215), 255 PIXEL

	// --- GRIDS (COORDENADAS RELATIVAS) ---

	// Grid 1
	// Início: nAltCab + nMargem
	// Fim: nAltCab + nAltGrid
	_oMark := MsSelect():New("TTG","OK","",aCpoBro,@lInverte,@cMark,{nAltCab + nMargem, nMargem, nAltCab + nAltGrid, nLarTela - 5},,,,,)
	_oMark:bMark := {|| Disp2(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta ) }

	@ nAltCab + 6, nMargem BUTTON oButtonLegenda PROMPT "M/D" SIZE 014, 014 OF oDlg PIXEL ACTION {|| MarkEmpa() }

	// Grid 2
	// Início: Logo após o Grid 1
	// Fim: Altura total - Altura do Rodapé

	aCores := {}
	aAdd(aCores,{"TTG2->EA_APROVAC == 'E'","BR_AMARELO"   }) // E = Pendente de aprovação de coordenadores (pré-liberação)
	aAdd(aCores,{"TTG2->EA_APROVAC == 'L'","BR_VIOLETA"	  }) // L = Pendente de aprovação – diretoria
	aAdd(aCores,{"TTG2->EA_APROVAC == 'D'","BR_AZUL_CLARO"}) // D = Aprovado pela diretoria
	aAdd(aCores,{"TTG2->EA_APROVAC == 'M'","BR_VERDE"	  }) // M = Totalmente aprovado (bilateral: coordenação + diretoria)
	aAdd(aCores,{"(TTG2->EA_APROVAC $ 'E,L,D,M')","BR_BRANCO"  }) // BRANCO

	_oMark2 := MsSelect():New("TTG2","OK","",aCpoBro1,@lInverte,@cMark1,{nAltCab + nAltGrid + nMargem, nMargem, nAltTela - nAltRod, nLarTela - 5},,,,,aCores)
	_oMark2:bMark := {|| Disp3(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta) }

	@ nAltCab + nAltGrid + 6, nMargem BUTTON oButtonLegenda PROMPT "M/D" SIZE 014, 014 OF oDlg PIXEL ACTION {|| MarkBord() }

	// --- RODAPÉ DE BOTÕES ---

	@ nLinBtn, 005 BUTTON oButtonLegenda PROMPT "Legendas" SIZE 040, 015 OF oDlg PIXEL ACTION {|| fLegenda() }

	IF !lIsDirector .or. (lIsDirector .and. lRejDir)
		@ nLinBtn, 060 BUTTON oButtonLegenda PROMPT "Rejeitar" SIZE 040, 015 OF oDlg PIXEL ACTION {|| ItneBorRej() }
		@ nLinBtn, 115 BUTTON oButtonLegenda PROMPT "Rejeitar em Massa" SIZE 050, 015 OF oDlg PIXEL ACTION {|| RejMassa() }
		//@ nLinBtn, 405 BUTTON oButtonLegenda PROMPT "Estorno Aglutinação" SIZE 050, 015 OF oDlg PIXEL ACTION {|| U_F0102011() }
	EndIf

	@ nLinBtn, 175 BUTTON oButtonLegenda PROMPT "Visualizar" SIZE 040, 015 OF oDlg PIXEL ACTION {|| ItneBor() }
	@ nLinBtn, 230 BUTTON oButtonLegenda PROMPT "Liberar" SIZE 040, 015 OF oDlg PIXEL ACTION {|| LibBorde(_oMark, _oMark2, cCodGrp, dDtPgto, dDtpgftd, dDtpgfta) }
	@ nLinBtn, 285 BUTTON oButtonLegenda PROMPT "Histórico" SIZE 050, 015 OF oDlg PIXEL ACTION {|| U_VisHist() } //U_Tevs1Log

	If lBtCNAB
		@ nLinBtn, 345 BUTTON oButtonLegenda PROMPT "Gerar CNAB" SIZE 050, 015 OF oDlg PIXEL ACTION {|| GeraCnabMan() }
	EndIf

	ACTIVATE MSDIALOG oDlg CENTERED ON INIT Eval({|| CAOCPT02( _oMark, _oMark2, "", DDATABASE, "", "" )})

	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif
	If ValType(oTmpTab2)	==	"O"
		oTmpTab2:Delete() //Exclui a temporária
	Endif
	If ValType(oTmpTab3)	==	"O"
		oTmpTab3:Delete() //Exclui a temporária
	Endif

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} Disp2
Valida e processa a seleção de registros no Grid 1 (Empresas - TTG).
Atualiza o Grid 2 (Borderôs - TTG2) com base nas empresas selecionadas.
Realiza alertas de pendências para usuários do grupo de diretoria.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@param _grupEmp, Character, Código do grupo de empresas.
@param _dDtPgto, Date, Data de pagamento filtro.
@param _dDtpgftd, Date, Data inicial para pagamento futuro.
@param _dDtpgfta, Date, Data final para pagamento futuro.
/*/
//-------------------------------------------------------------------
Static Function Disp2(_grupEmp, _dDtPgto, _dDtpgftd, _dDtpgfta)
	Local aMarcad   := {}
	Local nReg 	    := TTG->(Recno())
	Local X         := 0
	Local nQtdBor   := 0
	Local cQueryTMP := ""
	Local cEmpAtual := ""
	Local cGrpLib   := SuperGetMV("CA_GRPLIBE", .F., "")
	Local cCodUsr   := RetCodUsr()
	Local lLib      := (cCodUsr $ cGrpLib)

	_oMark2:oBrowse:Enable()

	TTG->(dbGoTo(nReg))

	RecLock("TTG",.F.)
	If Marked("OK")
		TTG->OK  := cMark

		// --- INÍCIO: Lógica de Alerta de Pendência
		If lLib // Só roda o alerta se for do grupo Diretoria
			cEmpAtual := TTG->E2_FILIAL
			nQtdBor   := 0

			// Verifica se ESTA empresa marcada possui borderôs pendentes ("E")
			cQueryTMP := " SELECT COUNT(DISTINCT EA_NUMBOR) AS QTD "
			cQueryTMP += " FROM " + RetSqlName("SEA") + " (NOLOCK) "
			cQueryTMP += " WHERE EA_FILIAL = '" + cEmpAtual + "'"
			cQueryTMP += " AND EA_APROVAC = 'E' " // Status Pendente Coordenação
			cQueryTMP += " AND D_E_L_E_T_ = ' ' "

			// Adiciona os filtros de data atuais da tela
			if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
				cQueryTMP += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
			else
				if !Empty(_dDtPgto)
					cQueryTMP += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
				endif
			endif

			cQueryTMP := ChangeQuery(cQueryTMP)

			If Select("QBOR_PEND") > 0
				QBOR_PEND->(DbCloseArea())
			EndIf
			TcQuery cQueryTMP NEW ALIAS "QBOR_PEND"

			If !QBOR_PEND->(EOF())
				nQtdBor := QBOR_PEND->QTD
			EndIf
			QBOR_PEND->(DbCloseArea())

			// Se encontrou pendências, exibe o alerta
			If nQtdBor > 0
				MsgAlert("Empresa "+Alltrim(TTG->E2_EMPRE)+" possui "+AllTrim(Str(nQtdBor))+" proposta(s) de pagamentos pendente(s) de análises de coordenadores.","Atenção")
			EndIf
		EndIf
		// --- FIM: Lógica de Alerta ---

		If Select("TTG2") > 0
			TTG2->(dbCloseArea())
			U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, {{"E2_FILIAL","E2_NUMBOR"}})
		EndIf

		If Select("QBOR") > 0
			dbSelectArea("QBOR")
			dbCloseArea()
		EndIf

		TTG->(dbGoTop())
		while !TTG->(eof())
			IF TTG->OK == cMark
				AADD(aMarcad, TTG->E2_FILIAL )
			ENDIF
			TTG->(DBSKIP())
			LOOP
		enddo

		lTemBord := .F.

		FOR X := 1 TO LEN(aMarcad)
			FWMsgRun(, {|oSay| CAOCPT03( aMarcad[X],  _dDtPgto, _dDtpgftd, _dDtpgfta, .F., .T.) }, "Atualizando", "Atualizando os Dados...") //<== Ultimo .T. Inserido por Rodrigo Salomão 13/10/2025
		Next

	Else

		TTG->OK  := ""
		If Select("TTG2") > 0
			TTG2->(dbCloseArea())
			U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, {{"E2_FILIAL","E2_NUMBOR"}})
		EndIf

		If Select("QBOR") > 0
			dbSelectArea("QBOR")
			dbCloseArea()
		EndIf

		TTG->(dbGoTop())
		while !TTG->(eof())
			IF TTG->OK == cMark
				AADD(aMarcad, TTG->E2_FILIAL )
				nQtdBor += TTG->E2_QTDTIT //<== Inserido por Rodrigo Salomão 20/10/2025
			ENDIF
			TTG->(DBSKIP())
			LOOP
		enddo

		if LEN(aMarcad) == 0
			FWMsgRun(, {|oSay| CAOCPT03( _grupEmp,  _dDtPgto, _dDtpgftd, _dDtpgfta, .T. , .F.) }, "Atualizando", "Atualizando os Dados...") //<== Ultimo .T. Inserido por Rodrigo Salomão 13/10/2025

			///Inserido por Rodrigo Salomão 13/10/2025 ///INICIO///
			TTG2->(dbCloseArea())
			U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, {{"E2_FILIAL","E2_NUMBOR"}})
			///Inserido por Rodrigo Salomão 13/10/2025 ///FINAL///
		else
			FOR X := 1 TO LEN(aMarcad)
				FWMsgRun(, {|oSay| CAOCPT03( aMarcad[X],  _dDtPgto, _dDtpgftd, _dDtpgfta, .F. , .T.) }, "Atualizando", "Atualizando os Dados...") //<== Ultimo .T. Inserido por Rodrigo Salomão 13/10/2025
			Next

			///Inserido por Rodrigo Salomão 13/10/2025 ///INICIO///
			if nQtdBor == 0
				TTG2->(dbCloseArea())
				U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, {{"E2_FILIAL","E2_NUMBOR"}})
			Endif
			///Inserido por Rodrigo Salomão 13/10/2025 ///FINAL///
		endif

	Endif
	MSUnlock()

	TTG->(dbGoTop())
	TTG2->(dbGoTop())
	If TTG2->(EOF())
		_oMark2:oBrowse:Disable()
	EndIf

	_oMark:oBrowse:Refresh()
	_oMark2:oBrowse:Refresh()

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} Disp3
Valida e processa a seleção de registros no Grid 2 (Borderôs - TTG2).
Impede a seleção de borderôs já aprovados (Status 'D' ou 'M').

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@param _grupEmp, Character, Código do grupo de empresas.
@param _dDtPgto, Date, Data de pagamento filtro.
@param _dDtpgftd, Date, Data inicial para pagamento futuro.
@param _dDtpgfta, Date, Data final para pagamento futuro.
/*/
//-------------------------------------------------------------------
Static Function Disp3(_grupEmp, _dDtPgto, _dDtpgftd, _dDtpgfta)
	Local nReg 	:= TTG2->(Recno())

	TTG2->(dbGoTo(nReg))
	cStatus := Alltrim(TTG2->EA_APROVAC)

	If cStatus $ "D,M" // Se status for 'D' (Aprovado Dir) ou 'M' (Aprovado Bilateral)

		// Desmarca caso o usuário tenha tentado marcar
		If TTG2->OK == cMark1
			RecLock("TTG2",.F.)
			TTG2->OK  := ""
			MSUnlock()
			_oMark2:oBrowse:Refresh()
		EndIf

		MsgStop("Este borderô já foi Aprovado ("+cStatus+") e não pode ser marcado ou processado novamente.", "Operação Inválida")
		Return(NIL)
	EndIf

	TTG->(dbGoTo(nReg))
	RecLock("TTG2",.F.)
	If Marked("OK")
		TTG2->OK  := cMark1
		//TTG2->(dbGoTop()) //<== Comentado por Rodrigo Salomão 20/10/2025
	Else
		TTG2->OK  := ""
	Endif
	MSUnlock()

	//TTG2->(dbGoTop()) //<== Comentado por Rodrigo Salomão 20/10/2025
	_oMark2:oBrowse:Refresh()
Return(NIL)

//-------------------------------------------------------------------
/*/{Protheus.doc} PesqBor
Realiza a pesquisa e atualização dos grids com base nos filtros de data informados.
Valida as regras de preenchimento de datas (Pagamento vs Futuro) e recalcula
os totalizadores do rodapé.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@param _oMark, Object, Objeto MsSelect do Grid 1.
@param _oMark2, Object, Objeto MsSelect do Grid 2.
@param _grupEmp, Character, Grupo de empresas.
@param _dDtPgto, Date, Data de pagamento.
@param _dDtpgftd, Date, Data inicial futura.
@param _dDtpgfta, Date, Data final futura.
@return lRet, Logical, .T. se a pesquisa foi executada.
/*/
//-------------------------------------------------------------------
Static Function PesqBor(_oMark, _oMark2, _grupEmp, _dDtPgto, _dDtpgftd, _dDtpgfta, _lPergunta, _lMessage)

	Local cMsgAlerta := ""
	//Local cGrpApr   		:= SuperGetMV("CA_GRPAPRV", .F., "")
	Local cGrpLib   		:= SuperGetMV("CA_GRPLIBE", .F., "")
	Local cCodUsr   		:= RetCodUsr()
	//Local lAprov    		:= (cCodUsr $ cGrpApr)
	Local lLib      		:= (cCodUsr $ cGrpLib)
	Local nTotGer           := 0

	Default _lPergunta := .F.

	_oMark2:oBrowse:Enable()
	// ================================================
	// Validação 1: Nenhuma data preenchida - Todos os campos vazios? ? bloqueia
	// ================================================
	If Empty(dDtPgto) .And. Empty(dDtpgftd) .And. Empty(dDtpgfta)
		MsgStop("Informe pelo menos uma data para realizar a operação." + CRLF + ;
			"Preencha a Data de Pgto ou o intervalo de Pgto Futuro.", "Atenção")
		Return(.F.)
	EndIf
	// ================================================
	// Validação 2: preenchimento parcial do intervalo futuro (apenas De ou apenas Até)
	// ================================================
	If ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ;
			( Empty(dDtpgftd) .And. !Empty(dDtpgfta) )
		MsgStop("Para usar o intervalo de Pgto Futuro, preencha os campos De e Até.", "Atenção")
		Return
	EndIf
	// ================================================
	// Validação 3: Data de Pgto + apenas um campo de Pgto Futuro (mistura inválida)
	// ================================================
	If !Empty(dDtPgto) .And. ( ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ;
			( Empty(dDtpgftd) .And. !Empty(dDtpgfta) ) )
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo completo de Pgto Futuro.", "Atenção")
		Return
	EndIf
	// ================================================
	// Validação 4: Todas as datas preenchidas ao mesmo tempo
	// ================================================
	If !Empty(dDtPgto) .And. !Empty(dDtpgftd) .And. !Empty(dDtpgfta)
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo de Pgto Futuro." + CRLF + ;
			"As três datas não podem ser usadas ao mesmo tempo!", "Atenção")
		Return(.F.)
	EndIf

	If lLib .and. _lPergunta

		nTotGer := 0
		// Verifica pendências (Alerta de Coordenadores)

		cQuery := ""
		If Select("QBOR_COUNT") > 0
			QBOR_COUNT->(DBCLOSEAREA())
		EndIf

		// Busca o status atual
		cQuery += " SELECT COUNT(DISTINCT EA_NUMBOR) AS QT_BOR FROM " + RETSQLNAME("SEA")
		cQuery += " WHERE "
		IF !Empty(_dDtpgftd) .AND. !Empty(_dDtpgfta)
			cQuery += " EA_XDTPAG BETWEEN '" + DtoS(_dDtpgftd) + "' AND '" + DtoS(_dDtpgfta) + "' "
		ELSEIF !Empty(_dDtPgto)
			cQuery += " EA_XDTPAG = '" + DtoS(_dDtPgto) + "' "
		ENDIF
		cQuery += "   AND EA_APROVAC = 'E' "
		cQuery += "   AND D_E_L_E_T_ = ' ' "
		TCQUERY cQuery NEW ALIAS "QBOR_COUNT"

		nTotGer := QBOR_COUNT->QT_BOR

		If nTotGer > 0 .AND. lLib
			cMsgAlerta := " Existem "+Alltrim(str(nTotGer))+" borderôs pendentes de análises de coordenadores. Deseja visualizar apenas pendencias da Diretoria?"
			lOnlyDir := MsgYesNo(cMsgAlerta, "Atenção!")
		EndIf
	EndIf

	If Select("TTG2") > 0
		dbSelectArea("TTG2")
		dbGotop()
		while !TTG2->(EOF())
			Reclock("TTG2",.f.)
			TTG2->(dbDelete())
			MSUnlock()
			TTG2->(dbSkip())
		end
		_oMark2:oBrowse:Refresh()
	EndIf

	If Select("TTG") > 0
		dbSelectArea("TTG")
		dbGotop()
		while !TTG->(EOF())
			Reclock("TTG",.f.)
			TTG->(dbDelete())
			MSUnlock()
			TTG->(dbSkip())
		end
		_oMark:oBrowse:Refresh()
	EndIf

	If Select("QBOR") > 0
		dbSelectArea("QBOR")
		dbCloseArea()
	EndIf

	// Atualiza os contadores antes de processar os dados
	nQtdpBor 	:= TRANSFORM( contBor(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, "'E'" ), "@e 999999" )
	nQtdprBor 	:= TRANSFORM( contBor(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, "'L'" ), "@e 999999" )
	nQtdaBor 	:= TRANSFORM( contBor(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, " 'D', 'M' " ), "@e 999999" )
	nQtdrBor 	:= TRANSFORM( contBorRejeitados(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta), "@e 999999" )

	cTotpBor  	:= vlrEmp(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, "'E'" )
	cTotprBor 	:= vlrEmp(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, "'L'" )
	cTotaBor  	:= vlrEmp(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta, " 'D', 'M' ")
	cTotrBor 	:= vlrBorRejeitados(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)

	nTotpBor    := TRANSFORM( cTotpBor, "@e 999,999,999,999.99" )
	nTotprBor   := TRANSFORM( cTotprBor, "@e 999,999,999,999.99" )
	nTotaBor    := TRANSFORM( cTotaBor, "@e 999,999,999,999.99" )
	nTotrBor 	:= TRANSFORM( cTotrBor, "@e 999,999,999,999.99" )
	nTotab 		:= TRANSFORM( ( cTotpBor + cTotprBor + cTotaBor + cTotrBor ), "@e 999,999,999,999.99" )

	// Atualiza os valores da interface
	oSayQbr:Refresh()
	oSayVbr:Refresh()

	// Chama o processo de atualização
	FWMsgRun(, {|oSay| CAOCPT02( _oMark, _oMark2, _grupEmp,  _dDtPgto, _dDtpgftd, _dDtpgfta ) }, "Atualizando", "Atualizando os Dados...")


	If lIsDirector
		MarkEmpa(_lMessage)
		sleep(500)
		MarkBord()
	EndIf


	// Atualiza os grids
	_oMark:oBrowse:Refresh()
	_oMark2:oBrowse:Refresh()

Return(.T.)

//-------------------------------------------------------------------
/*/{Protheus.doc} MarkBord
Marca ou desmarca todos os registros visíveis no Grid 2 (Borderôs - TTG2).

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@return lRet, Logical, .T. se executado.
/*/
//-------------------------------------------------------------------
Static Function MarkBord() // Marque e Desmarque Grid 2
	Local _lRet   := .t.

	TTG2->(dbGoTop())
	If !TTG2->(EOF())
		WHILE !TTG2->(EOF())
			RecLock("TTG2",.F.)
			If !Marked("OK")
				TTG2->OK := cMark1
			Else
				TTG2->OK := ""
			Endif
			MSUnlock()
			TTG2->(DBSKIP())
			//LOOP //<== Comentado por Rodrigo Salomão 20/10/2025
		END
		TTG2->(dbGoTop())  // Volta para o topo após marcar/desmarcar todos
		_oMark:oBrowse:Refresh()  // Atualiza a exibição da tabela
	Else
		//MsgInfo("Não foram localizados borderôs!"+chr(13)+chr(10)+"verifique os campos informados!", "Aviso" )
		_oMark2:oBrowse:Disable()
	EndIf
	_oMark:oBrowse:Refresh()

Return(_lRet)

//-------------------------------------------------------------------
/*/{Protheus.doc} MarkEmpa
Marca ou desmarca todos os registros visíveis no Grid 1 (Empresas - TTG).
Ao marcar/desmarcar, dispara a atualização dos borderôs correspondentes no Grid 2.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@return lRet, Logical, .T. se executado.
/*/
//-------------------------------------------------------------------
Static Function MarkEmpa(lMessage)
	Local _lRet     := .t.

	///Inserido por Rodrigo Salomão 20/10/2025 ///INICIO///
	Local aMarcad   := {}
	Local X         := 0
	Local nQtdBor   := 0
	///Inserido por Rodrigo Salomão 20/10/2025 ///FINAL///

	Default lMessage := .T.

	_oMark2:oBrowse:Enable()

	TTG->(dbGoTop())
	If !TTG->(EOF())
		WHILE !TTG->(EOF())
			RecLock("TTG",.F.)

			///Se Marcado, Desmarca
			If (TTG->OK == cMark) //!Marked("OK")<== Alterado por Rodrigo Salomão 20/10/2025
				TTG->OK := "  "

				///Se Desmarcado, Marca
			Else
				TTG->OK := cMark
				AADD(aMarcad, TTG->E2_FILIAL )
				nQtdBor += TTG->E2_QTDTIT     //<== Inserido por Rodrigo Salomão 20/10/2025
			Endif
			MSUnlock()
			TTG->(DBSKIP())
		ENDDo
		TTG->(dbGoTop())  // Volta para o topo após marcar/desmarcar todos

		///Inserido por Rodrigo Salomão 20/10/2025 ///INICIO///
		If Select("TTG2") > 0
			dbSelectArea("TTG2")
			dbGotop()
			while !TTG2->(EOF())
				Reclock("TTG2",.f.)
				TTG2->(dbDelete())
				MSUnlock()
				TTG2->(dbSkip())
			end
		EndIf

		If Select("QBOR") > 0
			dbSelectArea("QBOR")
			dbCloseArea()
		EndIf

		if Len(aMarcad) > 0
			FOR X := 1 TO LEN(aMarcad)
				FWMsgRun(, {|oSay| CAOCPT03( aMarcad[X],  dDtPgto, dDtpgftd, dDtpgfta, .F., .T.) }, "Atualizando", "Atualizando os Dados...")
			Next

			///Inserido por Rodrigo Salomão 13/10/2025 ///INICIO///
			if nQtdBor == 0
				TTG2->(dbCloseArea())
				U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, Nil)
			Endif
			///Inserido por Rodrigo Salomão 13/10/2025 ///FINAL///
		Else
			///Inserido por Rodrigo Salomão 13/10/2025 ///INICIO///
			TTG2->(dbCloseArea())
			U_CriaTabelaTemp(@oTmpTab2, "TTG2", _stru1, Nil)
			///Inserido por Rodrigo Salomão 13/10/2025 ///FINAL///
		Endif
		///Inserido por Rodrigo Salomão 20/10/2025 ///FINAL///

		_oMark:oBrowse:Refresh()  // Atualiza a exibição da tabela
	Else
		IF lMessage
			MsgInfo("Não foram localizados!"+chr(13)+chr(10)+"verifique os campos informados!", "Aviso" )
		EndIf
	EndIf

	TTG2->(dbGoTop())
	iF TTG2->(EOF())
		_oMark2:oBrowse:Disable()
	EndIf

	_oMark:oBrowse:Refresh()

Return(_lRet)

//-------------------------------------------------------------------
/*/{Protheus.doc} LibBorde
Libera ou Aprova individualmente os borderôs marcados no Grid 2 (TTG2).
Aplica regras de alçada baseadas nos grupos de usuário (Aprovação/Liberação)
e atualiza os status na tabela SEA. Gera integração CNAB se necessário.

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 15/12/2024
@param _oMark, Object, Objeto MsSelect do Grid 1.
@param _oMark2, Object, Objeto MsSelect do Grid 2.
@param _grupEmp, Character, Grupo de empresas.
@param _dDtPgto, Date, Data de pagamento.
@param _dDtpgftd, Date, Data inicial futura.
@param _dDtpgfta, Date, Data final futura.
/*/
//-------------------------------------------------------------------
Static Function LibBorde(_oMark, _oMark2, _grupEmp, _dDtPgto, _dDtpgftd, _dDtpgfta)

	Local X         	As Numeric
	Local _Marcado  	As Array
	Local cGrpApr   	As Character
	Local cGrpLib   	As Character
	Local cStat     	As Character
	Local cStatusAtual 	As Character
	Local cCodUsr   	As Character
	Local lAprov    	As Logical
	Local lLib      	As Logical
	Local cAlertMsg 	As Character
	Local cEmpAtual 	As Character
	Local nQtdBor   	As Numeric
	Local aFil      	As Array
	Local cLogIgnorados As Character
	Local aParaCNAB 	As Array
	Local nQtdAtu       As Numeric
	Local cBcoVal       As Character
	Local cAgeVal       As Character
	Local cCtaVal       As Character

	X		  		:= 0
	_Marcado  		:= PEGMARC()
	cGrpApr   		:= SuperGetMV("CA_GRPAPRV", .F., "")
	cGrpLib   		:= SuperGetMV("CA_GRPLIBE", .F., "")
	cStat     		:= ""
	cStatusAtual 	:= ""
	cCodUsr   		:= RetCodUsr()
	lAprov    		:= (cCodUsr $ cGrpApr)
	lLib      		:= (cCodUsr $ cGrpLib)
	cAlertMsg 		:= ""
	cEmpAtual 		:= ""
	nQtdBor   		:= 0
	aFil      		:= {}
	cLogIgnorados 	:= ""
	nQtdAtu   		:= 0
	aParaCNAB 		:= {}
	cBcoVal         := ""
	cAgeVal         := ""
	cCtaVal         := ""

	// ================================================
	// Validações de Data (Mantidas originais)
	// ================================================
	If Empty(dDtPgto) .And. Empty(dDtpgftd) .And. Empty(dDtpgfta)
		MsgStop("Informe pelo menos uma data para realizar a operação." + CRLF + ;
			"Preencha a Data de Pgto ou o intervalo de Pgto Futuro.", "Atenção")
		Return(.F.)
	EndIf
	If ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ( Empty(dDtpgftd) .And. !Empty(dDtpgfta) )
		MsgStop("Para usar o intervalo de Pgto Futuro, preencha os campos De e Até.", "Atenção")
		Return(.F.)
	EndIf
	If !Empty(dDtPgto) .And. ( ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ( Empty(dDtpgftd) .And. !Empty(dDtpgfta) ) )
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo completo de Pgto Futuro.", "Atenção")
		Return(.F.)
	EndIf
	If !Empty(dDtPgto) .And. !Empty(dDtpgftd) .And. !Empty(dDtpgfta)
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo de Pgto Futuro." + CRLF + ;
			"As três datas não podem ser usadas ao mesmo tempo!", "Atenção")
		Return(.F.)
	EndIf

	IF !(lAprov .OR. lLib)
		MSGSTOP('Usuário sem autorização para LIBERAR E/OU APROVAR. Caso necessite algum acesso, por favor, acionar a TI.', 'ATENÇÃO')
	ELSE
		IF len(_Marcado) == 0
			MSGSTOP('Não há registros selecionados', 'ATENÇÃO')
		ELSE
			// Loop de Alerta (Mantido original)
			FOR X := 1 TO LEN(_Marcado)
				cStat  := ""
				cQuery := ""

				cQuery += " SELECT EA_APROVAC, EA_FILIAL, EA_PORTADO, EA_AGEDEP, EA_NUMCON FROM " + RETSQLNAME("SEA")
				cQuery += " WHERE EA_NUMBOR = '" + _Marcado[X] + "'"
				cQuery += "   AND D_E_L_E_T_ = ' ' "
				TCQUERY cQuery NEW ALIAS "QBOR_STATUS"

				cStatusAtual := QBOR_STATUS->EA_APROVAC
				cEmpAtual    := QBOR_STATUS->EA_FILIAL
				cBcoVal      := QBOR_STATUS->EA_PORTADO
				cAgeVal      := QBOR_STATUS->EA_AGEDEP
				cCtaVal      := QBOR_STATUS->EA_NUMCON
				QBOR_STATUS->(DBCLOSEAREA())
				// ============================================================
				// VALIDAÇÃO DE HIERARQUIA (Chamado 000409)
				// Se for APENAS Coordenador (lAprov) e NÃO for Diretoria (!lLib)
				// O status OBRIGATORIAMENTE deve ser 'E' (Amarelo).
				// ============================================================
				If lAprov .And. !lLib .And. cStatusAtual <> "E"
					// Pula este registro, pois Coordenador só mexe em 'E'
					cLogIgnorados += AllTrim(_Marcado[X]) + ", "
					LOOP
				EndIf

				If cStatusAtual == "E"
					If !VldSEE(cEmpAtual, cBcoVal, cAgeVal, cCtaVal)
						MsgStop("Atenção: O borderô " + AllTrim(_Marcado[X]) + " possui dados bancários ("+Alltrim(cBcoVal)+"/"+Alltrim(cAgeVal)+"/"+Alltrim(cCtaVal)+") sem configuração de CNAB válida no SEE." + CRLF + "Regularize o cadastro de bancos antes de aprovar.", "Bloqueio de Configuração")
						LOOP // Aborta este item e vai pro próximo
					EndIf
				EndIf

			NEXT

			//IF !Empty(cAlertMsg) .AND. lLib
			cAlertMsg += " Confirma liberação dos borderôs marcados?"
			IF !MsgYesNo(cAlertMsg, "Atenção!")
				RETURN
			ENDIF
			//ENDIF

			// Continua com a aprovação/liberação dos borderôs
			FOR X := 1 TO LEN(_Marcado)
				cQuery := ""
				If Select("QBOR_STATUS") > 0
					QBOR_STATUS->(DBCLOSEAREA())
				EndIf
				// Busca o status atual
				cQuery += " SELECT EA_FILIAL, EA_APROVAC, EA_NUMBOR, EA_NUM, EA_PREFIXO, EA_TIPO, EA_FORNECE, EA_LOJA FROM " + RETSQLNAME("SEA")
				cQuery += " WHERE EA_NUMBOR = '" + _Marcado[X] + "'"
				IF !Empty(_dDtpgftd) .AND. !Empty(_dDtpgfta)
					cQuery += " AND EA_XDTPAG BETWEEN '" + DtoS(_dDtpgftd) + "' AND '" + DtoS(_dDtpgfta) + "' "
				ELSEIF !Empty(_dDtPgto)
					cQuery += " AND EA_XDTPAG = '" + DtoS(_dDtPgto) + "' "
				ENDIF
				cQuery += "   AND D_E_L_E_T_ = ' ' "
				TCQUERY cQuery NEW ALIAS "QBOR_STATUS"

				cStatusAtual := QBOR_STATUS->EA_APROVAC
				cEmpAtual    := QBOR_STATUS->EA_FILIAL // Captura a Filial aqui

				// Validações para status conforme perfil do usuário
				IF (lAprov .AND. cStatusAtual == "E")
					cStat := "L"
				ELSEIF (lLib .AND. cStatusAtual == "L")
					cStat := "M"
				ELSEIF (lLib .AND. cStatusAtual == "E")
					cStat := "D"
				ELSE
					// Diagnóstico: Se não entrou em nada, grava o motivo
					// Isso vai ajudar você a descobrir se lLib está falso ou se o status não bate
					cLogIgnorados += _Marcado[X] + ", "//" (St:" + cStatusAtual + " Lib:" + cValToChar(lLib) + "), "
				ENDIF

				// <-- CORREÇÃO: Coleta dados para CNAB (Número E Filial)
				IF lLib .AND. cStat $ "D,M"
					// Adiciona o par { NUMERO, FILIAL } no novo array
					AAdd(aParaCNAB, { _Marcado[X], cEmpAtual })
				ENDIF
				// --- FIM CORREÇÃO ---

				if !Empty(cStat) .AND. cStat $ "ELDM"
					if Select("QRYSEA") > 0
						QRYSEA->(DbCloseArea())
					endif

					cQuerySe := " SELECT SEA.R_E_C_N_O_ AS RecSEA FROM " + RetSqlName("SEA") +" SEA "
					cQuerySe += " WHERE D_E_L_E_T_ = ' '"
					cQuerySe+=  " AND EA_NUMBOR = '" + _Marcado[X] + "'"
					IF !Empty(_dDtpgftd) .AND. !Empty(_dDtpgfta)
						cQuery += " AND EA_XDTPAG BETWEEN '" + DtoS(_dDtpgftd) + "' AND '" + DtoS(_dDtpgfta) + "' "
					ELSEIF !Empty(_dDtPgto)
						cQuery += " AND EA_XDTPAG = '" + DtoS(_dDtPgto) + "' "
					ENDIF

					TCQUERY cQuerySe NEW ALIAS "QRYSEA"
					While !QRYSEA->(Eof())
						SEA->(DbGoTo(QRYSEA->RecSEA))
						If Reclock("SEA", .F.)
							SEA->EA_APROVAC := cStat
							SEA->EA_APROVAD := PadR( RetCodUsr()+" | "+UsrRetName(RetCodUsr()) ,TamSx3("EA_APROVAD")[1])
							SEA->EA_DTAPROV := PadR( DToC(dDataBase)+" | "+Time()			   ,TamSx3("EA_DTAPROV")[1])
							SEA->(MsUnlock())
							nQtdAtu++
						EndIf
						QRYSEA->(DbSkip())
					EndDo
					QRYSEA->(DbCloseArea())

					if Select("QRYSE2") > 0
						QRYSE2->(DbCloseArea())
					endif

					if Select("QBOR_STATUS") > 0
						QBOR_STATUS->(DBCLOSEAREA())
					endif
				EndIf
			NEXT

			lCnabProcess := .F.
			IF lLib .AND. Len(aParaCNAB) > 0
				// Passa o array de arrays {{Num,Fil},...} para a rotina
				MsAguarde({|| U_F0102010(aParaCNAB)}, "Aguarde...", "Processando Aglutinação e CNAB...")
			EndIf

			If nQtdAtu > 0
				//FWAlertSuccess("Total de " + AllTrim(Str(nQtdAtu)) + " proposta(s) liberada(s) com sucesso.", "Concluído")
				FWAlertSuccess("Propostas liberadas com sucesso.", "Concluído")

			Else
				// Se ninguém foi atualizado, avisa o motivo
				If !Empty(cLogIgnorados)
					MsgInfo("Nenhuma proposta foi alterada. As propostas selecionadas ("+SubStr(cLogIgnorados,1,Len(cLogIgnorados)-2)+") já estão fora da sua alçada de aprovação.", "Aviso")
				Else
					MsgInfo("Nenhuma proposta precisou ser alterada.", "Aviso")
				EndIf
			EndIf
			PesqBor(_oMark, _oMark2, _grupEmp, _dDtPgto, _dDtpgftd, _dDtpgfta, .F.)  // Atualiza a lista
		ENDIF
	ENDIF

	_oMark:oBrowse:Refresh()
	_oMark2:oBrowse:Refresh()

RETURN


//-------------------------------------------------------------------
/*/{Protheus.doc} ItneBor
Função de entrada para visualização detalhada dos borderôs (Botão Visualizar).
Coleta os borderôs marcados, solicita o tipo de agrupamento (Fornecedor/Modalidade/Todos)
e direciona para a tela de seleção ou visualização final.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static FUNCTION ItneBor()
	Local aArea   := GetArea()
	Local aRet    := {}
	Local cTipoAgrup := "" // Variável para a escolha do agrupamento
	Local aParms       := {}
	Local nTipo := 0

	// ================================================
	// Validação 1: Nenhuma data preenchida - Todos os campos vazios? ? bloqueia
	// ================================================
	If Empty(dDtPgto) .And. Empty(dDtpgftd) .And. Empty(dDtpgfta)
		MsgStop("Informe pelo menos uma data para realizar a operação." + CRLF + ;
			"Preencha a Data de Pgto ou o intervalo de Pgto Futuro.", "Atenção")
		RestArea(aArea)
		Return(.F.)
	EndIf
	// ================================================
	// Validação 2: preenchimento parcial do intervalo futuro (apenas De ou apenas Até)
	// ================================================
	If ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ;
			( Empty(dDtpgftd) .And. !Empty(dDtpgfta) )
		MsgStop("Para usar o intervalo de Pgto Futuro, preencha os campos De e Até.", "Atenção")
		RestArea(aArea)
		Return
	EndIf
	// ================================================
	// Validação 3: Data de Pgto + apenas um campo de Pgto Futuro (mistura inválida)
	// ================================================
	If !Empty(dDtPgto) .And. ( ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ;
			( Empty(dDtpgftd) .And. !Empty(dDtpgfta) ) )
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo completo de Pgto Futuro.", "Atenção")
		RestArea(aArea)
		Return
	EndIf
	// ================================================
	// Validação 4: Todas as datas preenchidas ao mesmo tempo
	// ================================================
	If !Empty(dDtPgto) .And. !Empty(dDtpgftd) .And. !Empty(dDtpgfta)
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo de Pgto Futuro." + CRLF + ;
			"As três datas não podem ser usadas ao mesmo tempo!", "Atenção")
		RestArea(aArea)
		Return(.F.)
	EndIf

	// ================================================
	// 2. Coleta Inicial dos Borderôs Marcados
	// ================================================
	TTG2->(dbGoTop())
	If !TTG2->(EOF())
		WHILE !TTG2->(EOF())
			If Marked("OK")
				Aadd(aRet, {TTG2->E2_NUMBOR, TTG2->E2_FILIAL }) // {Num, Fil}
			Endif
			TTG2->(DBSKIP())
		END

		If Len(aRet) == 0
			MsgInfo("Nenhum Borderô marcado para visualização.", "Aviso")
			RestArea(aArea)
			Return
		Endif

		// ================================================
		// 3. CAIXA DE OPÇÕES (ParamBox com Combo)
		// ================================================

		// Inicializa a variável que receberá a seleção
		cTipoAgrupSel := "FORN" // Valor default para ser o primeiro item do combo

		// Monta a estrutura da ParamBox para o COMBO
		aParms := {}
		nTipo := 1
		aAdd(aParms, {2, "Agrupamento", nTipo, {"1=Fornecedor", "2=Modalidade Pgto", "3=Todos" },     122, ".T.", .F.})

		// Chama a ParamBox
		If ParamBox(aParms, "Opções de Agrupamento")

			// O retorno de ParamBox é a STRING selecionada (Ex: "Fornecedor")

			// Define a variável de agrupamento para o processamento
			If ValType(mv_par01) == 'N'
				mv_par01 := '1'
			EndIf

			If mv_par01 == '1'
				cTipoAgrup := "FORN"
			ElseIF mv_par01 == '2' // Se for "Modalidade de Pagamento"
				cTipoAgrup := "MOD"
			Else
				cTipoAgrup := "ALL"
			Endif

			// ================================================
			// 4. CHAMA A TELA DE SELEÇÃO DETALHADA
			// ================================================
			ItneBorSel(aRet, cTipoAgrup) // Chama com a lista de borderôs e o tipo de agrupamento
			If ValType(oTmpTab4)	==	"O"
				oTmpTab4:Delete() //Exclui a temporária
			Endif
		Else // Usuário cancelou a ParamBox
			RestArea(aArea)
			Return(NIL)
		Endif
	EndIf

	RestArea(aArea)

Return(NIL)

//-------------------------------------------------------------------
/*/{Protheus.doc} ItneBorSel
Tela intermediária de seleção de agrupamentos para Visualização.
Exibe dados agrupados (por Fornecedor ou Modalidade) com checkboxes.
Após seleção, filtra e encaminha para a tela detalhada de títulos (ITMONIT).

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@param aBorderos, Array, Lista de borderôs selecionados {{Num, Fil},...}.
@param cTipoAgrup, Character, Tipo de agrupamento ("FORN", "MOD").
@return lRet, Logical, .T. se confirmado.
/*/
//-------------------------------------------------------------------
Static Function ItneBorSel(aBorderos, cTipoAgrup)

	//--- Declaração de Variáveis Locais ---
	Local lRet 				As Logical
	Local cAliasQry 		As Character
	Local cAliasTemp 		As Character	// Nome do Alias Temporário (String)
	Local aAgrupStru 		As Array
	Local aCamposGrid 		As Array
	Local aChavesSel 		As Array		// Chaves selecionadas no MarkBrowse
	Local aRetFinal 		As Array

	Local cMarkSel    		As Character
	Local oGrid1            As Object
	Local cAreaAtual        As Character
//	Local cArqTemp          As Character

	//--- Inicialização ---
	cAreaAtual 		:= GetArea()
	lRet 			:= .F.
	aChavesSel 		:= {}
	aRetFinal 		:= {}
	cMarkSel 		:= GetMark()
	aAgrupStru      := {}

	If Len(aBorderos) == 0
		MsgStop("Nenhum borderô válido foi recebido para detalhamento.", "Erro")
		RestArea(cAreaAtual)
		Return .F.
	Endif


	// Define a estrutura do DBF Temporário (Declarada localmente)
	AADD(aAgrupStru,{ "OK"       , "C", 02, 0})
	AADD(aAgrupStru,{ "AGRUP_C1" , "C", 20, 0})
	AADD(aAgrupStru,{ "AGRUP_C2" , "C", 04, 0})
	AADD(aAgrupStru,{ "AGRUP_D1" , "C", 40, 0})
	AADD(aAgrupStru,{ "AGRUP_D2" , "C", 40, 0})
	AADD(aAgrupStru,{ "VLR_TOTAL", "N", 18, 2})
	cAliasTemp := GetNextAlias()
	U_CriaTabelaTemp(@oTmpTab4, cAliasTemp, aAgrupStru, Nil)

	If Select(cAliasTemp) == 0
		(cAliasQry)->(DbCloseArea())
		MsgStop("Falha ao criar o arquivo temporário para seleção de agrupamento.", "Erro de Sistema")
		RestArea(cAreaAtual)
		Return .F.
	EndIf

	// 1. Converte a lista de borderôs para a cláusula IN
	cNumBorIN := U_MontaIN(aBorderos, "NUMBOR") // A função U_MontaIN assume a coluna 1

	If Empty(cNumBorIN)
		MsgStop("Lista de borderôs vazia para consulta.", "Erro")
		RestArea(cAreaAtual)
		Return .F.
	EndIf

	// 2. Monta a Query SQL de Agrupamento
	IF cTipoAgrup <> "ALL"
		If cTipoAgrup == "FORN"
			cQuery := U_QueryForn(cNumBorIN)
			aCamposGrid := U_CpoForn()

		ElseIf cTipoAgrup == "MOD"
			cQuery := U_QueryMod(cNumBorIN)
			aCamposGrid := U_CpoMod()

		Endif

		// Executa a Query e armazena o nome do alias em cAliasQry
		cQuery := ChangeQuery(cQuery)
		cAliasQry := MPSysOpenQuery(cQuery)

		// Verifica se a query abriu corretamente
		If Select(cAliasQry) == 0
			MsgStop("Falha ao executar a consulta de agrupamento.", "Erro de Sistema")
			RestArea(cAreaAtual)
			Return .F.
		EndIf

		// Posiciona no topo da área de consulta antes de iniciar o loop
		DbSelectArea(cAliasQry)
		(cAliasQry)->(DbGoTop())

		While (cAliasQry)->(!EOF())
			DbSelectArea(cAliasTemp)
			Reclock(cAliasTemp, .T.) // Uso de RecLock padrão AdvPL

			// Popula os campos do DBF temporário com os dados da Query SQL
			(cAliasTemp)->OK 		:= ""
			(cAliasTemp)->VLR_TOTAL := (cAliasQry)->VLR_TOTAL

			If cTipoAgrup == "FORN"
				(cAliasTemp)->AGRUP_C1 := (cAliasQry)->A2_COD
				(cAliasTemp)->AGRUP_C2 := (cAliasQry)->A2_LOJA
				(cAliasTemp)->AGRUP_D1 := (cAliasQry)->A2_NREDUZ
				(cAliasTemp)->AGRUP_D2 := (cAliasQry)->A2_CGC
			ElseIf cTipoAgrup == "MOD"
				(cAliasTemp)->AGRUP_C1 := (cAliasQry)->MODELO_PGTO
				(cAliasTemp)->AGRUP_C2 := ""
				(cAliasTemp)->AGRUP_D1 := (cAliasQry)->X5_DESCRI
			Endif
			MsUnlock()
			DbSelectArea(cAliasQry)
			(cAliasQry)->(DbSkip())
		EndDo

		(cAliasQry)->(DbCloseArea())

		DbSelectArea(cAliasTemp)
		(cAliasTemp)->(DbGoTop())


		// --- FASE 3: Exibição do MsSelect (MarkBrowse) PADRÃO ---
		cTitulo := IIf(cTipoAgrup == "FORN", "Seleção por Fornecedor", "Seleção por Modalidade de Pagamento")

		DEFINE MSDIALOG oDlg1 TITLE cTitulo From 9,0 To 400,800 PIXEL

		@002,025 BUTTON "Visualizar" SIZE 060, 015 PIXEL OF oDlg1 ACTION (lRet:= .T., oDlg1:End())
		@002,100 BUTTON "Fechar"     SIZE 060, 015 PIXEL OF oDlg1 ACTION (lRet:= .F., oDlg1:End())

		oGrid1 := MsSelect():New(cAliasTemp, "OK", "", aCamposGrid, .F., @cMarkSel, {30,1,150,400},,,)

		//oGrid1:bMark := {| | Disp()} //Exibe a Dialog
		ACTIVATE MSDIALOG oDlg1 CENTERED //ON INIT EnchoiceBar(oDlg,{|| oDlg:End()},{|| oDlg:End()})   //Fecha a Area e elimina os arquivos de apoio criados em disco.

		// 2. Exibe o MsSelect em um Dialog (Padrão Protheus, sem MVC)
		// O método Display() do MsSelect se auto-ativa em uma janela modal simples.
	Else
		lRet := .T.
	EndIf

	If lRet // Se o usuário confirmou na tela de seleção

		// Coleta as chaves selecionadas do arquivo temporário
		DbSelectArea(cAliasTemp)
		(cAliasTemp)->(DbGoTop())
		aChavesSel := {}

		While (cAliasTemp)->(!EOF())
			If (cAliasTemp)->OK == cMarkSel
				If cTipoAgrup == "FORN"
					AAdd(aChavesSel, {(cAliasTemp)->AGRUP_C1, (cAliasTemp)->AGRUP_C2})
				ElseIf cTipoAgrup == "MOD"
					AAdd(aChavesSel, {(cAliasTemp)->AGRUP_C1})
				Endif
			Endif
			(cAliasTemp)->(DbSkip())
		EndDo

	Endif

	// --- Limpeza do Alias Temporário ---
	(cAliasTemp)->(DbCloseArea())

	// --- FASE 4: Filtragem Final e Chamada u_ITMONIT ---

	If lRet .and. ((!Empty(aChavesSel) .AND. cTipoAgrup <> "ALL") .OR. (Empty(aChavesSel) .AND. cTipoAgrup == "ALL"))

		aRetFinal := U_MapeiaBorderos(aBorderos, aChavesSel, cTipoAgrup)

		If Len(aRetFinal) > 0
			// Chamada para a rotina final
			u_ITMONIT(aRetFinal, dDtPgto, cTipoAgrup, aChavesSel)

		Else
			MsgStop("Nenhum título individual corresponde ao agrupamento selecionado.", "Erro")
		Endif

	ElseIf Empty(aChavesSel)
		MsgStop("Nenhum título foi selecionado.", "Erro")
	Endif

	RestArea(cAreaAtual)
Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} U_MontaIN
Converte um array de borderôs em uma string formatada para cláusula SQL IN.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@param aArray, Array, Lista de borderôs.
@param cColuna, Character, Nome da coluna (não utilizado, mantido por compatibilidade).
@return cRet, Character, String formatada (ex: "'001','002'").
/*/
//-------------------------------------------------------------------
Static Function U_MontaIN(aArray As Array, cColuna As Character)
	Local cRet      As Character
	Local cValor    As Character
	Local nI        As Numeric

	cRet := ""

	For nI := 1 To Len(aArray)
		// Assumindo que aArray é composto por arrays, e a chave (NumBor) está na 1ª posição.
		// Formato esperado: { {NumBor1, Filial1}, {NumBor2, Filial2}, ... }
		cValor := Alltrim(aArray[nI][1])

		If !Empty(cValor)
			cRet += "'" + cValor + "',"
		Endif
	Next nI

	// Remove a última vírgula se houver
	If !Empty(cRet)
		cRet := SubStr(cRet, 1, Len(cRet) - 1)
	Endif

Return cRet


//-------------------------------------------------------------------
/*/{Protheus.doc} U_CpoForn
Define as colunas da MsSelect para o agrupamento por Fornecedor.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@return aCols, Array, Estrutura das colunas.
/*/
//-------------------------------------------------------------------
Static Function U_CpoForn()
	Local aCols As Array

	// As colunas devem corresponder exatamente ao SELECT gerado em U_QueryForn
	aCols := {;
		{ "OK"      	, , "M/D"           , "@!"},;
		{ "AGRUP_C1"  	, , "Código"        , "@!"},;
		{ "AGRUP_C2" 	, , "Loja"          , "@!"},;
		{ "AGRUP_D1"	, , "Razão Social"  , "@!"},;
		{ "AGRUP_D2"	, , "CNPJ"          , "@R! NN.NNN.NNN/NNNN-99"},;
		{ "VLR_TOTAL"	, , "Vlr Total (R$)", "@E 999,999,999,999,999.99"} }

Return aCols

//-------------------------------------------------------------------
/*/{Protheus.doc} U_QueryForn
Monta a query SQL para agrupar dados por Fornecedor.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@param cNumBorIN, Character, Lista de borderôs para cláusula IN.
@return cQuery, Character, Query SQL montada.
/*/
//-------------------------------------------------------------------
Static Function U_QueryForn(cNumBorIN As Character)
	Local cQuery As Character

	cQuery := " SELECT "
	cQuery += "   T.A2_COD, T.A2_LOJA, T.A2_NREDUZ, T.A2_CGC, SUM(T.E2_VALOR) AS VLR_TOTAL "
	cQuery += " FROM "

	// Subquery para obter os títulos e dados do fornecedor
	cQuery += " (SELECT "
	cQuery += "    SE2.E2_VALOR, SA2.A2_COD, SA2.A2_LOJA, SA2.A2_NREDUZ, SA2.A2_CGC, SE2.E2_NUMBOR "
	cQuery += "  FROM " + RetSqlName("SE2") + " SE2 (NOLOCK) "
	cQuery += "  INNER JOIN " + RetSqlName("SA2") + " SA2 (NOLOCK) ON "
	cQuery += "     SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
	cQuery += "  WHERE SE2.D_E_L_E_T_ = ' ' AND SA2.D_E_L_E_T_ = ' ' "

	// Filtra pelos borderôs marcados na tela principal
	cQuery += "    AND SE2.E2_NUMBOR IN (" + cNumBorIN + ") "

	cQuery += " ) T "

	// Agrupa e Soma
	cQuery += " GROUP BY T.A2_COD, T.A2_LOJA, T.A2_NREDUZ, T.A2_CGC "
	cQuery += " ORDER BY T.A2_COD, T.A2_LOJA "

Return cQuery

//-------------------------------------------------------------------
/*/{Protheus.doc} U_MapeiaBorderos
Filtra a lista original de borderôs, retornando apenas aqueles que contêm
títulos correspondentes aos agrupamentos (chaves) selecionados.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@param aBorderos, Array, Lista original de borderôs.
@param aChavesSel, Array, Chaves de agrupamento selecionadas.
@param cTipoAgrup, Character, Tipo de agrupamento.
@return aRetFinal, Array, Lista filtrada de borderôs.
/*/
//-------------------------------------------------------------------
Static Function U_MapeiaBorderos(aBorderos, aChavesSel, cTipoAgrup)

	Local aRetFinal 	  As Array
	Local cQuery          As Character
	Local cAliasFiltro    As Character
	Local cFiltroChaves   As Character

	aRetFinal := {}

	// 1. Constrói a cláusula WHERE para filtrar títulos (SE2) pelas chaves selecionadas
	If Len(aChavesSel) > 0
		cFiltroChaves := U_MontaFiltroChaves(aChavesSel, cTipoAgrup)
	EndIf

	// 2. Query para encontrar todos os borderôs distintos (NumBor, Filial) que atendem às chaves selecionadas
	cQuery := " SELECT DISTINCT SE2.E2_NUMBOR, SE2.E2_FILIAL "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 (NOLOCK) "
	cQuery += " INNER JOIN " + RetSqlName("SEA") + " SEA (NOLOCK) ON "
	cQuery += "    SEA.EA_FILIAL = SE2.E2_FILIAL AND SEA.EA_NUMBOR = SE2.E2_NUMBOR AND  SEA.D_E_L_E_T_ = ' ' "
	cQuery += " WHERE SE2.D_E_L_E_T_ = ' ' "
	If Len(aChavesSel) > 0
		cQuery += "   AND (" + cFiltroChaves + ") "
	EndIf
	// Filtra esta lista pelos borderôs marcados inicialmente (aBorderos)
	cFiltroInicial := U_MontaIN(aBorderos, "NUMBOR")
	cQuery += " AND SE2.E2_NUMBOR IN (" + cFiltroInicial + ") "

	cQuery := ChangeQuery(cQuery)
	cAliasFiltro := MPSysOpenQuery(cQuery)

	// 3. Monta o array final (aRetFinal) com base no resultado da query filtrada
	If (cAliasFiltro)->(!EOF())
		While (cAliasFiltro)->(!EOF())
			AAdd(aRetFinal, {(cAliasFiltro)->E2_NUMBOR, (cAliasFiltro)->E2_FILIAL})
			(cAliasFiltro)->(DbSkip())
		EndDo
	Endif

	(cAliasFiltro)->(DbCloseArea())

Return aRetFinal

//-------------------------------------------------------------------
/*/{Protheus.doc} MontaFiltroChaves
Gera a cláusula SQL WHERE baseada nas chaves de agrupamento selecionadas.

@type User Function
@author Wanderley M Silva
@since 19/11/2025
@param aChavesSel, Array, Chaves selecionadas.
@param cTipoAgrup, Character, Tipo de agrupamento.
@return cFiltro, Character, String com a cláusula WHERE.
/*/
//-------------------------------------------------------------------
User Function MontaFiltroChaves(aChavesSel, cTipoAgrup)
	Local cFiltro As Character
	Local nX      As Numeric

	cFiltro := ""

	If cTipoAgrup == "FORN"
		// Ex: (E2_FORNECE = 'F1' AND E2_LOJA = '01') OR (E2_FORNECE = 'F2' AND E2_LOJA = '02')
		For nX := 1 To Len(aChavesSel)
			// Assumindo aChavesSel[nX] = {cCod, cLoja}
			cFiltro += " (SE2.E2_FORNECE = '" + Alltrim(aChavesSel[nX][1]) + "' AND SE2.E2_LOJA = '" + Alltrim(aChavesSel[nX][2]) + "') OR "
		Next nX

	ElseIf cTipoAgrup == "MOD"
		// Lógica similar para Modalidade, assumindo campo EA_MODELO
		// Ex: EA_MODELO IN ('M1', 'M2', ...)
		For nX := 1 To Len(aChavesSel)
			// Assumindo aChavesSel[nX] = {cModelo}
			cFiltro += "'" + Alltrim(aChavesSel[nX][1]) + "',"
		Next nX
		cFiltro := " SEA.EA_MODELO IN (" + SubStr(cFiltro, 1, Len(cFiltro) - 1) + ")"

	Endif

	// Limpa o último ' OR ' se for Fornecedor
	If cTipoAgrup == "FORN" .And. Len(cFiltro) > 0
		cFiltro := SubStr(cFiltro, 1, Len(cFiltro) - 4) // Remove ' OR '
	Endif

Return cFiltro

//-------------------------------------------------------------------
/*/{Protheus.doc} U_CpoMod
Define as colunas da MsSelect para o agrupamento por Modalidade.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@return aCols, Array, Estrutura das colunas.
/*/
//-------------------------------------------------------------------
Static Function U_CpoMod()
	Local aCols As Array

	// As colunas devem corresponder exatamente ao SELECT gerado em U_QueryMod
	aCols := {;
		{ "OK"      	, , "M/D" 			 , "@!"},;
		{ "AGRUP_C1"	, , "Cód. Modalidade", "@!"},;
		{ "AGRUP_D1" 	, , "Descrição"      , "@!"},;
		{ "VLR_TOTAL"	, , "Vlr Total (R$)" , "@E 999,999,999,999,999.99"}    }

Return aCols

//-------------------------------------------------------------------
/*/{Protheus.doc} U_QueryMod
Monta a query SQL para agrupar dados por Modalidade de Pagamento.

@type Static Function
@author Wanderley M Silva
@since 19/11/2025
@param cNumBorIN, Character, Lista de borderôs para cláusula IN.
@return cQuery, Character, Query SQL montada.
/*/
//-------------------------------------------------------------------
Static Function U_QueryMod(cNumBorIN)
	Local cQuery As Character

	cQuery := " SELECT "
	cQuery += "   T.MODELO_PGTO, X5.X5_DESCRI, SUM(T.E2_VALOR) AS VLR_TOTAL "
	cQuery += " FROM "

	// Subquery para obter os títulos e o modelo de pagamento
	cQuery += " (SELECT SE2.E2_VALOR, SEA.EA_MODELO AS MODELO_PGTO, SE2.E2_FILIAL " // <== CORRIGIDO: Usando SEA.EA_MODELO
	cQuery += "  FROM " + RetSqlName("SE2") + " SE2 (NOLOCK) "
	cQuery += "  INNER JOIN " + RetSqlName("SEA") + " SEA (NOLOCK) ON "
	cQuery += "    SEA.EA_NUMBOR = SE2.E2_NUMBOR AND SEA.EA_FILIAL = SE2.E2_FILIAL AND SEA.EA_NUM = SE2.E2_NUM AND SEA.D_E_L_E_T_ = ' ' " // Adicionar join por todas as chaves se necessário
	cQuery += "  WHERE SE2.D_E_L_E_T_ = ' ' AND SE2.E2_NUMBOR IN (" + cNumBorIN + ") "
	cQuery += " ) T "

	// Busca a descrição na SX5 - Tabela 58 (Modalidade de Pagamento)
	cQuery += " INNER JOIN " + RetSqlName("SX5") + " X5 (NOLOCK) ON "
	cQuery += "  X5.X5_FILIAL = '" + XFilial("SX5") + "' AND X5.X5_TABELA = '58' AND X5.X5_CHAVE = T.MODELO_PGTO " // <== Usando T.MODELO_PGTO
	cQuery += "  WHERE X5.D_E_L_E_T_ = ' ' "

	// Agrupa e Soma
	cQuery += " GROUP BY T.MODELO_PGTO, X5.X5_DESCRI " // <== Usando T.MODELO_PGTO
	cQuery += " ORDER BY T.MODELO_PGTO " // <== Usando T.MODELO_PGTO

Return(cQuery)


//-------------------------------------------------------------------
/*/{Protheus.doc} vlTotBor
Calcula o valor total de um borderô específico.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@param _FILIAL, Character, Filial do borderô.
@param _NUMBOR, Character, Número do borderô.
@return nRet, Numeric, Valor total.
/*/
//-------------------------------------------------------------------
Static Function vlTotBor(_FILIAL, _NUMBOR)
	nRet := 0

	cQueryTMP := " SELECT SUM(E2_VALOR) AS VLR "
	cQueryTMP += " FROM " + RetSqlName("SE2") + " "
	cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
	cQueryTMP += " AND E2_FILIAL = '"+_FILIAL+"'  "
	cQueryTMP += " AND E2_NUMBOR = '"+_NUMBOR+"'  "
	cQueryTMP := ChangeQuery(cQueryTMP)
	QRY_DAD   := MPSysOpenQuery(cQueryTMP)

	nRet := (QRY_DAD)->VLR

	(QRY_DAD)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} PEGMARC
Retorna um array com os números dos borderôs marcados no Grid 2 (TTG2).

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@return aRet, Array, Lista de números de borderôs.
/*/
//-------------------------------------------------------------------
Static Function PEGMARC()
	Local aRet := {}

	TTG2->(dbGoTop())
	while !TTG2->(EOF())
		If !Empty(TTG2->OK)
			Aadd(aRet, TTG2->E2_NUMBOR)
		Endif
		TTG2->(dbSkip())
	end
Return aRet


//-------------------------------------------------------------------
/*/{Protheus.doc} fLegenda
Exibe a tela de legendas de cores utilizadas no monitor.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function fLegenda()
	Local aLegenda := {}

	//Monta as legendas (Cor, Legenda)
	aAdd(aLegenda,{"BR_AMARELO"   , "Pendente de aprovação de coordenadores"})
	aAdd(aLegenda,{"BR_VIOLETA"   , "Pendente de aprovação - diretoria"})
	aAdd(aLegenda,{"BR_VERDE"     , "Totalmente aprovado(bilateral)"})
	aAdd(aLegenda,{"BR_AZUL_CLARO", "Totalmente aprovado diretoria (unilateral)"})
	aAdd(aLegenda,{"BR_BRANCO"    , "Sem Classificação definida"})

	//Chama a função que monta a tela de legenda
	BrwLegenda("Legendas", "Sub Título", aLegenda)
Return


//-------------------------------------------------------------------
/*/{Protheus.doc} CAOCPT02
Alimenta o Grid 1 (Empresas) e inicia a carga do Grid 2 (Borderôs).

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 15/12/2024
@param _oMark, Object, Objeto MsSelect Grid 1.
@param _oMark2, Object, Objeto MsSelect Grid 2.
@param _grupEmp, Character, Filtro de grupo.
@param _dDtPgto, Date, Data Pagamento.
@param _dDtpgftd, Date, Data Futura De.
@param _dDtpgfta, Date, Data Futura Ate.
/*/
//-------------------------------------------------------------------
Static Function CAOCPT02( _oMark, _oMark2, _grupEmp,  _dDtPgto, _dDtpgftd, _dDtpgfta )   //FUNÇÃO QUE ALIMENTA O PRIMEIRO GRID DE EMPRESAS
	Local aArea     := FWGetArea()
	Local aEmpresas := {}
	Local nAtual    := 1
	Local nValtot   := 0
	Local nNumBor   := 0
	Local cFiltroSt := ""

	Local lRet      := .F.
	Local aExitRet  := {}

	Default _dDtPgto 	:= CtoD("//")
	Default _dDtpgftd 	:= CtoD("//")
	Default _dDtpgfta	:= CtoD("//")

	// Define o filtro de status:
	// Se estiver em modo "Apenas Diretoria" (lOnlyDir), filtra só 'L'.
	// Caso contrário, traz tudo que é pendente ('E' = Coord ou 'L' = Dir).
	If Type("lOnlyDir") == "L" .And. lOnlyDir
		cFiltroSt := "'L'"
	Else
		cFiltroSt := "'E','L'"
	EndIf

	//Carrega as empresas para a variável
	aEmpresas := FWLoadSM0()

	//Percorre as empresas
	//For nAtual := 1 To Len(aEmpresas)
	cCod  := aEmpresas[nAtual][3]
	cFil  := SUBSTR(aEmpresas[nAtual][2],1,4)
	cDesc := iif(valtype(aEmpresas[nAtual][19])=="U","",aEmpresas[nAtual][19])
	nNumBor := numbor(SUBSTR(aEmpresas[nAtual][2],1,4),_dDtPgto, _dDtpgftd, _dDtpgfta, cFiltroSt)
	nValtot := vltBor(SUBSTR(aEmpresas[nAtual][2],1,4),_dDtPgto, _dDtpgftd, _dDtpgfta, cFiltroSt)

	if aEmpresas[nAtual][11] .AND.nNumBor > 0
		//aadd(aExistEmp, cCod )
		RecLock("TTG", .T.)
		TTG->E2_CEMP    := cCod
		TTG->E2_EMPRE   := cDesc
		TTG->E2_FILIAL  := cFil
		TTG->E2_CNPJ    := aEmpresas[nAtual][18]
		TTG->E2_QTDTIT   := nNumBor
		TTG->E2_MONT    := nValtot

		lRet := CAOCPT03(cFil, _dDtPgto, _dDtpgftd, _dDtpgfta, .F. , .F.) //<== Ultimo .F. Inserido por Rodrigo Salomão 13/10/2025
		IF lRet
			aadd(aExitRet, "01")
		ENDIF

			/*///Inseridor por Rodrigo Salomao 13/10/2025 ///INICIO///
		IF lRet .AND. LEN(aExitRet) == 1
			If TTG2->(LastRec()) == 0
				RecLock("TTG2", .T.)
				TTG2->E2_FILIAL  	:= ""
				TTG2->E2_NUMBOR 	:= ""
				TTG2->E2_QTDTI 		:= 0
				TTG2->E2_SALDBOR  	:= 0
				TTG2->EA_APROVAC 	:= ""
				TTG2->EA_DESCSTA 	:= ""
				MsunLock()
			EndIf
		EndIf
			/*///Inseridor por Rodrigo Salomao 13/10/2025 ///FINAL///

	endif  // <== Esse aqui estava faltando
	//Next

	TTG->(dbGoTop())
	TTG2->(dbGoTop())
	_oMark:oBrowse:Refresh()
	_oMark2:oBrowse:Refresh()

	FWRestArea(aArea)

Return


//-------------------------------------------------------------------
/*/{Protheus.doc} numbor
Conta a quantidade de borderôs distintos para uma empresa/período.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function numbor(cCod,_dDtPgto, _dDtpgftd,_dDtpgfta,cStatus )  // CORRIGIDO O NUMERO DE PROPOSTAS DIA 27.01.2025 - GRID 01
	nRet := 0

	cQueryTMP := " SELECT COUNT(*) AS QTD "
	cQueryTMP += " FROM " + RetSqlName("SEA") + " "
	cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
	cQueryTMP += " AND EA_FILIAL = '"+cCod+"'  "
	// Filtra apenas os status desejados (Pendentes)
	cQueryTMP += " AND EA_APROVAC IN (" + cStatus + ")

	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQueryTMP += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(dDtPgto) // alterado por rodrigo
			cQueryTMP += " AND EA_XDTPAG = '"+DtoS(dDtPgto)+"'  " // alterado por rodrigo
		endif
	endif
	cQueryTMP := ChangeQuery(cQueryTMP)
	QRY_DAD   := MPSysOpenQuery(cQueryTMP)

	nRet := (QRY_DAD)->QTD

	(QRY_DAD)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} vltBor
Soma o valor total dos títulos em borderôs para uma empresa/período.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function vltBor(cCod,_dDtPgto, _dDtpgftd, _dDtpgfta, cStatus) //CORRIGIDO O VALOR DAS PROPOSTAS DOS BORDERÔS DIA 28.01.2025 - GRID 01
	Local nRet := 0

	cQueryTMP := " SELECT SUM(E2_VALOR) AS VLR " // FAZ A SOMA DOS TITULOS QUE ESTÃO EM BORDERÔS
	cQueryTMP += " FROM " + RetSqlName("SE2") + " "
	cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
	cQueryTMP += " AND E2_FILIAL = '"+cCod+"'  "
	cQueryTMP += " AND E2_NUMBOR IN (  "
	cQueryTMP += " SELECT DISTINCT(EA_NUMBOR) "
	cQueryTMP += " FROM " + RetSqlName("SEA") + " "
	cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
	// Filtra apenas os status desejados na subquery também
	cQueryTMP += "     AND EA_APROVAC IN (" + cStatus + ") "

	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQueryTMP += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(_dDtPgto)
			cQueryTMP += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
		endif
	endif
	cQueryTMP += " AND EA_FILIAL = '"+cCod+"' ) "

	cQueryTMP := ChangeQuery(cQueryTMP)
	QRY_TMP   := MPSysOpenQuery(cQueryTMP)

	nRet := (QRY_TMP)->VLR

	(QRY_TMP)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} CAOCPT03
Carrega o Grid 2 (TTG2) com os borderôs das empresas selecionadas.

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 15/12/2024
@param cGrpEmp, Character, Grupo de empresas.
@param _dDtPgto, Date, Data pgto.
@param _dDtpgftd, Date, Data futura De.
@param _dDtpgfta, Date, Data futura Ate.
@param lRef, Logical, Indicador de refresh.
@param lTTG2, Logical, Indica se carrega TTG2.
/*/
//-------------------------------------------------------------------
Static Function CAOCPT03(cGrpEmp, _dDtPgto, _dDtpgftd, _dDtpgfta, lRef, lTTG2)//<== lTTG2 inserido por Rodrigo Salomão 13/10/2025
	Local aArea		:= FWGetArea()
	Local aExistEmp := {}
	Local _GrpEmp   := iif(Empty(cGrpEmp), CEMPANT, cGrpEmp)

	Local aEmpresas := FWLoadSM0()
	Local nAtual    := 1
	Local lVazio    := .F.

	//Percorre as empresas
	IF lRef
		//For nAtual  := 1 To Len(aEmpresas)
		cCod    := aEmpresas[nAtual][3]
		cFil    := SUBSTR(aEmpresas[nAtual][2],1,4) // Filial
		cDesc   := iif(valtype(aEmpresas[nAtual][19])=="U","",aEmpresas[nAtual][19])
		if (ascan(aExistEmp,cCod) == 0 .AND. cDesc != "" .AND. _GrpEmp == aEmpresas[nAtual][01] )
			aadd(aExistEmp, cCod )
			cQueryTMP := " SELECT EA_FILIAL,EA_NUMBOR,EA_APROVAC, EA_PORTADO, EA_AGEDEP, EA_NUMCON "
			cQueryTMP += " FROM " + RetSqlName("SEA") + " "
			cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
			cQueryTMP += " AND EA_FILIAL = '"+cFil+"'  "
			If !lOnlyDir
				cQueryTMP += " AND EA_APROVAC IN ('E', 'L') " //, 'D', 'M'
			Else
				cQueryTMP += " AND EA_APROVAC = 'L' " //, 'D', 'M'
			EndIf

			if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
				cQueryTMP += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
			else
				if !Empty(_dDtPgto)
					cQueryTMP += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
				endif
			endif

			cQueryTMP := ChangeQuery(cQueryTMP)
			QRYTMP    := MPSysOpenQuery(cQueryTMP)

			///if lTTG2 Inseridor por Rodrigo Salomao 13/10/2025 ///INICIO///
			if lTTG2
				while (QRYTMP)->(!EOF())
					if (ascan(aExistEmp,(QRYTMP)->EA_NUMBOR) == 0 )
						aadd(aExistEmp, (QRYTMP)->EA_NUMBOR )
						RecLock("TTG2", .T.)
						TTG2->E2_FILIAL  	:= (QRYTMP)->EA_FILIAL
						TTG2->E2_FILORIG  	:= (QRYTMP)->EA_FILORIG
						TTG2->E2_NUMBOR 	:= (QRYTMP)->EA_NUMBOR
						TTG2->E2_QTDTI 		:= QtdTit(cFil, (QRYTMP)->EA_NUMBOR)
						TTG2->E2_SALDBOR  	:= vlTotBor(cFil, (QRYTMP)->EA_NUMBOR)
						TTG2->EA_PORTADO  	:= (QRYTMP)->EA_PORTADO
						TTG2->EA_AGEDEP  	:= (QRYTMP)->EA_AGEDEP
						TTG2->EA_NUMCON  	:= (QRYTMP)->EA_NUMCON


						TTG2->EA_APROVAC 	:= (QRYTMP)->EA_APROVAC
						IF (QRYTMP)->EA_APROVAC == "M"
							TTG2->EA_DESCSTA 	:= "Aprovado pela diretoria (unilateral)"
						ELSEIF (QRYTMP)->EA_APROVAC == "E"
							TTG2->EA_DESCSTA 	:= "Pendente de aprovação de coordenadores"
						ELSEIF (QRYTMP)->EA_APROVAC == "L"
							TTG2->EA_DESCSTA 	:= "Pendente de aprovação - diretoria"
						ELSEIF (QRYTMP)->EA_APROVAC == "D"
							TTG2->EA_DESCSTA 	:= "Totalmente aprovado(bilateral)"
						ENDIF
						MsunLock()
					endif
					(QRYTMP)->(DBSKIP())
					LOOP
				end
			Endif
			///if lTTG2 Inseridor por Rodrigo Salomao 13/10/2025 ///FINAL///
			(QRYTMP)->(DbCloseArea())
		endif
		//Next
	ELSE
		cFil 	  := _GrpEmp

		cQueryTMP := " SELECT EA_FILIAL,EA_NUMBOR,EA_APROVAC,EA_PORTADO, EA_AGEDEP, EA_NUMCON  "
		cQueryTMP += " FROM " + RetSqlName("SEA") + " "
		cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
		cQueryTMP += " AND EA_FILIAL = '"+cFil+"'  "

		If !lOnlyDir
			cQueryTMP += " AND EA_APROVAC IN ('E', 'L') " //, 'D', 'M'
		Else
			cQueryTMP += " AND EA_APROVAC = 'L' " //, 'D', 'M'
		EndIf

		if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
			cQueryTMP += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
		else
			if !Empty(_dDtPgto)
				cQueryTMP += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
			endif
		endif

		cQueryTMP := ChangeQuery(cQueryTMP)
		QRYTMP   := MPSysOpenQuery(cQueryTMP)

		if empty((QRYTMP)->EA_NUMBOR)
			lVazio := .T.
		endif

		///Inseridor por Rodrigo Salomao 13/10/2025 ///INICIO///
		if lTTG2
			while (QRYTMP)->(!EOF())
				if (ascan(aExistEmp,(QRYTMP)->EA_NUMBOR) == 0 )
					aadd(aExistEmp, (QRYTMP)->EA_NUMBOR )
					RecLock("TTG2", .T.)
					TTG2->E2_FILIAL  	:= (QRYTMP)->EA_FILIAL
					//TTG2->E2_FILORIG  	:= (QRYTMP)->EA_FILORIG
					TTG2->E2_NUMBOR 	:= (QRYTMP)->EA_NUMBOR
					TTG2->E2_QTDTI 		:= QtdTit(cFil, (QRYTMP)->EA_NUMBOR)
					TTG2->EA_PORTADO  	:= (QRYTMP)->EA_PORTADO
					TTG2->EA_AGEDEP  	:= (QRYTMP)->EA_AGEDEP
					TTG2->EA_NUMCON  	:= (QRYTMP)->EA_NUMCON
					TTG2->E2_SALDBOR  	:= vlTotBor(cFil, (QRYTMP)->EA_NUMBOR)
					TTG2->EA_APROVAC 	:= (QRYTMP)->EA_APROVAC
					IF (QRYTMP)->EA_APROVAC == "M"
						TTG2->EA_DESCSTA 	:= "Aprovado pela diretoria (unilateral)"
					ELSEIF (QRYTMP)->EA_APROVAC == "E"
						TTG2->EA_DESCSTA 	:= "Pendente de aprovação de coordenadores"
					ELSEIF (QRYTMP)->EA_APROVAC == "L"
						TTG2->EA_DESCSTA 	:= "Pendente de aprovação - diretoria"
					ELSEIF (QRYTMP)->EA_APROVAC == "D"
						TTG2->EA_DESCSTA 	:= "Totalmente aprovado(bilateral)"
					ENDIF
					MsunLock()
					LOOP
				endif
				(QRYTMP)->(DBSKIP())
			end
		Endif
		///Inseridor por Rodrigo Salomao 13/10/2025 ///FINAL///

		(QRYTMP)->(DbCloseArea())
	ENDIF

	CAOCPT04(cGrpEmp, _dDtPgto, _dDtpgftd, _dDtpgfta, .F.) //segundo grid - detalhamento de borderôes

	FWRestArea(aArea)
Return lVazio

//-------------------------------------------------------------------
/*/{Protheus.doc} CAOCPT04
Carrega o Grid 3 (TTG3) com totalizadores por status de aprovação.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function CAOCPT04(cGrpEmp, _dDtPgto, _dDtpgftd, _dDtpgfta, lRef)
	Local aArea		:= FWGetArea()
	Local aExistEmp := {}
	Local _GrpEmp   := iif(Empty(cGrpEmp), CEMPANT, cGrpEmp)

	Local aEmpresas := FWLoadSM0()
	Local nAtual    := 1

	//Percorre as empresas
	IF lRef
		//For nAtual  := 1 To Len(aEmpresas)
		cCod    := aEmpresas[nAtual][3]
		cFil    := SUBSTR(Empresas[nAtual][2],1,4)
		cDesc   := iif(valtype(aEmpresas[nAtual][19])=="U","",aEmpresas[nAtual][19])
		if (ascan(aExistEmp,cCod) == 0 .AND. cDesc != "" .AND. _GrpEmp == aEmpresas[nAtual][01] )
			aadd(aExistEmp, cCod )
			cQRY04 := " SELECT * "
			cQRY04 += " FROM " + RetSqlName("SEA") + " "
			cQRY04 += " WHERE D_E_L_E_T_ = ' '  "
			cQRY04 += " AND EA_FILIAL = '"+cFil+"'  "
			cQRY04 += " AND EA_APROVAC <> ' '  "

			if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
				cQRY04 += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
			else
				if !Empty(_dDtPgto)
					cQRY04 += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
				endif
			endif

			cQRY04 := ChangeQuery(cQRY04)
			QRY04  := MPSysOpenQuery(cQRY04)

			RecLock("TTG3", .T.)
			TTG3->EA_CONT 		:= BorCont((QRY04)->EA_APROVAC,_dDtPgto, _dDtpgftd, _dDtpgfta)
			TTG3->E2_SDEMP  	:= sldEmp((QRY04)->EA_APROVAC,_dDtPgto, _dDtpgftd, _dDtpgfta)
			TTG3->EA_APROVAC 	:= (QRY04)->EA_APROVAC
			MsunLock()
			(QRY04)->(DbCloseArea())
		endif
		//Next
	ELSE
		cFil   := SUBSTR(_GrpEmp,1,4)
		cQRY04 := " SELECT COUNT( DISTINCT(EA_NUMBOR) ) AS QTD, EA_FILIAL, EA_APROVAC "
		cQRY04 += " FROM " + RetSqlName("SEA") + " "
		cQRY04 += " WHERE D_E_L_E_T_ = ' '  "
		cQRY04 += " AND EA_FILIAL = '"+cFil+"'  "
		cQRY04 += " AND EA_APROVAC <> ' '  "

		if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
			cQRY04 += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
		else
			if !Empty(_dDtPgto)
				cQRY04 += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
			endif
		endif
		cQRY04 += " GROUP BY EA_FILIAL, EA_APROVAC "

		cQRY04 := ChangeQuery(cQRY04)
		QRY04 := MPSysOpenQuery(cQRY04)

		//limpa a tabela
		dbSelectArea("TTG3")
		dbGotop()
		while !TTG3->(EOF())
			Reclock("TTG3",.f.)
			TTG3->(dbDelete())
			MSUnlock()
			TTG3->(dbSkip())
		end
		//
		while !(QRY04)->(EOF())
			RecLock("TTG3", .T.)
			TTG3->EA_CONT 		:= (QRY04)->QTD
			TTG3->E2_SDEMP  	:= sldEmp((QRY04)->EA_APROVAC,_dDtPgto, _dDtpgftd, _dDtpgfta, (QRY04)->EA_FILIAL)
			TTG3->EA_APROVAC 	:= (QRY04)->EA_APROVAC
			MsunLock()
			(QRY04)->(dbSkip())
		end

		(QRY04)->(DbCloseArea())
	ENDIF

	FWRestArea(aArea)
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} QtdTit
Retorna a quantidade de títulos em um borderô.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function QtdTit(_FILIAL, _NUMBOR)
	Local nRet := 0

	cQueryTMP := " SELECT count(*) as Qtd "
	cQueryTMP += " FROM " + RetSqlName("SEA") + " "
	cQueryTMP += " WHERE D_E_L_E_T_ = ' '  "
	cQueryTMP += " AND EA_FILIAL = '"+_FILIAL+"'  "
	cQueryTMP += " AND EA_NUMBOR = '"+_NUMBOR+"'  "
	cQueryTMP := ChangeQuery(cQueryTMP)
	QRY_DAD   := MPSysOpenQuery(cQueryTMP)

	nRet := (QRY_DAD)->QTD

	(QRY_DAD)->(DbCloseArea())

Return nRet


//-------------------------------------------------------------------
/*/{Protheus.doc} BorCont
Conta borderôs por status de aprovação.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function BorCont(cAprov,_dDtPgto, _dDtpgftd,_dDtpgfta )  // CORRIGIDO O NUMERO DE PROPOSTAS DIA 27.01.2025 - GRID 01
	nRet := 0

	cQRY04 := " SELECT COUNT( DISTINCT(EA_NUMBOR) ) AS QTD "
	cQRY04 += " FROM " + RetSqlName("SEA") + " "
	cQRY04 += " WHERE D_E_L_E_T_ = ' '  "
	cQRY04 += " AND EA_FILIAL = '"+cFil+"'  "
	cQRY04 += " AND EA_APROVAC = '"+cAprov+"'  "
	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQRY04 += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(_dDtPgto)
			cQRY04 += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
		endif
	endif
	cQRY04 := ChangeQuery(cQRY04)
	QRY_DAD   := MPSysOpenQuery(cQRY04)

	nRet := (QRY_DAD)->QTD

	(QRY_DAD)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} sldEmp
Soma valores por status de aprovação.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function sldEmp(cAprov,_dDtPgto, _dDtpgftd, _dDtpgfta, cCod) //CORRIGIDO O VALOR DAS PROPOSTAS DOS BORDERÔS DIA 28.01.2025 - GRID 01
	Local nRet := 0

	cQRY041 := " SELECT SUM(E2_VALOR) AS VLR " // FAZ A SOMA DOS TITULOS QUE ESTÃO EM BORDERÔS
	cQRY041 += " FROM " + RetSqlName("SE2") + " "
	cQRY041 += " WHERE D_E_L_E_T_ = ' '  "
	cQRY041 += " AND E2_FILIAL = '"+cCod+"'  "
	cQRY041 += " AND E2_NUMBOR IN (  "
	cQRY041 += " SELECT DISTINCT(EA_NUMBOR) "
	cQRY041 += " FROM " + RetSqlName("SEA") + " "
	cQRY041 += " WHERE D_E_L_E_T_ = ' '  "
	cQRY041 += " AND EA_APROVAC = '"+cAprov+"' " //CORRIGIDO PARA SÓ FAZER A SOMA DOS TITULOS DOS BORDERÔS QUE POSSUEM O CAMPO EA_APROVAC DIFERENTE DE VAZIO DIA 28.01
	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQRY041 += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(_dDtPgto)
			cQRY041 += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
		endif
	endif
	cQRY041 += " AND EA_FILIAL = '"+cFil+"' ) "

	cQRY041 := ChangeQuery(cQRY041)
	QRY_TMP   := MPSysOpenQuery(cQRY041)

	nRet := (QRY_TMP)->VLR

	(QRY_TMP)->(DbCloseArea())

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} contBor
Conta a quantidade de TÍTULOS (SE2) filtrados por status do borderô.
Ajustado para refletir volume de documentos e não de pacotes.

@type Static Function
@author João Victor Guimarães 
@since 15/12/2024
@history 05/12/2025;Wanderley m Silva;Ajuste Chamado 000443
/*/
//-------------------------------------------------------------------
Static Function contBor(cFil, _dDtPgto, _dDtpgftd, _dDtpgfta, cAprov )

	Local nQtdpBor := 0
	Local cQueri   := ""

	cQueri += " SELECT COUNT(*) AS QTD "
	cQueri += " FROM " + RetSqlName("SEA")
	cQueri += " WHERE D_E_L_E_T_ = ' ' "
	if !Empty(cFil)
		cQueri += " AND EA_FILIAL = '"+cFil+"'  "
	endif
	cQueri += " AND EA_APROVAC IN ( "+cAprov+" ) "
	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQueri += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(_dDtPgto)
			cQueri += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
		endif
	endif
	cQueri  := ChangeQuery(cQueri)
	QRY_DAD := MPSysOpenQuery(cQueri)

	nQtdpBor := (QRY_DAD)->QTD

	(QRY_DAD)->(DbCloseArea())

Return nQtdpBor

//-------------------------------------------------------------------
/*/{Protheus.doc} vlrEmp
Soma valor total dos títulos por status.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function vlrEmp(cCod, _dDtPgto, _dDtpgftd, _dDtpgfta, cAprov)
	Local nRet 		:= 0
	Local aBorderos := BordSom(cCod, _dDtPgto, _dDtpgftd, _dDtpgfta, cAprov)
	Local X         := 0

	For X := 1 to Len(aBorderos)
		cQRY041 := " SELECT SUM(E2_VALOR) AS VLR " // FAZ A SOMA DOS TITULOS QUE ESTÃO EM BORDERÔS
		cQRY041 += " FROM " + RetSqlName("SE2") + " "
		cQRY041 += " WHERE D_E_L_E_T_ = ' '  "
		if !Empty(cCod)
			cQRY041 += " AND E2_FILIAL = '"+cCod+"'  "
		endif
		cQRY041 += " AND E2_NUMBOR = '"+aBorderos[x]+"'  "

		cQRY041 := ChangeQuery(cQRY041)
		QRY_TMP   := MPSysOpenQuery(cQRY041)

		nRet += (QRY_TMP)->VLR

		(QRY_TMP)->(DbCloseArea())
	Next

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} BordSom
Retorna array de borderôs para soma (auxiliar).

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function BordSom(cCod, _dDtPgto, _dDtpgftd, _dDtpgfta, cAprov)
	Local aRet := {}

	cQRY041 := " SELECT DISTINCT(EA_NUMBOR) AS BORDER"
	cQRY041 += " FROM " + RetSqlName("SEA") + " "
	cQRY041 += " WHERE D_E_L_E_T_ = ' '  "
	cQRY041 += " AND EA_APROVAC IN ( "+cAprov+" )  " //CORRIGIDO PARA SÓ FAZER A SOMA DOS TITULOS DOS BORDERÔS QUE POSSUEM O CAMPO EA_APROVAC DIFERENTE DE VAZIO DIA 28.01
	if !Empty(_dDtpgftd) .and. !Empty(_dDtpgfta)
		cQRY041 += " AND EA_XDTPAG BETWEEN '"+DtoS(_dDtpgftd)+"' AND '"+DtoS(_dDtpgfta)+"'  "
	else
		if !Empty(_dDtPgto)
			cQRY041 += " AND EA_XDTPAG = '"+DtoS(_dDtPgto)+"'  "
		endif
	endif
	if !Empty(cCod)
		cQRY041 += " AND EA_FILIAL = '"+cCod+"'  "
	endif

	cQRY041 := ChangeQuery(cQRY041)
	QRY_TMP := MPSysOpenQuery(cQRY041)

	while !(QRY_TMP)->(EOF())
		aadd(aRet, (QRY_TMP)->BORDER )
		(QRY_TMP)->(dbSkip())
	end

	(QRY_TMP)->(DbCloseArea())

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} contBorRejeitados
Conta a quantidade de borderôs rejeitados (Tabela ZH2).

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
@history 05/12/2025;Wanderley m Silva;Ajuste Chamado 000443
/*/
//-------------------------------------------------------------------
Static Function contBorRejeitados(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)
	Local nQtdRej := 0
	Local cQuery := ""

	// ALTERAÇÃO: Conta todos os registros (Títulos) em vez de borderôs distintos
	cQuery += "SELECT COUNT(*) AS QTD "
	cQuery += "FROM " + RetSqlName("ZH2") + " "
	cQuery += "WHERE D_E_L_E_T_ = ' ' "

	If !Empty(dDtpgftd) .and. !Empty(dDtpgfta)
		cQuery += "AND ZH2_DTPAGB BETWEEN '" + DtoS(dDtpgftd) + "' AND '" + DtoS(dDtpgfta) + "' "
	ElseIf !Empty(dDtPgto)
		cQuery += "AND ZH2_DTPAGB = '" + DtoS(dDtPgto) + "' "
	EndIf

	If !Empty(cCodGrp)
		cQuery += "AND ZH2_FILIAL = '" + cCodGrp + "' "
	EndIf

	TcQuery cQuery New Alias "QZH2"

	If !QZH2->(EOF())
		nQtdRej := QZH2->QTD
	EndIf

	QZH2->(DbCloseArea())

Return nQtdRej

//-------------------------------------------------------------------
/*/{Protheus.doc} vlrBorRejeitados
Soma o valor dos títulos rejeitados (Tabela ZH2).

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function vlrBorRejeitados(cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)
	Local nVlrRej := 0
	Local cQuery := ""

	cQuery += "SELECT SUM(ZH2_VALOR) AS VALOR "
	cQuery += "FROM " + RetSqlName("ZH2") + " "
	cQuery += "WHERE D_E_L_E_T_ = ' ' "

	If !Empty(dDtpgftd) .and. !Empty(dDtpgfta)
		cQuery += "AND ZH2_DTPAGB BETWEEN '" + DtoS(dDtpgftd) + "' AND '" + DtoS(dDtpgfta) + "' "
	ElseIf !Empty(dDtPgto)
		cQuery += "AND ZH2_DTPAGB = '" + DtoS(dDtPgto) + "' "
	EndIf

	If !Empty(cCodGrp)
		cQuery += "AND ZH2_FILIAL = '" + cCodGrp + "' "
	EndIf

	TcQuery cQuery New Alias "QZH2"

	If !QZH2->(EOF())
		nVlrRej := QZH2->VALOR
	EndIf

	QZH2->(DbCloseArea())

Return nVlrRej


//-------------------------------------------------------------------
/*/{Protheus.doc} LibMassa
Libera ou aprova borderôs em massa (seleção múltipla).
Integra com rotina CNAB se necessário.

@type Static Function
@author João Victor Guimarães / Rodrigo Salomão
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function LibMassa()
	Local cNumBor := ""
	Local cFilialBor := ""
	Local cStatusAtual := ""
	Local cStat := ""
	Local lAprov := .F.
	Local lLib := .F.
	Local cGrpApr := SuperGetMV("CA_GRPAPRV", .F., "")
	Local cGrpLib := SuperGetMV("CA_GRPLIBE", .F., "")
	Local cCodUsr := RetCodUsr()
	Local cQuery := ""
	Local nQtdAtu := 0
	Local cLogIgnorados := ""
	Local cBcoVal       := ""
	Local cAgeVal       := ""
	Local cCtaVal       := ""

	// Array de controle para aglutinação/CNAB
	Local _Marcado  := {}

	// Verifica permissões do usuário
	lAprov := (cCodUsr $ cGrpApr)
	lLib   := (cCodUsr $ cGrpLib)

	If !(lAprov .OR. lLib)
		MsgStop("Usuário sem permissão para liberar ou aprovar. Acione a TI.", "Atenção")
		Return
	EndIf

	/*
	// Verifica pendências (Alerta de Coordenadores)
	TTG2->(dbGoTop())
	While !TTG2->(EOF())
		cNumBor := TTG2->E2_NUMBOR
		cFilialBor := TTG2->E2_FILIAL

		IF Select("QSTATUS")
			QSTATUS->(DbCloseArea())
		EndIf

		cQuery := "SELECT EA_APROVAC FROM " + RetSqlName("SEA") + " "
		cQuery += "WHERE EA_NUMBOR = '" + cNumBor + "' AND D_E_L_E_T_ = ' '"
		TcQuery cQuery New Alias "QSTATUS"

		If !QSTATUS->(EOF())
			cStatusAtual := QSTATUS->EA_APROVAC

			If cStatusAtual == "E" .AND. lAprov .AND. ascan(aEmpresasPendentes, cFilialBor) == 0
				AAdd(aEmpresasPendentes, cFilialBor)
				AAdd(aAlertas, "Empresa " + cFilialBor + " proposta(s) de pagamentos pendente(s)." + CRLF)
			EndIf
		EndIf
		QSTATUS->(DbCloseArea())
		TTG2->(DbSkip())
	EndDo

	If Len(aAlertas) > 0 .AND. lLib
		For nX := 1 To Len(aAlertas)
			cMsgAlerta += aAlertas[nX]
		Next
		cMsgAlerta += CRLF + " de análises de coordenadores. Deseja continuar?"
		If !MsgYesNo(cMsgAlerta, "Atenção!")
			Return
		EndIf
	EndIf
	*/

			cAlertMsg += "Confirma liberação dos borderôs marcados?"
			IF !MsgYesNo(cAlertMsg, "Atenção!")
				RETURN
			ENDIF


			// Aplica as liberações/aprovações
			TTG2->(dbGoTop())
			While !TTG2->(EOF())
				cNumBor := TTG2->E2_NUMBOR
				cFilialBor := TTG2->E2_FILIAL

				cQuery := "SELECT EA_APROVAC FROM " + RetSqlName("SEA") + " "
				cQuery += "WHERE EA_NUMBOR = '" + cNumBor + "' AND D_E_L_E_T_ = ' '"
				TcQuery cQuery New Alias "QSTATUS"

				If !QSTATUS->(EOF())
					cStatusAtual := QSTATUS->EA_APROVAC
					cStat := ""

					// CORREÇÃO HIERARQUIA: COORDENADOR SÓ MEXE EM AMARELO ('E')
					If lAprov .And. !lLib .And. cStatusAtual <> "E"
						cLogIgnorados += cNumBor + ", "
						QSTATUS->(DbCloseArea())
						TTG2->(DbSkip())
						LOOP
					EndIf

					If cStatusAtual == "E"
						If !VldSEE(cFilialBor, cBcoVal, cAgeVal, cCtaVal)
							// Adiciona ao log de ignorados com motivo específico
							cLogIgnorados += cNumBor + " (Erro Config Bco), "
							QSTATUS->(DbCloseArea())
							TTG2->(DbSkip())
							LOOP // Pula este borderô
						EndIf
					EndIf

					IF (lAprov .AND. cStatusAtual == "E")
						cStat := "L"
					ELSEIF (lLib .AND. cStatusAtual == "L")
						cStat := "M"
					ELSEIF (lLib .AND. cStatusAtual == "E")
						cStat := "D"
					ENDIF

					// <-- ALTERAÇÃO: Coleta {Numero, Filial} para a rotina F0102010
					IF lLib .AND. cStat $ "D,M"
						// Verifica se já adicionou este borderô (pelo número)
						If AScan(_Marcado, {|x| x[1] == cNumBor}) == 0
							// Adiciona o par { NUMERO, FILIAL }
							AAdd(_Marcado, { cNumBor, cFilialBor })
						EndIf
					ENDIF
					// ---

					if !Empty(cStat) .AND. cStat $ "ELDM"
						if Select("QRYSEA") > 0
							QRYSEA->(DbCloseArea())
						endif

						cQuerySe := " SELECT SEA.R_E_C_N_O_ AS RecSEA FROM " + RetSqlName("SEA") +" SEA "
						cQuerySe += " WHERE D_E_L_E_T_ = ' '"
						cQuerySe += " AND EA_NUMBOR = '" + cNumBor + "'"

						TCQUERY cQuerySe NEW ALIAS "QRYSEA"

						While !QRYSEA->(Eof())
							SEA->(DbGoTo(QRYSEA->RecSEA))
							If !Empty(cStat) .AND. cStat $ "ELDM"
								If Reclock("SEA", .F.)
									SEA->EA_APROVAC := cStat
									SEA->EA_APROVAD := PadR( RetCodUsr()+" | "+UsrRetName(RetCodUsr()) ,TamSx3("EA_APROVAD")[1])
									SEA->EA_DTAPROV := PadR( DToC(dDataBase)+" | "+Time()			   ,TamSx3("EA_DTAPROV")[1])
									SEA->(MsUnlock())
									nQtdAtu++
								EndIf
							EndIf
							QRYSEA->(DbSkip())
						EndDo
						QRYSEA->(DbCloseArea())
					endif
				EndIf
				QSTATUS->(DbCloseArea())
				TTG2->(DbSkip())
			EndDo

			// Chama Aglutinação e CNAB (Se for Diretoria e houver aprovados)
			IF lLib .AND. Len(_Marcado) > 0
				MsAguarde({|| U_F0102010(_Marcado)}, "Aguarde...", "Processando Aglutinação e CNAB...")
			EndIf

			// Feedback ao Usuário
			If nQtdAtu > 0
				MsgInfo("Processo finalizado! " + AllTrim(Str(nQtdAtu)) + " propostas foram liberadas/aprovadas.", "Sucesso")
			Else
				If !Empty(cLogIgnorados)
					MsgInfo("Nenhuma proposta foi alterada. As propostas ("+SubStr(cLogIgnorados,1,Len(cLogIgnorados)-2)+") já estão fora da sua alçada.", "Aviso")
				Else
					MsgInfo("Nenhuma proposta precisou ser alterada.", "Aviso")
				EndIf
			EndIf

			PesqBor(_oMark, _oMark2, cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)

			Return


//-------------------------------------------------------------------
/*/{Protheus.doc} RejMassa
Rejeita borderôs em massa (seleção múltipla).
Chama CAFINA05 para processar a exclusão de todos os títulos.

@type Static Function
@author João Victor Guimarães
@since 15/12/2024
/*/
//-------------------------------------------------------------------
Static Function RejMassa()
	Local aRet   := {}

	// === Validação de permissão do usuário ===
	Local cGrpApr  := SuperGetMV("CA_GRPAPRV", .F., "")
	Local cGrpLib  := SuperGetMV("CA_GRPLIBE", .F., "")
	Local cCodUsr  := RetCodUsr()
	Local lAprov := (cCodUsr $ cGrpApr)//alterado por Rodrigo Salomao
	Local lLib   := (cCodUsr $ cGrpLib)///alterado por Rodrigo Salomao

	If !(lAprov .OR. lLib) // Alterado por Rodrigo Salomao
		MsgStop("Usuário sem permissão para rejeitar borderôs. Caso necessite acesso, acione a TI.", "Atenção")
		Return
	EndIf

	// ================================================
	// Validação 1: Nenhuma data preenchida
	// ================================================
	If Empty(dDtPgto) .And. Empty(dDtpgftd) .And. Empty(dDtpgfta)
		MsgStop("Informe pelo menos uma data para realizar a operação." + CRLF + ;
			"Preencha a Data de Pgto ou o intervalo de Pgto Futuro.", "Atenção")
		Return
	EndIf

	// ================================================
	// Validação 2: preenchimento parcial do intervalo futuro
	// ================================================
	If (!Empty(dDtpgftd) .And. Empty(dDtpgfta)) .Or. ;
			(Empty(dDtpgftd) .And. !Empty(dDtpgfta))
		MsgStop("Para usar o intervalo de Pgto Futuro, preencha os campos De e Até.", "Atenção")
		Return
	EndIf

	// ================================================
	// Validação 3: Data de Pgto + um campo de Pgto Futuro
	// ================================================
	If !Empty(dDtPgto) .And. ;
			((!Empty(dDtpgftd) .And. Empty(dDtpgfta)) .Or. ;
			(Empty(dDtpgftd) .And. !Empty(dDtpgfta)))
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo completo de Pgto Futuro.", "Atenção")
		Return
	EndIf

	// ================================================
	// Validação 4: Todas as três datas preenchidas
	// ================================================
	If !Empty(dDtPgto) .And. !Empty(dDtpgftd) .And. !Empty(dDtpgfta)
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo de Pgto Futuro." + CRLF + ;
			"As três datas não podem ser usadas ao mesmo tempo!", "Atenção")
		Return
	EndIf

	// ================================================
	// Busca os borderôs com status E ou L
	// ================================================
	TTG2->(DbGoTop())
	While !TTG2->(EOF())
		If TTG2->EA_APROVAC == "E" .OR. TTG2->EA_APROVAC == "L" //alterado por Rodrgo
			AAdd(aRet, { TTG2->E2_NUMBOR, TTG2->E2_FILIAL })
		EndIf
		TTG2->(DbSkip())
	EndDo

	If Len(aRet) == 0
		MsgInfo("Nenhum borderô com permissão para ser rejeitado.", "Aviso")
		Return
	EndIf

	// Confirmação
	If !MsgYesNo("Tem certeza que deseja fazer a rejeição em massa dos borderôs?", "Confirmação")
		Return
	EndIf

	// Chama rotina de rejeição com log e exclusão
	U_CAFINA05(aRet, dDtPgto, "ALL", {})

	// ALTERAÇÃO: Atualiza a tela e totais imediatamente após o retorno
	PesqBor(_oMark, _oMark2, cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ItneBorRej
Função de entrada para o fluxo de Rejeição Detalhada (Chamado 000400).
Solicita o tipo de agrupamento e chama a tela de seleção de rejeição.

@type Static Function
@author Wanderley M Silva
@since 24/11/2025
/*/
//-----------------------------------------------------------------------------
Static FUNCTION ItneBorRej()
	Local aArea   := GetArea()
	Local aRet    := {}
	Local cTipoAgrup := ""
	Local aParms     := {}
	Local nTipo      := 0
	Local lBloqueado := .F.

	// 1. Validação de Permissão (Copiado do ITeXCLU)
	Local cGrpApr  := SuperGetMV("CA_GRPAPRV", .F., "")
	Local cGrpLib  := SuperGetMV("CA_GRPLIBE", .F., "")
	Local cCodUsr  := RetCodUsr()
	Local lAprov   := (cCodUsr $ cGrpApr)
	Local lLib     := (cCodUsr $ cGrpLib)

	If !(lAprov .OR. lLib)
		MsgStop("Usuário sem permissão para rejeitar borderôs.", "Atenção")
		RestArea(aArea)
		Return
	EndIf

	// 2. Validações de Data (Mesma lógica do ITeXCLU/ItneBor)
	If Empty(dDtPgto) .And. Empty(dDtpgftd) .And. Empty(dDtpgfta)
		MsgStop("Informe pelo menos uma data para realizar a operação." + CRLF + "Preencha a Data de Pgto ou o intervalo de Pgto Futuro.", "Atenção")
		RestArea(aArea)
		Return(.F.)
	EndIf
	If ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ( Empty(dDtpgftd) .And. !Empty(dDtpgfta) )
		MsgStop("Para usar o intervalo de Pgto Futuro, preencha os campos De e Até.", "Atenção")
		RestArea(aArea)
		Return
	EndIf
	If !Empty(dDtPgto) .And. ( ( !Empty(dDtpgftd) .And. Empty(dDtpgfta) ) .Or. ( Empty(dDtpgftd) .And. !Empty(dDtpgfta) ) )
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo completo de Pgto Futuro.", "Atenção")
		RestArea(aArea)
		Return
	EndIf
	If !Empty(dDtPgto) .And. !Empty(dDtpgftd) .And. !Empty(dDtpgfta)
		MsgStop("Preencha apenas a Data de Pgto ou o intervalo de Pgto Futuro." + CRLF + "As três datas não podem ser usadas ao mesmo tempo!", "Atenção")
		RestArea(aArea)
		Return(.F.)
	EndIf

	// 3. Coleta dos Borderôs Marcados (Com validação de Status)
	TTG2->(dbGoTop())
	If !TTG2->(EOF())

		WHILE !TTG2->(EOF())
			If Marked("OK")
				// Permite rejeição de 'E' (Pendente) e 'L' (Aprovado Coord/Pendente Dir)
				// Bloqueia 'M' (Total) e 'D' (Diretoria Direta)
				If TTG2->EA_APROVAC == "M" .OR. TTG2->EA_APROVAC == "D"
					lBloqueado := .T.
				Else
					// Aqui entra 'E' e 'L'.
					// O Coordenador tem permissão sobre 'L' pois foi ele quem aprovou (ou seu nível).
					Aadd(aRet, {TTG2->E2_NUMBOR, TTG2->E2_FILIAL })
				EndIf
			Endif
			TTG2->(DBSKIP())
		END

		If lBloqueado
			MsgInfo("Existem borderôs selecionados que já estão Aprovados (Diretoria/Total). Estes serão ignorados ou a operação cancelada.", "Atenção")
			// Opcional: Return se quiser abortar tudo se houver 1 bloqueado
		EndIf

		If Len(aRet) == 0
			MsgInfo("Nenhum Borderô válido marcado para rejeição.", "Aviso")
			RestArea(aArea)
			Return
		Endif

		// 4. ParamBox para escolher o Agrupamento
		aParms := {}
		nTipo := 1
		aAdd(aParms, {2, "Agrupar Rejeição por:", nTipo, {"1=Fornecedor", "2=Modalidade Pgto", "3=Sem Agrupamento (Direto)"}, 122, ".T.", .F.})

		If ParamBox(aParms, "Opções de Rejeição")
			If ValType(mv_par01) == 'N'
				mv_par01 := '1'
			EndIf

			If mv_par01 == '1'
				cTipoAgrup := "FORN"
			ElseIF mv_par01 == '2'
				cTipoAgrup := "MOD"
			Else
				cTipoAgrup := "ALL"
			Endif

			// 5. Chama a tela de Seleção de Rejeição ou executa direto
			If cTipoAgrup == "ALL"
				u_CAFINA04(aRet, dDtPgto, "ALL", {})
			Else
				ItBorRjSel(aRet, cTipoAgrup)
			EndIf
		Endif
	EndIf

	// ALTERAÇÃO: Força o recálculo dos totais e refresh dos grids
	PesqBor(_oMark, _oMark2, cCodGrp, dDtPgto, dDtpgftd, dDtpgfta)

	RestArea(aArea)

	_oMark:oBrowse:Refresh()
	_oMark2:oBrowse:Refresh()
Return(NIL)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ItBorRjSel
Tela de Seleção de Agrupamentos para Rejeição (Chamado 000400).
Mostra Fornecedores ou Modalidades com seus totais. Ao confirmar, rejeita os itens selecionados.

@type Static Function
@author Wanderley M Silva
@since 24/11/2025
/*/
//-----------------------------------------------------------------------------
Static Function ItBorRjSel(aBorderos, cTipoAgrup)

	Local lRet 				:= .F.
	Local cAliasQry 		As Character
	Local cAliasTemp 		As Character
	Local aAgrupStru 		As Array
	Local aCamposGrid 		As Array
	Local aChavesSel 		As Array
	Local aRetFinal 		As Array
	Local cNumBorIN         As Character
	Local cQuery            As Character
	Local cTitulo           As Character

	Local cMarkSel    		:= GetMark()
	Local oGrid1
	Local cAreaAtual 		:= GetArea()
//	Local cArqTemp

	// Prepara estruturas do Arquivo Temporário
	aAgrupStru := {}
	AADD(aAgrupStru,{ "OK"       , "C", 02, 0})
	AADD(aAgrupStru,{ "AGRUP_C1" , "C", 20, 0})
	AADD(aAgrupStru,{ "AGRUP_C2" , "C", 04, 0})
	AADD(aAgrupStru,{ "AGRUP_D1" , "C", 40, 0})
	AADD(aAgrupStru,{ "AGRUP_D2" , "C", 40, 0})
	AADD(aAgrupStru,{ "VLR_TOTAL", "N", 18, 2})
	cAliasTemp := GetNextAlias()
	U_CriaTabelaTemp(@oTmpTab4, cAliasTemp, aAgrupStru, Nil)

	// 1. Prepara Query usando as funções existentes
	cNumBorIN := U_MontaIN(aBorderos, "NUMBOR")

	IF cTipoAgrup == "FORN"
		cQuery := U_QueryForn(cNumBorIN)
		aCamposGrid := U_CpoForn()
	ElseIf cTipoAgrup == "MOD"
		cQuery := U_QueryMod(cNumBorIN)
		aCamposGrid := U_CpoMod()
	Endif

	// 2. Executa Query e Popula Temporária
	cQuery := ChangeQuery(cQuery)
	cAliasQry := MPSysOpenQuery(cQuery)

	If Select(cAliasQry) == 0
		(cAliasTemp)->(DbCloseArea())
		MsgStop("Erro ao buscar dados para agrupamento.", "Erro")
		Return .F.
	EndIf

	DbSelectArea(cAliasQry)
	(cAliasQry)->(DbGoTop())

	While (cAliasQry)->(!EOF())
		DbSelectArea(cAliasTemp)
		Reclock(cAliasTemp, .T.)
		(cAliasTemp)->OK 		:= ""
		(cAliasTemp)->VLR_TOTAL := (cAliasQry)->VLR_TOTAL

		If cTipoAgrup == "FORN"
			(cAliasTemp)->AGRUP_C1 := (cAliasQry)->A2_COD
			(cAliasTemp)->AGRUP_C2 := (cAliasQry)->A2_LOJA
			(cAliasTemp)->AGRUP_D1 := (cAliasQry)->A2_NREDUZ
			(cAliasTemp)->AGRUP_D2 := (cAliasQry)->A2_CGC
		ElseIf cTipoAgrup == "MOD"
			(cAliasTemp)->AGRUP_C1 := (cAliasQry)->MODELO_PGTO
			(cAliasTemp)->AGRUP_C2 := ""
			(cAliasTemp)->AGRUP_D1 := (cAliasQry)->X5_DESCRI
		Endif
		MsUnlock()
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	// 3. Exibe Tela de Seleção (Específica para Rejeição)
	DbSelectArea(cAliasTemp)
	(cAliasTemp)->(DbGoTop())

	cTitulo := "SELECIONE OS ITENS PARA REJEITAR (" + IIf(cTipoAgrup == "FORN", "Fornecedor", "Modalidade") + ")"

	DEFINE MSDIALOG oDlg1 TITLE cTitulo From 9,0 To 400,800 PIXEL

	@002,025 BUTTON "Confirmar Rejeição" SIZE 060, 015 PIXEL OF oDlg1 ACTION (lRet:= .T., oDlg1:End())
	@002,100 BUTTON "Cancelar"           SIZE 060, 015 PIXEL OF oDlg1 ACTION (lRet:= .F., oDlg1:End())
	@002,180 BUTTON "Marque/Desmarque"   SIZE 100, 015 PIXEL OF oDlg1 ACTION (ToggleMarkAll(cAliasTemp,cMarkSel),oGrid1:oBrowse:Refresh())


	oGrid1 := MsSelect():New(cAliasTemp, "OK", "", aCamposGrid, .F., @cMarkSel, {30,1,150,400},,,)
	oGrid1:bMark := {|| RecLock(cAliasTemp, .F.),;
		(cAliasTemp)->OK := Iif(Marked("OK"), cMarkSel, "  "),;
		MsUnlock(),;
		oGrid1:oBrowse:Refresh()}

	ACTIVATE MSDIALOG oDlg1 CENTERED

	// 4. Processa a Rejeição
	If lRet
		aChavesSel := {}
		DbSelectArea(cAliasTemp)
		(cAliasTemp)->(DbGoTop())

		While (cAliasTemp)->(!EOF())
			If (cAliasTemp)->OK == cMarkSel
				If cTipoAgrup == "FORN"
					AAdd(aChavesSel, {(cAliasTemp)->AGRUP_C1, (cAliasTemp)->AGRUP_C2})
				ElseIf cTipoAgrup == "MOD"
					AAdd(aChavesSel, {(cAliasTemp)->AGRUP_C1})
				Endif
			Endif
			(cAliasTemp)->(DbSkip())
		EndDo

		If Len(aChavesSel) > 0

			// Mapeia quais borderôs contêm os itens selecionados
			// Reutiliza U_MapeiaBorderos para filtrar os borderôs originais com base nas chaves
			aRetFinal := U_MapeiaBorderos(aBorderos, aChavesSel, cTipoAgrup)

			If Len(aRetFinal) > 0
				// Chama a rotina de rejeição passando apenas os borderôs filtrados
				u_CAFINA04(aRetFinal, dDtPgto, cTipoAgrup, aChavesSel)
			Else
				MsgInfo("Não foram encontrados borderôs correspondentes à seleção para rejeição.", "Aviso")
			EndIf
		EndIf
	EndIf

	(cAliasTemp)->(DbCloseArea())
	RestArea(cAreaAtual)
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} VldSEE
Verifica se os dados bancários do borderô existem no cadastro de bancos (SEE).
Utilizada para pré-validar a geração de CNAB.

@type Static Function
@author Wanderley M Silva
@since 26/11/2025
@param cFilial, Character, Filial do borderô.
@param cBanco, Character, Código do banco.
@param cAgencia, Character, Agência.
@param cConta, Character, Conta.
@return lOk, Logical, .T. se os dados forem válidos.
/*/
//-------------------------------------------------------------------
Static Function VldSEE(cFilBank, cBanco, cAgencia, cConta)

	Local lOk        := .F.
	Local cChaveSEE  := ""
	Local aAreaSEE   := SEE->(GetArea())
	Local cSubConta  := Substr(SuperGetMv("COA_CNBSUB",.T.,"001"),1,3)

	// O cadastro de bancos (SEE) usa chave: FILIAL + CODIGO + AGENCIA + CONTA + SUBCONTA
	// A subconta geralmente é padrão '001', mas vamos validar os principais.
	// O F0102010 usa COA_CNBSUB (padrao 001). Vamos assumir o padrão para validar a existência da conta principal.

	DbSelectArea("SEE")
	SEE->(DbSetOrder(1)) // EE_FILIAL+EE_CODIGO+EE_AGENCIA+EE_CONTA+EE_SUBCTA

	cChaveSEE := cFilBank + ;
		PADR(Alltrim(cBanco), TamSX3("EE_CODIGO")[1]) + ;
		PADR(Alltrim(cAgencia), TamSX3("EE_AGENCIA")[1]) + ;
		PADR(Alltrim(cConta), TamSX3("EE_CONTA")[1]) + cSubConta

	If SEE->(DbSeek(cChaveSEE))
		// Valida se tem Layout configurado (regra do F0102010)
		If !Empty(SEE->EE_CFGPAG)
			lOk := .T.
		EndIf
	EndIf

	RestArea(aAreaSEE)
Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} GeraCnabMan
[CONTINGÊNCIA] Gera o arquivo CNAB manualmente para os borderôs selecionados.
ATENÇÃO: Esta rotina IGNORA o status de aprovação do borderô, permitindo
a geração para pagamentos emergenciais (Status E, L, D, M).

@type Static Function
@author Wanderley M Silva
@since 28/11/2025
/*/
//-------------------------------------------------------------------

Static Function GeraCnabMan()
	Local aBordCNAB := {}
	Local cMsgConf  := ""

	// 1. Coleta TODOS os borderôs marcados
	TTG2->(DbGoTop())
	While !TTG2->(EOF())
		If Marked("OK")
			// Guarda: { Numero, Filial }
			AAdd(aBordCNAB, { TTG2->E2_NUMBOR, TTG2->E2_FILIAL })
		EndIf
		TTG2->(DbSkip())
	EndDo

	If Len(aBordCNAB) == 0
		MsgInfo("Nenhum borderô selecionado para geração de CNAB.", "Aviso")
		Return
	EndIf

	cMsgConf := "ATENÇÃO: MODO DE CONTINGÊNCIA (JOB)" + CRLF + CRLF
	cMsgConf += "Será disparado um processo em segundo plano para " + AllTrim(Str(Len(aBordCNAB))) + " borderô(s)." + CRLF
	cMsgConf += "O sistema tentará gerar o CNAB ignorando status." + CRLF
	cMsgConf += "Deseja continuar?"

	If !MsgYesNo(cMsgConf, "Confirmação de Contingência")
		Return
	EndIf

	// 2. Dispara o JOB passando o Array, Empresa e Filial Origem (para controle)
	// Parâmetros: Função, Environment, Wait, Params...
	//StartJob("U_JCNAB", GetEnvServer(), .F., aBordCNAB, cEmpAnt, cFilAnt)

	aArea1:= GetArea()

	U_CnabGeral(aBordCNAB)

	RestArea(aArea1)

	/*
	For nI := 1 to Len(aBordJob)
		U_CAOCNABP(aBordJob[ni,1], aBordJob[ni,2])
	Next
	FWAlertSuccess("A geração dos arquivos CNAB foi concluida.", "Processo Concluído")
	*/
	//MsgInfo("O processo foi enviado para o servidor." + CRLF + ;
		//        "Acompanhe a geração dos arquivos no diretório de remessa e o preenchimento do campo 'Data Ger. CNAB' no borderô.", "Processo Iniciado")

	_oMark2:oBrowse:Refresh()
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} ProcessaListaCNAB
Função auxiliar para processar o loop de geração de CNAB dentro do MsAguarde.

@type Static Function
@author Wanderley M Silva
@since 28/11/2025
@param aBord, Array, Lista de borderôs para processar {{Num, Fil},...}
@return nQtd, Numeric, Quantidade processada
/*/
//-------------------------------------------------------------------
Static Function ProcessaListaCNAB(aBord)
	Local nX   := 0
	Local nQtd := 0

	For nX := 1 To Len(aBord)
		// Chama a rotina de geração (F0102010)
		// Parâmetros: Numero do Borderô, Filial do Borderô
		U_CAOCNABP(aBord[nX][1], aBord[nX][2])

		nQtd++
	Next

Return nQtd

//-------------------------------------------------------------------
/*/{Protheus.doc} VisHist
Nova tela de Consulta de Historico (Antigos Rejeitados)
Versão corrigida e consolidada (Sem FWSX3Util e com ordem correta de params)
@author Wanderley M Silva
@since 09/01/2026
/*/
User Function VisHist()
	Local aPergs    := {}
	Local aResp     := {}
	Local oDlgHist
	Local oBrwHist
	Local cAlias    := GetNextAlias()
	Local aSize     := MsAdvSize()

	Private aFilter := {}

	// 1. Define Parametros (Mantido Original)
	aAdd(aPergs, {1, "Data Pagto De", FirstDate(Date()), "@D",,,"",050,.F.})
	aAdd(aPergs, {1, "Data Pagto Ate", Date(), "@D",,,"",050,.F.})
	aAdd(aPergs, {1, "Bordero De", Space(6), "@!",,,"",050,.F.})
	aAdd(aPergs, {1, "Bordero Ate", "ZZZZZZ", "@!",,,"",050,.F.})
	aAdd(aPergs, {2, "So Rejeitados", 'Nao', {"Sim","Nao"}, 50, .F., .F.})

	If ParamBox(aPergs, "Filtros do Historico", @aResp)

		// 2. Executa Processamento
		// Usamos tabela temporária para garantir estabilidade do FWMBrowse em Dialog
		// e para permitir campos calculados (ex: Rejeição)
		FWMsgRun(, {|| MontaHist(cAlias, aResp)}, "Aguarde","Buscando dados...")

		// Se não houver dados, MontaHist fecha o alias e avisa. Verifica se está aberto:
		If Select(cAlias) == 0
			Return
		EndIf

		Define MSDialog oDlgHist Title "Historico de Pagamentos" FROM aSize[7], aSize[1] TO aSize[6], aSize[5] COLORS 0, 16777215 PIXEL

		// Instancia o FWMBrowse (Padrão Original)
		oBrwHist := FWMBrowse():New()
		oBrwHist:SetOwner(oDlgHist)
		oBrwHist:SetAlias(cAlias)
		oBrwHist:SetTemporary(.T.) // Indica que é temp table para não validar dicionário estrito
		oBrwHist:SetUseFilter(.T.)

		// --- Definição das Colunas conforme Solicitação ---

		// Dados do Titulo (SE2/SA2)
		AddColX3(oBrwHist, "HI_TIPO"   , "Tipo Reg")
		AddColX3(oBrwHist, "E2_FILIAL" , "Filial")
		AddColX3(oBrwHist, "E2_FILORIG", "Fil. Origem")
		AddColX3(oBrwHist, "E2_PREFIXO", "Prefixo")
		AddColX3(oBrwHist, "E2_NUM"    , "Numero")
		AddColX3(oBrwHist, "E2_PARCELA", "Parc")
		AddColX3(oBrwHist, "E2_FORNECE", "Fornecedor")
		AddColX3(oBrwHist, "E2_LOJA"   , "Loja")
		AddColX3(oBrwHist, "A2_NOME"   , "Razao Social")
		AddColX3(oBrwHist, "A2_CGC"    , "CNPJ/CPF")
		AddColX3(oBrwHist, "E2_NATUREZ", "Natureza")
		AddColX3(oBrwHist, "E2_TIPO"   , "Tipo")
		AddColX3(oBrwHist, "E2_EMISSAO", "Emissao")
		AddColX3(oBrwHist, "E2_VENCTO" , "Vencto Real")
		AddColX3(oBrwHist, "E2_VENCREA", "Vencto")

		// Campos criticos para Aglutinação
		AddColX3(oBrwHist, "E2_BAIXA"  , "Dt Baixa/Aglut")
		AddColX3(oBrwHist, "E2_VALOR"  , "Valor" )//, "@E 999,999,999.99")
		AddColX3(oBrwHist, "E2_SALDO"  , "Saldo" )//, "@E 999,999,999.99")

		AddColX3(oBrwHist, "E2_HIST"   , "Historico")

		// Campos Customizados / Rastreabilidade
		AddColX3(oBrwHist, "E2_XREFERE", "Ref CAOA 1")
		AddColX3(oBrwHist, "E2_XREFER2", "Ref CAOA 2")
		AddColX3(oBrwHist, "E2_XATRIBU", "Atribuicao")
		AddColX3(oBrwHist, "E2_XTPSAP" , "Tp SAP")

		// Borderô e Aglutinação
		AddColX3(oBrwHist, "E2_NUMBOR" , "Bordero")
		AddColX3(oBrwHist, "E2_DTBORDE", "Dt Bordero")
		AddColX3(oBrwHist, "E2_FATURA" , "Tit Aglutinador") // Mostra onde foi aglutinado

		// Dados Bancários
		AddColX3(oBrwHist, "E2_FORBCO" , "Bco Forn")
		AddColX3(oBrwHist, "E2_FORAGE" , "Age Forn")
		AddColX3(oBrwHist, "E2_FAGEDV" , "DV Age")
		AddColX3(oBrwHist, "E2_FORCTA" , "Cta Forn")
		AddColX3(oBrwHist, "E2_FCTADV" , "DV Cta")
		AddColX3(oBrwHist, "E2_CODBAR" , "Cod Barras")
		AddColX3(oBrwHist, "E2_IDCNAB" , "ID CNAB")

		// Dados do Cockpit (SEA)
		AddColX3(oBrwHist, "EA_MODELO" , "Modelo")
		AddColX3(oBrwHist, "EA_TIPOPAG", "Tp Pag")
		AddColX3(oBrwHist, "EA_APROVAC", "Sts Apr")
		AddColX3(oBrwHist, "EA_APROVAD", "Aprovador")
		AddColX3(oBrwHist, "EA_DTAPROV", "Dt Aprov")
		AddColX3(oBrwHist, "EA_XDTPAG" , "Dt Pagto")
		AddColX3(oBrwHist, "EA_PORTADO", "Bco Pag")
		AddColX3(oBrwHist, "EA_AGEDEP" , "Age Pag")
		AddColX3(oBrwHist, "EA_NUMCON" , "Cta Pag")
		AddColX3(oBrwHist, "EA_XDTCNAB", "Dt CNAB")
		AddColX3(oBrwHist, "EA_XARCNAB", "Arq CNAB")

		// Campos de Rejeição e Arquivo
		AddColX3(oBrwHist, "REJ_USER"  , "Usr Rejeicao")
		AddColX3(oBrwHist, "REJ_DATA"  , "Dt Rejeicao")
		AddColX3(oBrwHist, "REJ_HORA"  , "Hr Rejeicao")


		oBrwHist:SetFieldFilter(aFilter) //Set Filters

		oBrwHist:SetDescription("Historico de Pagamentos")

		oBrwHist:AddButton("Exportar", {|| ExportExcel(cAlias) },, 6)
		oBrwHist:AddButton("Aglutinações", {|| U_F0102011( aResp[1], aResp[2] )})

		oBrwHist:Activate()

		Activate MSDialog oDlgHist Centered

		// Limpa temporária ao sair
		If Select(cAlias) > 0
			(cAlias)->(DbCloseArea())
		EndIf
	EndIf
Return

/*/{Protheus.doc} AddColX3
Auxiliar para criar coluna no FWBrowse (Objeto)
/*/
/*/{Protheus.doc} AddColX3
Funcao auxiliar CORRIGIDA para adicionar coluna no FWBrowse
Removemos o parametro de objeto e ajustamos a ordem do array do Browse.
@param oBrwHist  Objeto do Browse
@param cData    Campo ou Expressao de dados (Ex: "E2_NUM" ou "STOD(E2_BAIXA)")
@param cHeader  (Opcional) Titulo da coluna.
@param cFieldX3 (Opcional) Campo do SX3 para pegar as propriedades.
/*/
Static Function AddColX3(oBrwHist, cData, cHeader, cFieldX3)
	Local cTitulo   := ""
	Local cTipo     := ""
	Local nTam      := 0
	Local nDec      := 0
	Local cPict     := ""
	Local nAlign    := 1 // 1=Esq, 2=Cen, 3=Dir
	Local bData
	Local cCampoX3  := IIF(ValType(cFieldX3) == "C", cFieldX3, cData)

	// Busca propriedades no Dicionario (Cache Nativo)
	cTitulo := GetSX3Cache(cCampoX3, "X3_TITULO")

	If !Empty(cTitulo)
		cTipo   := GetSX3Cache(cCampoX3, "X3_TIPO")
		nTam    := GetSX3Cache(cCampoX3, "X3_TAMANHO")
		nDec    := GetSX3Cache(cCampoX3, "X3_DECIMAL")
		cPict   := GetSX3Cache(cCampoX3, "X3_PICTURE")
	Else
		// Fallback para campos calculados ou sem dicionario
		cTitulo := cCampoX3
		cTipo   := "C"
		nTam    := 20
		nDec    := 0
		cPict   := "@!"
	EndIf

	// Sobrescreve Título se passado manualmente
	If !Empty(cHeader)
		cTitulo := cHeader
	EndIf


	// Define Alinhamento visual
	If cTipo == "N"
		nAlign := 3 // Direita (Numeros)
	ElseIf cTipo == "D"
		nAlign := 2 // Centro (Datas)
	EndIf


	// Cria CodeBlock de Dados
	// Isso evita o erro de Macro se passar string invalida
	If ValType(cData) == "C"
		bData := &("{|| " + cData + " }")
	Else
		If ValType(cData) == "N"
			nAlign := 3 // Direita (Numeros)
		EndIf
		bData := cData
	EndIf

	// Adiciona ao Browse na ORDEM CORRETA

	aAdd(aFilter, {cCampoX3, cTitulo, cTipo, nTam, nDec, cPict} )
	oBrwHist:AddColumn({cTitulo, bData, cTipo, cPict, nAlign, nTam, nDec})


Return

/*/{Protheus.doc} MontaHist
Cria Tabela Temporária e popula com dados
Garante performance e visualização correta dos aglutinados
/*/
Static Function MontaHist(cAlias, aParam)
	Local cQuery    := ""
	Local cAliasQry := GetNextAlias()
	Local aStruct   := {}
	Local oTemp

	// 1. Cria Estrutura da Tabela Temporária com TODOS os campos solicitados
	// Isso evita "ghosting" e erros de navegação
	AAdd(aStruct, {"HI_TIPO"    ,"C", 10, 0})
	AAdd(aStruct, {"E2_FILIAL" , "C", 04, 0})
	AAdd(aStruct, {"E2_FILORIG", "C", 10, 0})
	AAdd(aStruct, {"E2_PREFIXO", "C", 03, 0})
	AAdd(aStruct, {"E2_NUM"    , "C", 09, 0})
	AAdd(aStruct, {"E2_PARCELA", "C", 02, 0})
	AAdd(aStruct, {"E2_FORNECE", "C", 06, 0})
	AAdd(aStruct, {"E2_LOJA"   , "C", 02, 0})
	AAdd(aStruct, {"A2_NOME"   , "C", 40, 0})
	AAdd(aStruct, {"A2_CGC"    , "C", 14, 0})
	AAdd(aStruct, {"E2_NATUREZ", "C", 09, 0})
	AAdd(aStruct, {"E2_TIPO"   , "C", 03, 0})
	AAdd(aStruct, {"E2_EMISSAO", "D", 08, 0})
	AAdd(aStruct, {"E2_VENCTO" , "D", 08, 0})
	AAdd(aStruct, {"E2_VENCREA", "D", 08, 0})
	AAdd(aStruct, {"E2_BAIXA"  , "D", 08, 0})
	AAdd(aStruct, {"E2_VALOR"  , "N", 16, 2})
	AAdd(aStruct, {"E2_SALDO"  , "N", 16, 2})
	AAdd(aStruct, {"E2_HIST"   , "C", 40, 0})
	AAdd(aStruct, {"E2_XREFERE", "C", 20, 0})
	AAdd(aStruct, {"E2_XREFER2", "C", 20, 0})
	AAdd(aStruct, {"E2_XATRIBU", "C", 20, 0})
	AAdd(aStruct, {"E2_XTPSAP" , "C", 05, 0})
	AAdd(aStruct, {"E2_NUMBOR" , "C", 06, 0})
	AAdd(aStruct, {"E2_DTBORDE", "D", 08, 0})
	AAdd(aStruct, {"E2_FATURA" , "C", 09, 0})
	AAdd(aStruct, {"E2_FORBCO" , "C", 03, 0})
	AAdd(aStruct, {"E2_FORAGE" , "C", 05, 0})
	AAdd(aStruct, {"E2_FAGEDV" , "C", 01, 0})
	AAdd(aStruct, {"E2_FORCTA" , "C", 10, 0})
	AAdd(aStruct, {"E2_FCTADV" , "C", 01, 0})
	AAdd(aStruct, {"E2_CODBAR" , "C", 44, 0})
	AAdd(aStruct, {"E2_IDCNAB" , "C", 20, 0})

	// SEA
	AAdd(aStruct, {"EA_MODELO" , "C", 03, 0})
	AAdd(aStruct, {"EA_TIPOPAG", "C", 02, 0})
	AAdd(aStruct, {"EA_APROVAC", "C", 01, 0})
	AAdd(aStruct, {"EA_APROVAD", "C", 40, 0})
	AAdd(aStruct, {"EA_DTAPROV", "C", 22, 0})
	AAdd(aStruct, {"EA_XDTPAG" , "D", 08, 0})
	AAdd(aStruct, {"EA_XDTCNAB", "D", 08, 0})
	AAdd(aStruct, {"EA_PORTADO", "C", 03, 0})
	AAdd(aStruct, {"EA_AGEDEP" , "C", 05, 0})
	AAdd(aStruct, {"EA_NUMCON" , "C", 10, 0})

	// Rejeição / Arquivo
	AAdd(aStruct, {"REJ_USER"  , "C", 25, 0})
	AAdd(aStruct, {"REJ_DATA"  , "D", 08, 0})
	AAdd(aStruct, {"REJ_HORA"  , "C", 08, 0})
	AAdd(aStruct, {"EA_XARCNAB", "C", 40, 0})

	// Cria TempTable (Usa FWTemporaryTable para performance e evitar locks)
	oTemp := FWTemporaryTable():New(cAlias)
	oTemp:SetFields(aStruct)
	oTemp:AddIndex("1", {"E2_BAIXA", "E2_NUMBOR"})
	oTemp:Create()

	// 2. Monta Query
// 2. Monta Query
	cQuery := " SELECT "
	// Campos SE2 / SA2
	cQuery += " SE2.E2_FILIAL, SE2.E2_FILORIG, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, "
	cQuery += " SE2.E2_FORNECE, SE2.E2_LOJA, SA2.A2_NOME, SA2.A2_CGC, "
	cQuery += " SE2.E2_NATUREZ, SE2.E2_TIPO, SE2.E2_EMISSAO, SE2.E2_VENCTO, SE2.E2_VENCREA, "
	cQuery += " SE2.E2_BAIXA, SE2.E2_VALOR, SE2.E2_SALDO, SE2.E2_HIST, "
	cQuery += " SE2.E2_XREFERE, SE2.E2_XREFER2, SE2.E2_XATRIBU, SE2.E2_XTPSAP, "
	cQuery += " SE2.E2_NUMBOR, SE2.E2_DTBORDE, SE2.E2_FATURA, "
	cQuery += " SE2.E2_FORBCO, SE2.E2_FORAGE, SE2.E2_FAGEDV, SE2.E2_FORCTA, SE2.E2_FCTADV, "
	cQuery += " SE2.E2_CODBAR, SE2.E2_IDCNAB, "

	// Campos da SEA
	cQuery += " SEA.EA_MODELO, SEA.EA_TIPOPAG, SEA.EA_APROVAC, SEA.EA_APROVAD, "
	cQuery += " SEA.EA_DTAPROV, SEA.EA_XDTPAG, SEA.EA_XDTCNAB, "
	cQuery += " SEA.EA_PORTADO, SEA.EA_AGEDEP, SEA.EA_NUMCON, SEA.EA_XARCNAB, "

	// --- NOVOS CAMPOS: Tabela de Rejeição (ZH2) ---
	// ATENÇÃO: Confirme se os nomes abaixo batem com seu SX3
	cQuery += " ZH2.ZH2_USERP, ZH2.ZH2_DATA, ZH2.ZH2_HORA "

	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "

	cQuery += " INNER JOIN " + RetSqlName("SA2") + " SA2 ON "
	cQuery += " SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA AND SA2.D_E_L_E_T_ = ' ' "

	// Join com SEA
	cQuery += " LEFT JOIN " + RetSqlName("SEA") + " SEA ON "
	cQuery += " SEA.EA_FILIAL = SE2.E2_FILIAL AND SEA.EA_PREFIXO = SE2.E2_PREFIXO "
	cQuery += " AND SEA.EA_NUM = SE2.E2_NUM AND SEA.EA_PARCELA = SE2.E2_PARCELA "
	cQuery += " AND SEA.EA_FORNECE = SE2.E2_FORNECE AND SEA.EA_LOJA = SE2.E2_LOJA "
	cQuery += " AND SEA.D_E_L_E_T_ = ' ' "

	// --- NOVO JOIN: Tabela de Rejeição (ZH2) ---
	cQuery += " LEFT JOIN " + RetSqlName("ZH2") + " ZH2 "
	cQuery += " 	ON ZH2.ZH2_FILIAL   = '" + xfilial("ZH2") +"' " //SE2.E2_FILIAL "
	cQuery += " 	AND ZH2.ZH2_CLIFOR  = SE2.E2_FORNECE "
	cQuery += " 	AND ZH2.ZH2_LOJA    = SE2.E2_LOJA "
	cQuery += " 	AND ZH2.ZH2_DOC     = SE2.E2_NUM "
	cQuery += " 	AND ZH2.ZH2_PARCEL  = SE2.E2_PARCELA "
	cQuery += " 	AND ZH2.ZH2_TIPO    = SE2.E2_TIPO "
	cQuery += "     AND ZH2.D_E_L_E_T_ = ' ' "

	cQuery += " WHERE SE2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SE2.E2_FILIAL = '" + xFilial("SE2") + "' "

	// --- LÓGICA MISTA: Títulos no Borderô OU Títulos Aglutinados ---
	cQuery += " AND ( "

	// 1. Título Direto no Borderô/Pagamento
	cQuery += "   ( "
	cQuery += "     SEA.EA_XDTPAG BETWEEN '" + DTOS(aParam[1]) + "' AND '" + DTOS(aParam[2]) + "' "

	If !Empty(aParam[3])
		cQuery += " AND SE2.E2_NUMBOR >= '" + aParam[3] + "' "
	EndIf
	If !Empty(aParam[4])
		cQuery += " AND SE2.E2_NUMBOR <= '" + aParam[4] + "' "
	EndIf

	cQuery += "   ) "

	cQuery += " OR "

	// 2. Título Aglutinado (Via Fatura Pai)
	cQuery += "   EXISTS ( "
	cQuery += "     SELECT 1 FROM " + RetSqlName("SE2") + " FAT "
	cQuery += "     LEFT JOIN " + RetSqlName("SEA") + " SEA_FAT ON "
	cQuery += "         SEA_FAT.EA_FILIAL = FAT.E2_FILIAL AND SEA_FAT.EA_PREFIXO = FAT.E2_PREFIXO "
	cQuery += "         AND SEA_FAT.EA_NUM = FAT.E2_NUM AND SEA_FAT.EA_PARCELA = FAT.E2_PARCELA "
	cQuery += "         AND SEA_FAT.EA_FORNECE = FAT.E2_FORNECE AND SEA_FAT.EA_LOJA = FAT.E2_LOJA "
	cQuery += "         AND SEA_FAT.D_E_L_E_T_ = ' ' "

	cQuery += "     WHERE FAT.D_E_L_E_T_ = ' ' "
	cQuery += "     AND FAT.E2_FILIAL = SE2.E2_FILIAL "
	cQuery += "     AND FAT.E2_NUM = SE2.E2_FATURA "
	cQuery += "     AND FAT.E2_PREFIXO = SE2.E2_FATPREF "
	cQuery += "     AND FAT.E2_FORNECE = SE2.E2_FORNECE "
	cQuery += "     AND FAT.E2_LOJA = SE2.E2_LOJA "

	// Aplica filtros na Fatura Pai
	cQuery += "     AND SEA_FAT.EA_XDTPAG BETWEEN '" + DTOS(aParam[1]) + "' AND '" + DTOS(aParam[2]) + "' "

	If !Empty(aParam[3])
		cQuery += " AND FAT.E2_NUMBOR >= '" + aParam[3] + "' "
	EndIf
	If !Empty(aParam[4])
		cQuery += " AND FAT.E2_NUMBOR <= '" + aParam[4] + "' "
	EndIf

	cQuery += "   ) " // Fim Exists

	cQuery += " ) " // Fim do OR Principal

	cQuery += " ORDER BY SEA.EA_XDTPAG DESC, SE2.E2_NUMBOR "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasQry)

	// 3. Popula a Temporária
	If (cAliasQry)->(Eof())
		MsgInfo("Nenhum registro encontrado.")
		(cAliasQry)->(DbCloseArea())
		oTemp:Delete() // Limpa se vazio
		Return
	EndIf

	(cAlias)->(DbGoTop())
	While (cAliasQry)->(!Eof())

		cHi_Tipo := ""
		IF !EMPTY((cAliasQry)->ZH2_USERP) .AND. EMPTY((cAliasQry)->E2_NUMBOR)
			cHi_Tipo   := "REJEITADO"
		ELSEIF !EMPTY((cAliasQry)->E2_NUMBOR)
			cHi_Tipo   := "EM BORDERO"
		ElseIf EMPTY((cAliasQry)->E2_NUMBOR) .AND. !EMPTY((cAliasQry)->E2_FATURA)
			cHi_Tipo  := "AGLUTINADO"
		EndIf

		If aParam[5] == 'Sim' .and. cHi_Tipo <> 'REJEITADO'
			(cAliasQry)->(DbSkip())
			LOOP
		EndIf

		(cAlias)->(RecLock(cAlias, .T.))

		// Copia campos comuns
		(cAlias)->HI_TIPO   := cHi_Tipo
		(cAlias)->E2_FILIAL := (cAliasQry)->E2_FILIAL
		(cAlias)->E2_FILORIG:= (cAliasQry)->E2_FILORIG
		(cAlias)->E2_PREFIXO:= (cAliasQry)->E2_PREFIXO
		(cAlias)->E2_NUM    := (cAliasQry)->E2_NUM
		(cAlias)->E2_PARCELA:= (cAliasQry)->E2_PARCELA
		(cAlias)->E2_FORNECE:= (cAliasQry)->E2_FORNECE
		(cAlias)->E2_LOJA   := (cAliasQry)->E2_LOJA
		(cAlias)->A2_NOME   := (cAliasQry)->A2_NOME
		(cAlias)->A2_CGC    := (cAliasQry)->A2_CGC
		(cAlias)->E2_NATUREZ:= (cAliasQry)->E2_NATUREZ
		(cAlias)->E2_TIPO   := (cAliasQry)->E2_TIPO
		(cAlias)->E2_EMISSAO:= STOD((cAliasQry)->E2_EMISSAO)
		(cAlias)->E2_VENCTO := STOD((cAliasQry)->E2_VENCTO)
		(cAlias)->E2_VENCREA:= STOD((cAliasQry)->E2_VENCREA)
		(cAlias)->E2_BAIXA  := STOD((cAliasQry)->E2_BAIXA)
		(cAlias)->E2_VALOR  := (cAliasQry)->E2_VALOR
		(cAlias)->E2_SALDO  := (cAliasQry)->E2_SALDO
		(cAlias)->E2_HIST   := (cAliasQry)->E2_HIST
		(cAlias)->E2_XREFERE:= (cAliasQry)->E2_XREFERE
		(cAlias)->E2_XREFER2:= (cAliasQry)->E2_XREFER2
		(cAlias)->E2_XATRIBU:= (cAliasQry)->E2_XATRIBU
		(cAlias)->E2_XTPSAP := (cAliasQry)->E2_XTPSAP
		(cAlias)->E2_NUMBOR := (cAliasQry)->E2_NUMBOR
		(cAlias)->E2_DTBORDE:= STOD((cAliasQry)->E2_DTBORDE)
		(cAlias)->E2_FATURA := (cAliasQry)->E2_FATURA
		(cAlias)->E2_FORBCO := (cAliasQry)->E2_FORBCO
		(cAlias)->E2_FORAGE := (cAliasQry)->E2_FORAGE
		(cAlias)->E2_FAGEDV := (cAliasQry)->E2_FAGEDV
		(cAlias)->E2_FORCTA := (cAliasQry)->E2_FORCTA
		(cAlias)->E2_FCTADV := (cAliasQry)->E2_FCTADV
		(cAlias)->E2_CODBAR := (cAliasQry)->E2_CODBAR
		(cAlias)->E2_IDCNAB := (cAliasQry)->E2_IDCNAB

		(cAlias)->EA_MODELO := (cAliasQry)->EA_MODELO
		(cAlias)->EA_TIPOPAG:= (cAliasQry)->EA_TIPOPAG
		(cAlias)->EA_APROVAC:= (cAliasQry)->EA_APROVAC
		(cAlias)->EA_APROVAD:= (cAliasQry)->EA_APROVAD
		(cAlias)->EA_DTAPROV:= (cAliasQry)->EA_DTAPROV
		(cAlias)->EA_XDTPAG := STOD((cAliasQry)->EA_XDTPAG)
		(cAlias)->EA_XDTCNAB:= STOD((cAliasQry)->EA_XDTCNAB)
		(cAlias)->EA_PORTADO:= (cAliasQry)->EA_PORTADO
		(cAlias)->EA_AGEDEP := (cAliasQry)->EA_AGEDEP
		(cAlias)->EA_NUMCON := (cAliasQry)->EA_NUMCON
		(cAlias)->EA_XARCNAB:= (cAliasQry)->EA_XARCNAB

		// --- LOGICA DE REJEIÇÃO ---
		// Se estiver rejeitado, buscar dados na tabela de log (se existir)
		If  !EMPTY((cAliasQry)->ZH2_USERP) .AND. EMPTY((cAliasQry)->E2_NUMBOR)
			// Exemplo de preenchimento se tivesse os dados na SEA
			(cAlias)->REJ_USER := (cAliasQry)->ZH2_USERP
			(cAlias)->REJ_DATA := STOD((cAliasQry)->ZH2_DATA)
			(cAlias)->REJ_HORA := (cAliasQry)->ZH2_HORA
		EndIf

		(cAlias)->(MsUnlock())
		(cAliasQry)->(DbSkip())
	EndDo

	(cAliasQry)->(DbCloseArea())
	(cAlias)->(DbGoTop())
Return

/*/{Protheus.doc} ExportExcel
Funcao customizada para exportacao Excel (XML)
Corrige formatacao de numeros e datas.
/*/
Static Function ExportExcel(cAlias)
	Local oExcel
	Local aStruct := (cAlias)->(DbStruct())
	Local cCaminho    := ""
	Local cArquivo    :=  "hist_cockpit_" + StrTran(dtoc(dDataBase),"/","") + "_" + StrTran(time(),":","") + ".xls"
	Local nI
	Local cTitulo := ""
	Local nTipo   := 1 // 1=Geral, 2=Numero, 3=Moeda, 4=Data
	Local nAlign  := 1 // 1=Esq, 2=Centro, 3=Dir
	Local aLinha  := {}
	Local nTotal  := (cAlias)->(RecCount())
	Local aCpotit := {}

	If !MsgYesNo("Confirma exportação dos registros?")
		Return(NIL)
	EndIf

	aAdd(aCpotit, {"HI_TIPO"   , "Tipo Reg"})
	aAdd(aCpotit, {"E2_FILIAL" , "Filial"})
	aAdd(aCpotit, {"E2_FILORIG", "Fil. Origem"})
	aAdd(aCpotit, {"E2_PREFIXO", "Prefixo"})
	aAdd(aCpotit, {"E2_NUM"    , "Numero"})
	aAdd(aCpotit, {"E2_PARCELA", "Parc"})
	aAdd(aCpotit, {"E2_FORNECE", "Fornecedor"})
	aAdd(aCpotit, {"E2_LOJA"   , "Loja"})
	aAdd(aCpotit, {"A2_NOME"   , "Razao Social"})
	aAdd(aCpotit, {"A2_CGC"    , "CNPJ/CPF"})
	aAdd(aCpotit, {"E2_NATUREZ", "Natureza"})
	aAdd(aCpotit, {"E2_TIPO"   , "Tipo"})
	aAdd(aCpotit, {"E2_EMISSAO", "Emissao"})
	aAdd(aCpotit, {"E2_VENCTO" , "Vencto Real"})
	aAdd(aCpotit, {"E2_VENCREA", "Vencto"})
	aAdd(aCpotit, {"E2_BAIXA"  , "Dt Baixa/Aglut"})
	aAdd(aCpotit, {"E2_VALOR"  , "Valor"})
	aAdd(aCpotit, {"E2_SALDO"  , "Saldo"})
	aAdd(aCpotit, {"E2_HIST"   , "Historico"})
	aAdd(aCpotit, {"E2_XREFERE", "Ref 1"})
	aAdd(aCpotit, {"E2_XREFER2", "Ref 2"})
	aAdd(aCpotit, {"E2_XATRIBU", "Atribuicao"})
	aAdd(aCpotit, {"E2_XTPSAP" , "Tp SAP"})
	aAdd(aCpotit, {"E2_NUMBOR" , "Bordero"})
	aAdd(aCpotit, {"E2_DTBORDE", "Dt Bordero"})
	aAdd(aCpotit, {"E2_FATURA" , "Tit Aglutinador"})
	aAdd(aCpotit, {"E2_FORBCO" , "Bco Forn"})
	aAdd(aCpotit, {"E2_FORAGE" , "Age Forn"})
	aAdd(aCpotit, {"E2_FAGEDV" , "DV Age"})
	aAdd(aCpotit, {"E2_FORCTA" , "Cta Forn"})
	aAdd(aCpotit, {"E2_FCTADV" , "DV Cta"})
	aAdd(aCpotit, {"E2_CODBAR" , "Cod Barras"})
	aAdd(aCpotit, {"E2_IDCNAB" , "ID CNAB"})
	aAdd(aCpotit, {"EA_MODELO" , "Modelo"})
	aAdd(aCpotit, {"EA_TIPOPAG", "Tp Pag"})
	aAdd(aCpotit, {"EA_APROVAC", "Sts Apr"})
	aAdd(aCpotit, {"EA_APROVAD", "Aprovador"})
	aAdd(aCpotit, {"EA_DTAPROV", "Dt Aprov"})
	aAdd(aCpotit, {"EA_XDTPAG" , "Dt Pagto"})
	aAdd(aCpotit, {"EA_XDTCNAB", "Dt CNAB"})
	aAdd(aCpotit, {"EA_PORTADO", "Bco Pag"})
	aAdd(aCpotit, {"EA_AGEDEP" , "Age Pag"})
	aAdd(aCpotit, {"EA_NUMCON" , "Cta Pag"})
	aAdd(aCpotit, {"REJ_USER"  , "Usr Rejeicao"})
	aAdd(aCpotit, {"REJ_DATA"  , "Dt Rejeicao"})
	aAdd(aCpotit, {"REJ_HORA"  , "Hr Rejeicao"})
	aAdd(aCpotit, {"EA_XARCNAB", "Arq CNAB"})

	cPasta := tFileDialog(;
		"",;                  // Filtragem de tipos de arquivos que serão selecionados
	"Seleção de Pasta para Salvar arquivo",;                  // Título da Janela para seleção dos arquivos
	,;                         // Compatibilidade
	GetTempPath()/*cDirIni*/,;                  // Diretório inicial da busca de arquivos
	.F. /*lSalvar*/,;                  // Se for .T., será uma Save Dialog, senão será Open Dialog
	GETF_RETDIRECTORY;         // Se não passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
	)

	// Se o usuario cancelou ou nao escolheu nada, sai da funcao
	If Empty(cPasta)
		Return
	EndIf

	cCaminho:= aLLTRIM(cPasta)+cArquivo

	//MsgAlert(cCaminho)

	// Configura a barra de progresso (chamada pelo Processa do botao)
	ProcRegua(nTotal)

	// 1. Instancia o Objeto Excel
	oExcel := FwMsExcel():New()
	oExcel:AddworkSheet("Dados")
	oExcel:AddTable("Dados", "Historico")

	// 2. Cria as Colunas
	For nI := 1 To Len(aStruct)

		// 1. Encontra a posição do elemento no array
		nPos := AScan(aCpotit, {|x| AllTrim(x[1]) == aStruct[nI][1]})

		// 2. Se encontrou, recupera o valor da segunda coluna (Título)
		If nPos > 0
			cTitulo := aCpotit[nPos][2]
		Else
			cTitulo := GetSX3Cache(aStruct[nI][1], "X3_TITULO")
			If Empty(cTitulo)
				cTitulo := aStruct[nI][1]
			EndIf
		EndIf

		// Define Tipo e Alinhamento
		If aStruct[nI][2] == "N"
			nTipo  := 2 // Numero
			nAlign := 3 // Direita
		ElseIf aStruct[nI][2] == "D"
			nTipo  := 4 // Data
			nAlign := 2 // Centro
		Else
			nTipo  := 1 // Texto
			nAlign := 1 // Esquerda
		EndIf

		// Adiciona Coluna
		oExcel:AddColumn("Dados", "Historico", cTitulo, nAlign, nTipo, .F.)
	Next

	// 3. Preenche os Dados
	(cAlias)->(DbGoTop())
	While !(cAlias)->(Eof())

		// Atualiza a barra de progresso
		IncProc("Exportando registro " + cValToChar((cAlias)->(RecNo())))

		// Limpa o array da linha
		aLinha := {}

		// Monta o array com os dados da linha atual
		For nI := 1 To Len(aStruct)
			aAdd(aLinha, (cAlias)->(FieldGet(nI)))
		Next

		// Adiciona a linha completa (Metodo correto do FWMsExcel)
		oExcel:AddRow("Dados", "Historico", aLinha)

		(cAlias)->(DbSkip())
	EndDo

	// 4. Gera e Abre o Arquivo
	oExcel:Activate()
	oExcel:GetXMLFile(cCaminho)

	// Abre o Excel
	If File(cCaminho)
		ShellExecute("OPEN", cCaminho, "", "", 1)
	Else
		MsgStop("Falha ao gerar arquivo Excel no caminho especificado")
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} ToggleMarkAll
Alterna a marcação de todos os registros da área de trabalho "(cAliasTemp)".
Se houver algum item marcado, desmarca todos. Caso contrário, marca todos.

@type Static Function
@author João Victor Guimarães
@since 01/02/2024
/*/
//-------------------------------------------------------------------
Static Function ToggleMarkAll(cAliasTemp,cMarkSel)
	Local lAnyMarked := .F.

	(cAliasTemp)->(DbGoTop())

	// Verifica se hï¿½ algum item marcado
	While !(cAliasTemp)->(EOF())
		If (cAliasTemp)->OK == cMarkSel
			lAnyMarked := .T.
			Exit
		EndIf
		(cAliasTemp)->(DbSkip())
	EndDo

	// Define a nova aï¿½ï¿½o com base na verificaï¿½ï¿½o anterior
	(cAliasTemp)->(DbGoTop())
	While !(cAliasTemp)->(EOF())
		RecLock(cAliasTemp, .F.)
		If lAnyMarked
			(cAliasTemp)->OK := ""   // Desmarca todos se houver pelo menos um marcado
		Else
			(cAliasTemp)->OK := cMarkSel // Marca todos se nenhum estiver marcado
		EndIf
		MSUnlock()
		(cAliasTemp)->(DbSkip())
	EndDo

	(cAliasTemp)->(DbGoTop()) //  Volta ao topo apï¿½s a marcaï¿½ï¿½o

Return
