#include "totvs.ch"
#include "report.ch"
#include "fwcommand.ch"

// Saída escolhida no TReport
#define REL_DEVICE_PLANILHA   4          // oReport:nDevice quando o usuário escolhe "Planilha"

// Log de importação (P25)
#define LOG_STATUS_ERRO       "E"        // P25_STATUS dos logs com erro
#define LOG_TAM_IMPRESSAO     1024       // caracteres do log na impressão (mesmo limite do fonte anterior)
#define LOG_COLUNAS_XLS       100        // colunas por linha do log na planilha

// Posições do array de filtros (respostas do ParamBox)
#define FIL_EMISSAO_DE        1
#define FIL_EMISSAO_ATE       2
#define FIL_FORNEC_DE         3
#define FIL_FORNEC_ATE        4
#define FIL_LOJA_DE           5
#define FIL_LOJA_ATE          6
#define FIL_CNPJ              7
#define FIL_NOTA_DE           8
#define FIL_NOTA_ATE          9
#define FIL_SERIE_DE         10
#define FIL_SERIE_ATE        11

// Planilha (FwMsExcelXlsx)
#define XLS_ESQUERDA          1
#define XLS_CENTRO            2
#define XLS_GERAL             1
#define XLS_DATA              4
#define XLS_ABA               "CAOA"
#define XLS_TABELA            "Relatório Logs com erros"
#define XLS_PRINTER_MIN       "2.1.0"    // versão mínima da printer.exe para gerar .xlsx
#define XLS_REMOTE_HTML       5          // GetRemoteType() no SmartClient HTML (WebApp)
#define XLS_LIMITE_MEMORIA    5000       // acima disso a planilha é gravada direto em arquivo
#define XLS_TAM_CELULA        32000      // limite de texto por célula (o Excel aceita até 32.767)

/*/{Protheus.doc} F01235R1
Relatório de logs com erro na importação de notas de entrada (tabela P25).
@type user function
@author Ronaldo Dantas
@since 04/11/2026
@version 12.2510
@return nil
@history 18/11/2026, Odair Junior, Filtro de fornecedor trocado pelo CNPJ/CPF do emitente (P25_CGC). Consulta parametrizada (FWExecStatement), log completo lido pelo RECNO, código do fornecedor buscado no SA2 quando a P25 vem sem e planilha .xlsx (FwMsExcelXlsx) sem depender do Excel instalado.
@history 19/11/2026, Odair Junior, Filtros de fornecedor de/até (consulta padrão SA2), loja de/até e série de/até. Coluna Loja na impressão e na planilha. Código e loja pelo CNPJ no SA2 e no SA1. Coluna Filial com a filial do cadastro encontrado (qualquer filial).
@history 19/11/2026, Odair Junior, Código, loja e filial sempre do cadastro achado pelo CNPJ: o P25_CODCLI é o código do emitente na DealerNet e só aparece quando o CNPJ não está cadastrado. Filtro de fornecedor igual à coluna do relatório. Log da planilha sem palavras grudadas na quebra de linha.
@history 19/11/2026, Odair Junior, Coluna Filial passa a ser a filial de entrada da nota: o CNPJ da CAOA gravado no log (P25_CGCCAO) procurado no cadastro de empresas (FWLoadSM0), no lugar da filial do cadastro do fornecedor.
/*/
User Function F01235R1()

	Local aFiltros  As Array
	Local oReport   As Object

	aFiltros := {}
	oReport  := Nil

	If PergFiltro(@aFiltros)
		oReport := ReportDef(aFiltros)
		oReport:PrintDialog()
		FreeObj(oReport)
	EndIf

Return Nil

/*/{Protheus.doc} PergFiltro
Monta e exibe os filtros do relatório: emissão, fornecedor de/até (consulta padrão SA2), loja de/até,
CNPJ/CPF do emitente (P25_CGC), número e série da nota.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param aFiltros, array, Respostas do ParamBox (por referência), nas posições FIL_*
@return logical, .T. quando o usuário confirmou os filtros
/*/
Static Function PergFiltro(aFiltros)

	Local aPergs    As Array
	Local nTamFor   As Numeric
	Local nTamLoj   As Numeric
	Local nTamCgc   As Numeric
	Local nTamDoc   As Numeric
	Local nTamSer   As Numeric
	Local cPicCgc   As Character
	Local dInicio   As Date

	aPergs  := {}
	nTamFor := TamSX3("A2_COD")[1]
	nTamLoj := TamSX3("A2_LOJA")[1]
	nTamCgc := TamSX3("P25_CGC")[1]
	nTamDoc := TamSX3("P25_NUMDOC")[1]
	nTamSer := TamSX3("P25_SERIE")[1]
	cPicCgc := AllTrim(GetSX3Cache("P25_CGC", "X3_PICTURE"))
	dInicio := dDataBase - Day(dDataBase) + 1

	If Empty(cPicCgc)
		cPicCgc := "@!"
	EndIf

	// {Tipo, Pergunta, Inicial, Picture, Validação, F3, When, Largura, Obrigatório}
	aAdd(aPergs, {1, "Emissão de"       , dInicio                , "@D"   , ""                                  , ""   , "", 50, .T.})
	aAdd(aPergs, {1, "Emissão até"      , dDataBase              , "@D"   , "MV_PAR02 >= MV_PAR01"              , ""   , "", 50, .T.})
	aAdd(aPergs, {1, "Fornecedor de"    , Space(nTamFor)         , "@!"   , ""                                  , "SA2", "", 50, .F.})
	aAdd(aPergs, {1, "Fornecedor até"   , Replicate("Z", nTamFor), "@!"   , "MV_PAR04 >= MV_PAR03"              , "SA2", "", 50, .F.})
	aAdd(aPergs, {1, "Loja de"          , Space(nTamLoj)         , "@!"   , ""                                  , ""   , "", 30, .F.})
	aAdd(aPergs, {1, "Loja até"         , Replicate("Z", nTamLoj), "@!"   , "MV_PAR06 >= MV_PAR05"              , ""   , "", 30, .F.})
	aAdd(aPergs, {1, "CNPJ/CPF emitente", Space(nTamCgc)         , cPicCgc, "Empty(MV_PAR07) .Or. CGC(MV_PAR07)", ""   , "", 80, .F.})
	aAdd(aPergs, {1, "Número NF de"     , Space(nTamDoc)         , "@!"   , ""                                  , "SF1", "", 70, .F.})
	aAdd(aPergs, {1, "Número NF até"    , Replicate("Z", nTamDoc), "@!"   , "MV_PAR09 >= MV_PAR08"              , "SF1", "", 70, .F.})
	aAdd(aPergs, {1, "Série de"         , Space(nTamSer)         , "@!"   , ""                                  , ""   , "", 30, .F.})
	aAdd(aPergs, {1, "Série até"        , Replicate("Z", nTamSer), "@!"   , "MV_PAR11 >= MV_PAR10"              , ""   , "", 30, .F.})

Return ParamBox(aPergs, "Filtro de Log c/ erro", @aFiltros, , , .T., 0, 0, , "F01235R1S", .T., .F.)

/*/{Protheus.doc} ReportDef
Definição do relatório (TReport) e das células da seção de logs.
@type static function
@author Ronaldo Dantas
@since 04/11/2026
@version 12.2510
@param aFiltros, array, Filtros confirmados no ParamBox
@return object, Objeto TReport do relatório
@history 18/11/2026, Odair Junior, ParamBox separado em PergFiltro. Novas colunas CNPJ e SERIE. Título da seção corrigido (era o código da filial).
@history 19/11/2026, Odair Junior, Nova coluna LOJA.
/*/
Static Function ReportDef(aFiltros)

	Local oReport   As Object
	Local oSection  As Object

	oReport := TReport():New("F01235R1", "Relatório Logs com erros", "", {|oRel| PrintReport(oRel, aFiltros)}, ;
		"LOGs de ERROs na importação", .F.)

	oReport:SetEdit(.F.)             // bloqueia a personalização
	oReport:NoUserFilter()           // não permite filtro de usuário
	oReport:DisableOrientation()     // não permite alterar a orientação da página
	oReport:HideParamPage()          // oculta a página de parâmetros
	oReport:nFontBody        := 8    // tamanho da fonte
	oReport:nLineHeight      := 30   // altura da linha
	oReport:oPage:nPaperSize := 9    // 9 = A4
	oReport:SetPortrait()

	oSection := TRSection():New(oReport, "Logs com erro")
	oSection:SetHeaderSection(.T.)
	oSection:SetHeaderPage(.F.)
	oSection:SetLineBreak(.F.)

	TRCell():New(oSection, "FILIAL"    , "", "FILIAL"    , "", 15 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "CNPJ"      , "", "CNPJ"      , "", 18 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "FORNECEDOR", "", "FORNECEDOR", "", 06 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "LOJA"      , "", "LOJA"      , "", 04 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "EMISSAO"   , "", "EMISSAO"   , "", 10 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "NOTA"      , "", "NOTA"      , "", 09 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "SERIE"     , "", "SERIE"     , "", 03 , .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)
	TRCell():New(oSection, "LOG"       , "", "LOG"       , "", 200, .F., /*bBlock*/, "LEFT", .T., "LEFT", , , .T., , , .F.)

Return oReport

/*/{Protheus.doc} PrintReport
Consulta os logs com erro e envia o resultado para a impressão (TReport) ou para a planilha .xlsx.
@type static function
@author Ronaldo Dantas
@since 04/11/2026
@version 12.2510
@param oReport, object, Objeto TReport
@param aFiltros, array, Filtros confirmados no ParamBox
@return logical, .T. = impresso; .F. = sem registros ou saída em planilha (gerada por esta rotina)
@table P25, SA1, SA2
@history 18/11/2026, Odair Junior, Consulta parametrizada (FWExecStatement) com filtro por CNPJ/CPF, log lido pelo RECNO (texto completo, sem funções do Oracle), código do fornecedor pelo SA2 quando a P25 vem sem, contagem real para a régua e checagem da planilha só quando a saída é planilha.
@history 19/11/2026, Odair Junior, Mapa CNPJ da CAOA x filial (MapaFil) para a coluna Filial, que é a filial de entrada da nota.
/*/
Static Function PrintReport(oReport, aFiltros)

	Local aArea     As Array
	Local aAreaP25  As Array
	Local aAreaSA2  As Array
	Local aAreaSA1  As Array
	Local cAlias    As Character
	Local nTotal    As Numeric
	Local lPlanilha As Logical
	Local lRet      As Logical
	Local oExec     As Object
	Local jFornec   As Object
	Local jFiliais  As Object

	aArea     := FWGetArea()
	cAlias    := ""
	nTotal    := 0
	lPlanilha := (oReport:nDevice == REL_DEVICE_PLANILHA)
	lRet      := .T.
	oExec     := Nil
	jFornec   := JsonObject():New()     // CNPJ x cadastro (SA2 e SA1) já pesquisado
	jFiliais  := MapaFil()              // CNPJ da CAOA x filial: filial de entrada da nota

	DbSelectArea("P25")     // o log (campo memo) é lido direto da P25 pelo RECNO
	aAreaP25 := P25->(FWGetArea())

	DbSelectArea("SA2")     // fornecedor pelo CNPJ do emitente
	aAreaSA2 := SA2->(FWGetArea())
	SA2->(DbSetOrder(3))    // A2_FILIAL + A2_CGC

	DbSelectArea("SA1")     // cliente: nota de devolução ou beneficiamento
	aAreaSA1 := SA1->(FWGetArea())
	SA1->(DbSetOrder(3))    // A1_FILIAL + A1_CGC

	nTotal := ContaLogs(aFiltros)

	If nTotal == 0
		Help(,, "ATENÇÃO",, "Nenhum registro foi encontrado.", 1, 0,,,,,, {"Informe um filtro diferente e tente novamente."})
		lRet := .F.
	Else
		oExec  := PrepQuery(.F., aFiltros)
		cAlias := oExec:OpenAlias(GetNextAlias())
		TCSetField(cAlias, "P25_DTEMIS", "D", 8, 0)

		oReport:SetMeter(nTotal)

		If lPlanilha
			GeraXlsx(oReport, cAlias, nTotal, jFornec, jFiliais)
		Else
			ImprLogs(oReport, cAlias, jFornec, jFiliais)
		EndIf

		(cAlias)->(DbCloseArea())
		oExec:Destroy()
	EndIf

	FreeObj(jFornec)
	FreeObj(jFiliais)
	FWRestArea(aAreaSA1)
	FWRestArea(aAreaSA2)
	FWRestArea(aAreaP25)
	FWRestArea(aArea)

	// Na saída em planilha o arquivo é gerado por esta rotina: retorna .F., como no fonte anterior
	If lPlanilha
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} ImprLogs
Imprime os logs pelo TReport (impressora, PDF, spool ou e-mail).
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param oReport, object, Objeto TReport
@param cAlias, character, Alias da consulta dos logs
@param jFornec, object, JsonObject com os fornecedores já pesquisados (FornLoja)
@param jFiliais, object, Mapa CNPJ da CAOA x filial (MapaFil)
@return nil
@history 19/11/2026, Odair Junior, Filial de entrada da nota (FilEntr) na coluna FILIAL.
/*/
Static Function ImprLogs(oReport, cAlias, jFornec, jFiliais)

	Local oSection  As Object
	Local cLog      As Character
	Local aForn     As Array

	oSection := oReport:Section(1)
	cLog     := ""
	aForn    := {}

	oReport:PrintText(" ")
	oReport:SkipLine()
	oSection:Init()

	While !(cAlias)->(Eof()) .And. !oReport:Cancel()
		cLog  := Left(LogLinha(LeLogP25((cAlias)->RECNOP25)), LOG_TAM_IMPRESSAO)
		aForn := FornLoja((cAlias)->P25_CODCLI, (cAlias)->P25_CGC, jFornec)

		oSection:Cell("FILIAL"    ):SetValue(FilEntr((cAlias)->P25_CGCCAO, jFiliais))
		oSection:Cell("CNPJ"      ):SetValue(FormataCgc((cAlias)->P25_CGC))
		oSection:Cell("FORNECEDOR"):SetValue(aForn[1])
		oSection:Cell("LOJA"      ):SetValue(aForn[2])
		oSection:Cell("EMISSAO"   ):SetValue((cAlias)->P25_DTEMIS)
		oSection:Cell("NOTA"      ):SetValue((cAlias)->P25_NUMDOC)
		oSection:Cell("SERIE"     ):SetValue((cAlias)->P25_SERIE)
		oSection:Cell("LOG"       ):SetValue(cLog)
		oSection:PrintLine()

		oReport:ThinLine()
		oReport:IncMeter()
		(cAlias)->(DbSkip())
	EndDo

	oSection:Finish()
	oReport:EndPage(.T.)

Return Nil

/*/{Protheus.doc} GeraXlsx
Gera a planilha .xlsx dos logs (FwMsExcelXlsx) no servidor e entrega ao usuário (SmartClient ou WebApp).
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param oReport, object, Objeto TReport (régua e cancelamento)
@param cAlias, character, Alias da consulta dos logs
@param nTotal, numeric, Quantidade de logs da consulta
@param jFornec, object, JsonObject com os fornecedores já pesquisados (FornLoja)
@param jFiliais, object, Mapa CNPJ da CAOA x filial (MapaFil)
@return logical, .T. quando a planilha foi gravada e entregue
@history 19/11/2026, Odair Junior, Filial de entrada da nota (FilEntr) na coluna Filial.
/*/
Static Function GeraXlsx(oReport, cAlias, nTotal, jFornec, jFiliais)

	Local cArquivo  As Character
	Local cErro     As Character
	Local lOk       As Logical
	Local oExcel    As Object
	Local aForn     As Array

	cArquivo := ""
	cErro    := ""
	lOk      := .F.
	oExcel   := Nil
	aForn    := {}

	If !PrinterOk(@cErro)
		MsgStop(cErro, "Planilha")
	Else
		oExcel := FwMsExcelXlsx():New()
		If nTotal > XLS_LIMITE_MEMORIA
			oExcel:SetWriteinFile(.T.)  // grande volume: grava direto em arquivo (antes de qualquer AddRow)
		EndIf
		oExcel:SetFont("Arial")
		oExcel:SetFontSize(10)

		oExcel:AddWorkSheet(XLS_ABA)
		oExcel:AddTable(XLS_ABA, XLS_TABELA)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, "Filial"                         , XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_CGC"))   , XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_CODCLI")), XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("A2_LOJA"))   , XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_DTEMIS")), XLS_CENTRO  , XLS_DATA)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_NUMDOC")), XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_SERIE")) , XLS_ESQUERDA, XLS_GERAL)
		oExcel:AddColumn(XLS_ABA, XLS_TABELA, AllTrim(FWX3Titulo("P25_LOGIMP")), XLS_ESQUERDA, XLS_GERAL)

		While !(cAlias)->(Eof()) .And. !oReport:Cancel()
			aForn := FornLoja((cAlias)->P25_CODCLI, (cAlias)->P25_CGC, jFornec)
			oExcel:AddRow(XLS_ABA, XLS_TABELA, {;
				FilEntr((cAlias)->P25_CGCCAO, jFiliais),;
				FormataCgc((cAlias)->P25_CGC),;
				aForn[1],;
				aForn[2],;
				(cAlias)->P25_DTEMIS,;
				AllTrim((cAlias)->P25_NUMDOC),;
				AllTrim((cAlias)->P25_SERIE),;
				LogXlsx(LeLogP25((cAlias)->RECNOP25));
			})
			oReport:IncMeter()
			(cAlias)->(DbSkip())
		EndDo

		If !oReport:Cancel()
			cArquivo := ArqXlsx()
			oExcel:Activate()
			oExcel:GetXMLFile(cArquivo)
			oExcel:DeActivate()
			lOk := File(cArquivo)
			If !lOk
				MsgStop("Não foi possível gravar a planilha " + cArquivo + " no servidor.", "Planilha")
			EndIf
		EndIf
		FreeObj(oExcel)

		If lOk
			EntregaXls(cArquivo)
		EndIf
	EndIf

Return lOk

/*/{Protheus.doc} ContaLogs
Conta os logs com erro que atendem aos filtros (régua do relatório e aviso de "nenhum registro").
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param aFiltros, array, Filtros confirmados no ParamBox
@return numeric, Quantidade de logs
/*/
Static Function ContaLogs(aFiltros)

	Local nTotal    As Numeric
	Local oExec     As Object

	oExec  := PrepQuery(.T., aFiltros)
	nTotal := oExec:ExecScalar("TOTAL")
	oExec:Destroy()

Return nTotal

/*/{Protheus.doc} PrepQuery
Cria o FWExecStatement da consulta dos logs e associa os filtros aos parâmetros (?), na ordem da consulta.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param lContagem, logical, .T. para a contagem (COUNT); .F. para a lista
@param aFiltros, array, Filtros confirmados no ParamBox
@return object, FWExecStatement pronto para OpenAlias ou ExecScalar (liberar com Destroy)
@history 19/11/2026, Odair Junior, Sem os parâmetros do P25_CODCLI (código da DealerNet) no filtro de fornecedor.
/*/
Static Function PrepQuery(lContagem, aFiltros)

	Local cCgc       As Character
	Local lFiltraCgc As Logical
	Local lFiltraFor As Logical
	Local nTamFor    As Numeric
	Local nTamLoj    As Numeric
	Local nParam     As Numeric
	Local oExec      As Object

	nTamFor    := TamSX3("A2_COD")[1]
	nTamLoj    := TamSX3("A2_LOJA")[1]
	cCgc       := AllTrim(aFiltros[FIL_CNPJ])
	lFiltraCgc := !Empty(cCgc)
	lFiltraFor := !FaixaToda(aFiltros[FIL_FORNEC_DE], aFiltros[FIL_FORNEC_ATE]) .Or. ;
	              !FaixaToda(aFiltros[FIL_LOJA_DE], aFiltros[FIL_LOJA_ATE])
	nParam     := 8
	oExec      := FWExecStatement():New(QueryLogs(lContagem, lFiltraCgc, lFiltraFor))

	oExec:SetString(1, FWxFilial("P25"))
	oExec:SetString(2, PadR(LOG_STATUS_ERRO, TamSX3("P25_STATUS")[1]))
	oExec:SetDate(3, aFiltros[FIL_EMISSAO_DE])
	oExec:SetDate(4, aFiltros[FIL_EMISSAO_ATE])
	oExec:SetString(5, aFiltros[FIL_NOTA_DE])
	oExec:SetString(6, aFiltros[FIL_NOTA_ATE])
	oExec:SetString(7, aFiltros[FIL_SERIE_DE])
	oExec:SetString(8, aFiltros[FIL_SERIE_ATE])

	// Os parâmetros seguintes só existem na consulta quando o filtro foi informado, na mesma ordem da QueryLogs
	If lFiltraCgc
		nParam++
		oExec:SetString(nParam, PadR(cCgc, TamSX3("P25_CGC")[1]))
	EndIf

	If lFiltraFor
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_FORNEC_DE], nTamFor))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_FORNEC_ATE], nTamFor))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_LOJA_DE], nTamLoj))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_LOJA_ATE], nTamLoj))
		nParam++
		oExec:SetString(nParam, Space(TamSX3("A2_CGC")[1]))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_FORNEC_DE], TamSX3("A1_COD")[1]))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_FORNEC_ATE], TamSX3("A1_COD")[1]))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_LOJA_DE], TamSX3("A1_LOJA")[1]))
		nParam++
		oExec:SetString(nParam, PadR(aFiltros[FIL_LOJA_ATE], TamSX3("A1_LOJA")[1]))
		nParam++
		oExec:SetString(nParam, Space(TamSX3("A1_CGC")[1]))
	EndIf

Return oExec

/*/{Protheus.doc} FaixaToda
Indica se uma faixa de/até do filtro pega tudo ("de" em branco e "até" só com Z).
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cDe, character, Valor "de" da faixa
@param cAte, character, Valor "até" da faixa
@return logical, .T. quando a faixa não restringe nada
/*/
Static Function FaixaToda(cDe, cAte)

	Local cFim      As Character

	cFim := AllTrim(cAte)

Return Empty(cDe) .And. !Empty(cFim) .And. cFim == Replicate("Z", Len(cFim))

/*/{Protheus.doc} QueryLogs
Monta a consulta dos logs com erro da P25, com parâmetros (?) para todos os filtros.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param lContagem, logical, .T. monta o SELECT COUNT(*); .F. monta a lista ordenada
@param lFiltraCgc, logical, .T. inclui o filtro pelo CNPJ/CPF do emitente (P25_CGC)
@param lFiltraFor, logical, .T. inclui o filtro das faixas de fornecedor e loja (cadastro do emitente no SA2 ou no SA1)
@return character, Consulta tratada pelo ChangeQuery
@history 19/11/2026, Odair Junior, Filtro de fornecedor igual à coluna do relatório (FornLoja): SA2 e, só para o CNPJ que não é fornecedor, SA1. Saiu o P25_CODCLI, que é o código da DealerNet.
@history 19/11/2026, Odair Junior, P25_CGCCAO (CNPJ da CAOA) na lista, para a filial de entrada.
/*/
Static Function QueryLogs(lContagem, lFiltraCgc, lFiltraFor)

	Local cQuery    As Character

	If lContagem
		cQuery := "SELECT COUNT(*) AS TOTAL"
	Else
		cQuery := "SELECT P25.P25_FILIAL, P25.P25_CGCCAO, P25.P25_CGC, P25.P25_CODCLI, P25.P25_DTEMIS,"
		cQuery += "       P25.P25_NUMDOC, P25.P25_SERIE, P25.R_E_C_N_O_ AS RECNOP25"
	EndIf

	cQuery += "  FROM " + RetSqlName("P25") + " P25"
	cQuery += " WHERE P25.P25_FILIAL = ?"
	cQuery += "   AND P25.P25_STATUS = ?"
	cQuery += "   AND P25.P25_DTEMIS BETWEEN ? AND ?"
	cQuery += "   AND P25.P25_NUMDOC BETWEEN ? AND ?"
	cQuery += "   AND P25.P25_SERIE BETWEEN ? AND ?"
	If lFiltraCgc
		cQuery += "   AND P25.P25_CGC = ?"
	EndIf
	If lFiltraFor
		// Fornecedor/loja do cadastro do emitente, como na coluna do relatório (FornLoja), em qualquer filial: o CNPJ
		// no SA2 (fornecedor) dentro das faixas ou, se o CNPJ não for fornecedor, no SA1 (cliente, nota de devolução ou
		// beneficiamento). O P25_CODCLI não entra: é o código do emitente na DealerNet, não o do Protheus.
		cQuery += "   AND (P25.P25_CGC IN (SELECT SA2.A2_CGC"
		cQuery += "                          FROM " + RetSqlName("SA2") + " SA2"
		cQuery += "                         WHERE SA2.A2_COD BETWEEN ? AND ?"
		cQuery += "                           AND SA2.A2_LOJA BETWEEN ? AND ?"
		cQuery += "                           AND SA2.A2_CGC <> ?"
		cQuery += "                           AND SA2.D_E_L_E_T_ = ' ')"
		cQuery += "        OR (P25.P25_CGC IN (SELECT SA1.A1_CGC"
		cQuery += "                              FROM " + RetSqlName("SA1") + " SA1"
		cQuery += "                             WHERE SA1.A1_COD BETWEEN ? AND ?"
		cQuery += "                               AND SA1.A1_LOJA BETWEEN ? AND ?"
		cQuery += "                               AND SA1.A1_CGC <> ?"
		cQuery += "                               AND SA1.D_E_L_E_T_ = ' ')"
		cQuery += "            AND NOT EXISTS (SELECT 1"
		cQuery += "                              FROM " + RetSqlName("SA2") + " SA2F"
		cQuery += "                             WHERE SA2F.A2_CGC = P25.P25_CGC"
		cQuery += "                               AND SA2F.D_E_L_E_T_ = ' ')))"
	EndIf
	cQuery += "   AND P25.D_E_L_E_T_ = ' '"

	If !lContagem
		cQuery += " ORDER BY P25.P25_FILIAL, P25.P25_DTEMIS, P25.P25_NUMDOC, P25.P25_SERIE"
	EndIf

Return ChangeQuery(cQuery)

/*/{Protheus.doc} LeLogP25
Lê o log (campo memo P25_LOGIMP) do registro da P25 pelo RECNO. O memo não é trazido na consulta:
assim o texto vem completo e a consulta não depende de funções de um banco específico.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param nRecno, numeric, RECNO do registro na P25
@return character, Texto do log ("" se o registro não for encontrado)
/*/
Static Function LeLogP25(nRecno)

	Local cLog      As Character

	cLog := ""

	P25->(DbGoTo(nRecno))
	If P25->(Recno()) == nRecno
		cLog := P25->P25_LOGIMP
	EndIf

Return cLog

/*/{Protheus.doc} FornLoja
Código e loja do cadastro do emitente do log, pelo CNPJ/CPF (P25_CGC): o fornecedor (SA2) e, se o CNPJ não for
fornecedor, o cliente (SA1, nota de devolução ou beneficiamento), em qualquer filial (CadCgc). O P25_CODCLI é o
código do emitente na DealerNet, não o do Protheus: só aparece quando o CNPJ não está cadastrado, com a loja em branco.
O resultado fica guardado por CNPJ.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cCodCli, character, P25_CODCLI do log (código do emitente na DealerNet)
@param cCgc, character, P25_CGC do log
@param jFornec, object, JsonObject com os CNPJs já pesquisados (valor = {cadastro SA2, cadastro SA1})
@return array, {código, loja} ("" quando não houver)
@history 19/11/2026, Odair Junior, Passou a devolver a loja do cadastro, pesquisando o CNPJ no SA2 e no SA1 em qualquer filial (antes CodFornec).
@history 19/11/2026, Odair Junior, O cadastro achado pelo CNPJ vale sempre. Antes só valia quando o código batia com o P25_CODCLI, que é o código da DealerNet, e código e loja saíam errados.
@history 19/11/2026, Odair Junior, Não devolve mais a filial do cadastro: a coluna Filial é a filial de entrada da nota (FilEntr).
/*/
Static Function FornLoja(cCodCli, cCgc, jFornec)

	Local aSA2      As Array
	Local aSA1      As Array
	Local aCache    As Array
	Local aRet      As Array
	Local cChave    As Character

	aSA2   := {"", ""}
	aSA1   := {"", ""}
	aCache := {}
	cChave := AllTrim(cCgc)
	aRet   := {AllTrim(cCodCli), ""}    // CNPJ não cadastrado: código da DealerNet, sem loja

	If !Empty(cChave)
		If ValType(jFornec[cChave]) == "A"
			aCache := jFornec[cChave]
			aSA2   := aCache[1]
			aSA1   := aCache[2]
		Else
			aSA2 := CadCgc("SA2", cChave)
			aSA1 := CadCgc("SA1", cChave)
			jFornec[cChave] := {aSA2, aSA1}
		EndIf
	EndIf

	// Nota de entrada: o fornecedor (SA2) primeiro; se o CNPJ não for fornecedor, o cliente (SA1)
	If !Empty(aSA2[1])
		aRet := aClone(aSA2)
	ElseIf !Empty(aSA1[1])
		aRet := aClone(aSA1)
	EndIf

Return aRet

/*/{Protheus.doc} CadCgc
Procura o CNPJ/CPF no cadastro de fornecedores (SA2) ou de clientes (SA1). Primeiro na filial atual, pelo índice 3
(filial + CGC), posicionado na PrintReport. Se não achar, procura nas outras filiais por consulta e fica o de menor
filial, código e loja.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cTab, character, "SA2" (fornecedor) ou "SA1" (cliente)
@param cCgc, character, CNPJ/CPF do emitente
@return array, {código, loja} ("" quando não encontrar)
@history 19/11/2026, Odair Junior, Filial atual pelo índice 3 (DbSeek); consulta só para as outras filiais.
@history 19/11/2026, Odair Junior, Devolve só código e loja (a filial do cadastro saiu do relatório).
/*/
Static Function CadCgc(cTab, cCgc)

	Local aRet      As Array
	Local cPref     As Character
	Local cChave    As Character
	Local cQuery    As Character
	Local cAlias    As Character
	Local oExec     As Object

	aRet   := {"", ""}
	cPref  := SubStr(cTab, 2, 2)     // A2 ou A1: a tabela é fixa no fonte, não vem do usuário
	cChave := PadR(cCgc, TamSX3(cPref + "_CGC")[1])

	// 1) Filial atual: índice 3 (filial + CGC)
	If (cTab)->(DbSeek(FWxFilial(cTab) + cChave))
		aRet := {AllTrim((cTab)->(FieldGet(FieldPos(cPref + "_COD")))),;
				 AllTrim((cTab)->(FieldGet(FieldPos(cPref + "_LOJA"))))}
	Else
		// 2) Outras filiais: consulta pelo CGC, só para o CNPJ que não está na filial atual
		cQuery := "SELECT " + cPref + "_COD AS CODCAD, " + cPref + "_LOJA AS LOJCAD"
		cQuery += "  FROM " + RetSqlName(cTab)
		cQuery += " WHERE " + cPref + "_CGC = ?"
		cQuery += "   AND D_E_L_E_T_ = ' '"
		cQuery += " ORDER BY " + cPref + "_FILIAL, " + cPref + "_COD, " + cPref + "_LOJA"

		oExec  := FWExecStatement():New(ChangeQuery(cQuery))
		oExec:SetString(1, cChave)
		cAlias := oExec:OpenAlias(GetNextAlias())

		If !(cAlias)->(Eof())
			aRet := {AllTrim((cAlias)->CODCAD), AllTrim((cAlias)->LOJCAD)}
		EndIf

		(cAlias)->(DbCloseArea())
		oExec:Destroy()
	EndIf

Return aRet

/*/{Protheus.doc} MapaFil
Monta o mapa CNPJ x filial das filiais do grupo de empresas logado, pelo cadastro de empresas (FWLoadSM0, sem acesso
direto à SM0). Serve para mostrar a filial de entrada da nota a partir do CNPJ da CAOA gravado no log (P25_CGCCAO).
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@return object, JsonObject com o CNPJ da filial (sem espaços) como chave e o código da filial como valor
/*/
Static Function MapaFil()

	Local aSM0      As Array
	Local jFiliais  As Object
	Local nFil      As Numeric

	aSM0     := FWLoadSM0()
	jFiliais := JsonObject():New()
	nFil     := 0

	For nFil := 1 To Len(aSM0)
		If aSM0[nFil][SM0_GRPEMP] == cEmpAnt .And. !Empty(aSM0[nFil][SM0_CGC])
			jFiliais[AllTrim(aSM0[nFil][SM0_CGC])] := AllTrim(aSM0[nFil][SM0_CODFIL])
		EndIf
	Next nFil

Return jFiliais

/*/{Protheus.doc} FilEntr
Filial de entrada da nota: a filial do grupo logado cujo CNPJ é o CNPJ da CAOA gravado no log (P25_CGCCAO). Se o CNPJ
não for de nenhuma filial do grupo, mostra o próprio CNPJ formatado, para a informação não se perder.
@type static function
@author Odair Junior
@since 19/11/2026
@version 12.2510
@param cCgcCaoa, character, P25_CGCCAO do log (CNPJ da filial da CAOA que recebeu a nota)
@param jFiliais, object, Mapa CNPJ x filial (MapaFil)
@return character, Código da filial de entrada (ou o CNPJ formatado, se não achar)
/*/
Static Function FilEntr(cCgcCaoa, jFiliais)

	Local cChave    As Character
	Local cCodFil   As Character

	cChave  := AllTrim(cCgcCaoa)
	cCodFil := FormataCgc(cCgcCaoa)

	If !Empty(cChave) .And. ValType(jFiliais[cChave]) == "C"
		cCodFil := jFiliais[cChave]
	EndIf

Return cCodFil

/*/{Protheus.doc} LogLinha
Deixa o log em uma linha só, para a impressão: troca Enter e TAB por espaço e junta os espaços repetidos.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cLog, character, Texto do log
@return character, Log em uma linha
/*/
Static Function LogLinha(cLog)

	Local cTexto    As Character

	cTexto := StrTran(cLog, Chr(13), " ")
	cTexto := StrTran(cTexto, Chr(10), " ")
	cTexto := StrTran(cTexto, Chr(9) , " ")

Return AllTrim(UmEspaco(cTexto))

/*/{Protheus.doc} LogXlsx
Prepara o log para a célula da planilha: mantém as quebras de linha do log e quebra as linhas longas
em LOG_COLUNAS_XLS colunas (U_CaoaMToA). As linhas são separadas por espaço + Chr(10): com "Quebrar Texto
Automaticamente" no Excel cada linha fica embaixo da outra; sem ele, o espaço não deixa as palavras grudarem.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cLog, character, Texto do log
@return character, Log quebrado em linhas, limitado a XLS_TAM_CELULA caracteres
@history 19/11/2026, Odair Junior, Espaço antes da quebra de linha: a planilha (FwMsExcelXlsx) não liga a quebra de texto da célula e as palavras da quebra apareciam grudadas.
/*/
Static Function LogXlsx(cLog)

	Local aLinhas   As Array
	Local cTexto    As Character
	Local nLinha    As Numeric

	// Padroniza a quebra de linha em Chr(13), que é o separador da U_CaoaMToA, e troca TAB por espaço
	cTexto := StrTran(cLog, CRLF, Chr(13))
	cTexto := StrTran(cTexto, Chr(10), Chr(13))
	cTexto := StrTran(cTexto, Chr(9), " ")

	aLinhas := U_CaoaMToA(UmEspaco(cTexto), LOG_COLUNAS_XLS, ";", .T.)

	cTexto := ""
	For nLinha := 1 To Len(aLinhas)
		If !Empty(aLinhas[nLinha])
			If !Empty(cTexto)
				cTexto += " " + Chr(10)     // o espaço separa as palavras quando a célula não quebra o texto
			EndIf
			cTexto += aLinhas[nLinha]
		EndIf
	Next nLinha

	If Len(cTexto) > XLS_TAM_CELULA
		cTexto := Left(cTexto, XLS_TAM_CELULA) + " [...]"
	EndIf

Return cTexto

/*/{Protheus.doc} UmEspaco
Troca as sequências de espaços por um espaço só.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cTexto, character, Texto de origem
@return character, Texto sem espaços repetidos
/*/
Static Function UmEspaco(cTexto)

	Local cRet      As Character

	cRet := cTexto

	While At("  ", cRet) > 0
		cRet := StrTran(cRet, "  ", " ")
	EndDo

Return cRet

/*/{Protheus.doc} FormataCgc
Formata o CNPJ (14 dígitos) ou CPF (11 dígitos) para exibição.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cCgc, character, CNPJ ou CPF sem máscara
@return character, Documento formatado (outros tamanhos voltam como estão)
/*/
Static Function FormataCgc(cCgc)

	Local cDoc      As Character

	cDoc := AllTrim(cCgc)

	If Len(cDoc) == 14
		cDoc := Transform(cDoc, "@R 99.999.999/9999-99")
	ElseIf Len(cDoc) == 11
		cDoc := Transform(cDoc, "@R 999.999.999-99")
	EndIf

Return cDoc

/*/{Protheus.doc} PrinterOk
Verifica se a printer.exe do AppServer gera .xlsx. Sem ela a FwMsExcelXlsx gera erro na montagem do arquivo.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cErro, character, Mensagem para o usuário (por referência)
@return logical, .T. quando o ambiente atende
/*/
Static Function PrinterOk(cErro)

	Local cVersao   As Character
	Local lOk       As Logical

	cVersao := AllTrim(PrinterVersion():fromServer())
	lOk     := VersaoOk(cVersao, XLS_PRINTER_MIN)

	If !lOk
		If Empty(cVersao)
			cVersao := "não encontrada"
		EndIf
		cErro := "A planilha .xlsx exige a printer.exe " + XLS_PRINTER_MIN + " ou superior no AppServer"
		cErro += " (versão atual: " + cVersao + "). Solicite a atualização ao suporte do ambiente."
	EndIf

Return lOk

/*/{Protheus.doc} VersaoOk
Compara versões no formato N.N.N por segmento numérico (comparar como texto erra em "10.0.0" x "2.1.0").
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cAtual, character, Versão instalada
@param cMinima, character, Versão mínima exigida
@return logical, .T. quando cAtual >= cMinima
/*/
Static Function VersaoOk(cAtual, cMinima)

	Local aAtual    As Array
	Local aMinima   As Array
	Local nPos      As Numeric
	Local nAtual    As Numeric
	Local lOk       As Logical
	Local lMaior    As Logical

	aAtual  := StrTokArr(cAtual, ".")
	aMinima := StrTokArr(cMinima, ".")
	nPos    := 0
	nAtual  := 0
	lOk     := !Empty(cAtual)
	lMaior  := .F.

	For nPos := 1 To Len(aMinima)
		If !lOk .Or. lMaior
			Exit
		EndIf

		nAtual := 0
		If nPos <= Len(aAtual)
			nAtual := Val(aAtual[nPos])
		EndIf

		If nAtual > Val(aMinima[nPos])
			lMaior := .T.
		ElseIf nAtual < Val(aMinima[nPos])
			lOk := .F.
		EndIf
	Next nPos

Return lOk

/*/{Protheus.doc} ArqXlsx
Caminho único do .xlsx no servidor. Quem monta o arquivo é a printer.exe do AppServer,
por isso a planilha é gravada no servidor e copiada para o usuário depois.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@return character, Caminho completo do arquivo, com extensão .xlsx
/*/
Static Function ArqXlsx()

	Local cPasta    As Character

	cPasta := "\spool\"

	If !ExistDir(cPasta)
		MakeDir(cPasta)
	EndIf

Return cPasta + "f01235r1_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + "_" + cValToChar(ThreadId()) + ".xlsx"

/*/{Protheus.doc} EntregaXls
Entrega a planilha gravada no servidor: no WebApp faz o download pelo navegador; no SmartClient
copia para a pasta temporária da estação e abre com o programa associado ao .xlsx.
@type static function
@author Odair Junior
@since 18/11/2026
@version 12.2510
@param cArquivo, character, Caminho completo do arquivo no servidor
@return nil
/*/
Static Function EntregaXls(cArquivo)

	Local cDirLocal As Character
	Local cNome     As Character

	cDirLocal := ""
	cNome     := ""

	If GetRemoteType() == XLS_REMOTE_HTML
		CpyS2TW(cArquivo, .T.)
	Else
		cDirLocal := GetTempPath()
		cNome     := SubStr(cArquivo, RAt("\", cArquivo) + 1)
		If CpyS2T(cArquivo, cDirLocal, .T.)
			FErase(cArquivo)
			ShellExecute("open", cDirLocal + cNome, "", cDirLocal, 1)
		Else
			MsgStop("Não foi possível copiar a planilha para a estação. Arquivo no servidor: " + cArquivo, "Planilha")
		EndIf
	EndIf

Return Nil
