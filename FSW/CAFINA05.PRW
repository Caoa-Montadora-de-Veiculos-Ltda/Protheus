#include "protheus.ch"
#INCLUDE "TOPCONN.CH"

// {Protheus.doc} CAFINA05
// Tela de Rejeição em Massa de Borderôs - Botão Rejeição de Borderôs | Cockpit de Pagamentos

// @type User Fuction
// @author João Victor Guimarães
// @since 01/02/2024
// @version 2.1

// CAFINA05()
// Função responsável por abrir a tela de Rejeição em Massa de borderôs no Cockpit de Pagamentos.
//
// Parâmetros:
// - aRet: array contendo os borderôs selecionados (número e filial)
// - dDtPgto: data de pagamento informada para filtro
//
// Funcionamento:
// 1. Cria a estrutura da área temporária ITBR, que armazenará os dados detalhados dos títulos vinculados aos borderôs.
// 2. Usa a função `Analit()` para preencher ITBR com os títulos dos borderôs informados no array `aRet`.
// 3. Define os campos que serão exibidos na tela MsSelect (como Nº Borderô, Nº Título, Valor, Datas etc).
// 4. Abre a tela (MSDialog) com:
//    - Botão "Excluir": chama `CAFINEX()` para rejeitar os títulos associados
//    - Botão "Fechar": fecha a tela
// 5. Cria um componente MsSelect para listagem e visualização interativa dos títulos.
// 6. Ao fechar a tela, a área temporária e o arquivo auxiliar são descartados.
//
// Utilização: Acionada quando o usuário clica no botão "Rejeitar em Massa" no Cockpit de Pagamentos.

User Function CAFINA05(aRet, dDtPgto)
	Local _stru:={}
	Local aCpoBro := {}
	Local oDlg
	Local aCores := {}

	Local oTmpTab1

	Private lInverte := .F.
	Private cMark   := GetMark()
	Private oMark

	//Cria um arquivo de Apoio
	AADD(_stru,{"OK"           ,"C" ,2     ,0     })
	AADD(_stru,{"NBORDERO"     ,"C" ,6     ,0     })
	AADD(_stru,{"NTITULO"      ,"C" ,9     ,0     })
	AADD(_stru,{"LOJA"         ,"C" ,2     ,0     })
	AADD(_stru,{"NOME"         ,"C" ,40    ,0     })
	AADD(_stru,{"VTITULO"      ,"N" ,17    ,2     })
	AADD(_stru,{"DTEMISSAO"    ,"D" ,8     ,0     })
	AADD(_stru,{"DTVENC"       ,"D" ,8     ,0     })
	AADD(_stru,{"DTPAG"        ,"D" ,8     ,0     })
	U_CriaTabelaTemp(@oTmpTab1, "ITBR", _stru, Nil)

	Analit(aRet, dDtPgto)

	//Define as cores dos itens de legenda.
	aCores := {}

	//Define quais colunas (campos da ITBR) serao exibidas na MsSelect
	aCpoBro := {{"NBORDERO"    ,"", "Nº Borderô"          ,"@!"},;
		{"NTITULO"     ,"", "Nº Titulo"           ,"@!"},;
		{"LOJA"        ,"", "Loja"                ,"@!"},;
		{"NOME"        ,"", "Fornecedor"          ,"@X"},;
		{"VTITULO"     ,"", "Vlr Título"          ,"@E 999,999,999.99"},;
		{"DTEMISSAO"   ,"", "Data de Emissão"     ,""},;
		{"DTVENC"      ,"", "Vencimento"          ,""},;
		{"DTPAG"       ,"", "Data de Pagamento"    ,""}}

	//Cria uma Dialog
	DEFINE MSDIALOG oDlg TITLE "Itens do Borderô" From 9,0 To 630,900 PIXEL
	DbSelectArea("ITBR")
	DbGotop()
	@002,025 BUTTON "Excluir" SIZE 060, 015 PIXEL OF oDlg ACTION (CAFINEX(oDlg, aRet, dDtPgto))
	@002,100 BUTTON "Fechar"  SIZE 060, 015 PIXEL OF oDlg ACTION (oDlg:End())

	//Cria a MsSelect
	oMark := MsSelect():New("ITBR","","",aCpoBro,@lInverte,@cMark,{30,1,300,450},,,,,aCores)
	oMark:bMark := {| | Disp()} //Exibe a Dialog
	ACTIVATE MSDIALOG oDlg CENTERED

//	ITBR->(DbCloseArea())
//	Iif(File(cArq + GetDBExtension()),FErase(cArq  + GetDBExtension()) ,Nil)
	If ValType(oTmpTab1)	==	"O"
		oTmpTab1:Delete() //Exclui a temporária
	Endif

Return

Static Function Disp()
	RecLock("ITBR",.F.)
	If Marked("OK")
		ITBR->OK := cMark
	Else
		ITBR->OK := ""
	Endif
	MSUNLOCK()
	oMark:oBrowse:Refresh()
Return()

// Analit()
// Preenche a área temporária ITBR com os títulos vinculados aos borderôs selecionados.
//
// Parâmetros:
// - aBord: array com pares {número do borderô, filial} dos borderôs a serem rejeitados
// - dDtPgto: data de pagamento (ou usada como referência se não houver intervalo futuro)
// - dDtpgftd / dDtpgfta (opcional): intervalo de datas para pagamento futuro
//
// Funcionamento:
// 1. Para cada borderô em `aBord`, realiza uma consulta SQL unindo SE2 (títulos) com SEA (borderôs).
// 2. Aplica filtros por número e filial do borderô, além das datas informadas.
// 3. Para cada título encontrado:
//    - Insere os dados no alias ITBR: número do título, fornecedor, valor, emissão, vencimento e pagamento.
// 4. Mostra mensagens de alerta se não houver títulos encontrados ou erro na consulta.
//
// Utilização: Executada ao abrir a tela de rejeição em massa para carregar os títulos relacionados aos borderôs selecionados.

Static Function Analit(aBord, dDtPgto, dDtpgftd, dDtpgfta)
	Local cQ := ""
	Local nVlr := 0
	Local qtdBor := {}
	Local QBOR := NIL
	Local X

	// Variável para evitar ficar dando mensagem de erro a cada volta do laço
	Local lEncontrou := .F.

	If Len(aBord) == 0
		MsgStop("Nenhum borderô selecionado. Por favor, selecione um antes de continuar.", "Aviso")
		Return(NIL)
	EndIf

	FOR X := 1 TO LEN(aBord)

		cQ := " SELECT E2.R_E_C_N_O_ AS RECSE2, E2.E2_FILIAL, "
		cQ += "     E2.E2_NUMBOR, E2.E2_NUM, E2.E2_LOJA, E2.E2_NOMFOR, "
		cQ += "     E2.E2_VALOR, E2.E2_EMISSAO, E2.E2_VENCTO, EA.EA_XDTPAG "
		cQ += " FROM " + RetSqlName("SE2") + " E2 "
		cQ += " INNER JOIN " + RetSqlName("SEA") + " EA "
		cQ += "     ON E2.E2_FILIAL = EA.EA_FILIAL "
		cQ += "     AND E2.E2_NUMBOR = EA.EA_NUMBOR "
		cQ += "     AND E2.E2_NUM = EA.EA_NUM "
		cQ += " WHERE E2.D_E_L_E_T_ = ' ' "
		cQ += "     AND EA.D_E_L_E_T_ = ' ' "
		cQ += "     AND EA.EA_FILIAL = '"+aBord[X,2]+"' "
		cQ += "     AND EA.EA_NUMBOR = '"+aBord[X,1]+"' "

		IF !Empty(dDtpgftd) .AND. !Empty(dDtpgfta)
			cQ += " AND EA.EA_XDTPAG >= '" + DtoS(dDtpgftd) + "' "
			cQ += " AND EA.EA_XDTPAG <= '" + DtoS(dDtpgfta) + "' "
		ELSEIF !Empty(dDtPgto)
			cQ += " AND EA.EA_XDTPAG = '" + DtoS(dDtPgto) + "' "
		ENDIF

		cQ += " ORDER BY E2.E2_NUM "

		// Uso seguro do Alias
		QBOR := MPSysOpenQuery(ChangeQuery(cQ))

		If QBOR == NIL
			Loop
		EndIf

		If !(QBOR)->(EOF())
			lEncontrou := .T. // Marca que achou pelo menos um registro

			While !(QBOR)->(EOF())
				If ascan(qtdBor, (QBOR)->E2_NUMBOR) == 0
					aAdd(qtdBor, (QBOR)->E2_NUMBOR)
				EndIf

				nVlr += (QBOR)->E2_VALOR

				RecLock("ITBR", .T.)

				//ITBR->RECSE2    := (QBOR)->RECSE2   // Fundamental para performance futura
				//ITBR->E2_FILIAL := (QBOR)->E2_FILIAL

				ITBR->NBORDERO  := (QBOR)->E2_NUMBOR
				ITBR->NTITULO   := (QBOR)->E2_NUM
				ITBR->LOJA      := (QBOR)->E2_LOJA
				ITBR->NOME      := (QBOR)->E2_NOMFOR
				ITBR->VTITULO   := (QBOR)->E2_VALOR
				ITBR->DTEMISSAO := StoD((QBOR)->E2_EMISSAO)
				ITBR->DTVENC    := StoD((QBOR)->E2_VENCTO)
				ITBR->DTPAG     := StoD((QBOR)->EA_XDTPAG)

				MsunLock()
				(QBOR)->(DbSkip())
			End

			(QBOR)->(DbCloseArea())

		EndIf

	NEXT

	// --- MELHORIA 3: Aviso único no final ---
	If !lEncontrou
		MsgInfo("Não foram localizados títulos para os Borderôs selecionados com os filtros informados.", "Aviso")
	EndIf

Return

// CAFINEX()
// Executa a rejeição dos títulos vinculados aos borderôs listados na tela de rejeição em massa.
//
// Parâmetros:
// - oDlg: objeto da tela (MSDialog) que será encerrada após o processo
// - aRet: array com os borderôs selecionados, no formato {número, filial}
// - dDtPgto: data de pagamento original (usada no log de rejeição)
//
// Funcionamento:
// 1. Percorre o array `aRet`, que contém os borderôs selecionados.
// 2. Para cada borderô, chama a função `Atuali()` para realizar a rejeição lógica (exclusão dos dados).
// 3. Após processar todos os itens, fecha a tela (`oDlg:End()`).
//
// Utilização: Ativada pelo botão "Excluir" na tela da função `CAFINA05`.
Static Function CAFINEX(oDlg, aRet, dDtPgto)
	Local X := 0
	FOR X := 1 TO LEN(aRet)
		Atuali(aRet[X,1], dDtPgto)
	NEXT
	oDlg:End()
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} Atuali
Executa a rejeição lógica e exclusão dos títulos do borderô.
@Author Wanderley M Silva
@since 20/01/2026
@history 20/01/2026;Wanderley M Silva; Otimizado com Inner Join e Acesso Direto (ISAM) na SEA.
/*/
//-------------------------------------------------------------------
Static Function Atuali(_NBORDERO, dDtPgto)
	Local cNF, cSer, cCodForn, cLoja, cParcela, cTipo, cNome
	Local nValor, cNumBor, dDataPgb
	Local lRet      := .T.


	Begin Transaction

		If lRet

			// ----------------------------------------------------------------------
			// 2. ATUALIZAÇÃO DA SE2 (Títulos)
			// ----------------------------------------------------------------------
			DbSelectArea("SE2")
			SE2->(DbSetOrder(15)) // Índice: E2_FILIAL + E2_NUMBOR

			While SE2->(DbSeek(xFilial("SE2") + _NBORDERO))

				// Coleta dados do PRIMEIRO título encontrado para usar no Log lá embaixo
				If Empty(cNF)
					cNF      := SE2->E2_NUM
					cSer     := SE2->E2_PREFIXO
					cCodForn := SE2->E2_FORNECE
					cLoja    := SE2->E2_LOJA
					cParcela := SE2->E2_PARCELA
					cTipo    := SE2->E2_TIPO
					cNome    := SE2->E2_NOMFOR
					nValor   := SE2->E2_VALOR
					cNumBor  := SE2->E2_NUMBOR
				EndIf

				If Reclock("SE2", .F.)
					SE2->E2_NUMBOR  := ""
					SE2->E2_XBLOCKP := "C"
					SE2->E2_DTBORDE := CToD("")
					SE2->E2_XAGECAO := CToD("")
					//SE2->E2_SITUACA := "0"
					SE2->(MsUnlock())
				EndIf

			EndDo

			// ----------------------------------------------------------------------
			// 3. EXCLUSÃO DA SEA (Cabeçalho) - DELETA O REGISTRO
			// ----------------------------------------------------------------------
			DbSelectArea("SEA")
			SEA->(DbSetOrder(1)) // Filial + NumBor

			// PADRÃO SEGURO: Enquanto encontrar (DbSeek), deleta.
			While SEA->(DbSeek(xFilial("SEA") + _NBORDERO))

				If Empty(dDataPgb)
					dDataPgb := SEA->EA_XDTPAG
					dDtPgto  := dDataPgb
				EndIf

				If Reclock("SEA", .F.)
					SEA->(DbDelete())
					SEA->(MsUnlock())
				EndIf

			EndDo

			// Grava o Log somente agora, garantindo que temos os dados
			If !Empty(cNF)
				RegistraExclusaoLog(cNF, cSer, cCodForn, cLoja, cNome, nValor, cParcela, cTipo, cNumBor, dDtPgto)
			EndIf

			// ----------------------------------------------------------------------
			// 4. EXCLUSÃO DA P01 (Pré-Borderô) - DELETA O REGISTRO
			// ----------------------------------------------------------------------
			DbSelectArea("P01")
			P01->(DbSetOrder(1)) // Filial + NumBor...

			// PADRÃO SEGURO: Enquanto encontrar (DbSeek), deleta.
			While P01->(DbSeek(xFilial("P01") + _NBORDERO))
				If Reclock("P01", .F.)
					P01->(DbDelete())
					P01->(MsUnlock())
				EndIf
			EndDo

		EndIf

	End Transaction

Return lRet

// Registra no log interno do sistema a exclusão (rejeição) de um título associado a um borderô.
Static Function RegistraExclusaoLog(cNF, cSer, cCodForn, cLoja, cNome, nValor, cParcela, cTipo, cNumBor, dDtPgto)
	Local oLog
	Local lRet := .T.

	oLog := EVS2_LOG_GENERICO():New()
	If !oLog:AddLog("SE2", 0, "COCKPIT DE PAGAMENTOS", cNF, cSer, cCodForn, cLoja, cNome, nValor, cParcela, cTipo, "REJEICAO", "Rejeição completa de borderô", cNumBor, dDtPgto)
		lRet := .F.
	EndIf
	FREEOBJ(oLog)

Return lRet


/*
TESTE EM DEBUG DA MUDANÇA CRIATRAB PARA FWTEMPORARYTABLE
*/
/*
User Function DBG_CriaTabelaTemp()

	RpcSetType(2)
	RpcSetEnv("01","2010022001")

    U_CAFINA05({}, date())

Return Nil
*/
