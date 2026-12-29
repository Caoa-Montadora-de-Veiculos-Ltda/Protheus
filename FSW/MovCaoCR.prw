#include "totvs.ch"

/*/{Protheus.doc} MovCaoCR
Monta relatório com as movimentações bancárias do título a receber.
@type userfunction
@author Ciro Pedreira
@since 24/07/2025
@version 12.1.2410
@history 29/09/2026, Edson Bella, Movimentos da baixa separados conforme a Consulta Títulos a Receber (principal, juros, multa, correção, desconto e cancelamentos).
@history 01/10/2026, Sinal do valor no formato de extrato: título positivo e movimentos negativos, independente do E5_ORIGEM (corrige NCC/RA).
@history 05/10/2026, Títulos de crédito (RA/NCC): inclusão do RA não abate o saldo e baixas/cancelamentos seguem o sentido do título (igual à Consulta Títulos a Receber).
@history 09/10/2026, Estorno de compensação (E5_TIPODOC = ES) positivo e total da seção em preto.
@history 26/10/2026, Baixa cancelada (E5_SITUACA = C) sem registro de estorno: imprime a baixa e, em seguida, a linha "Canc. da Baixa" devolvendo o valor ao saldo.
@history 12/11/2026, Chamado 000961: título com CP gerado pelo Gera CP (E2_XCR) escondia todas as baixas; agora esconde só a baixa por dação (DAC), já representada pela linha do CP, e mostra a baixa do saldo remanescente (ex.: motivo RDS), zerando o saldo.
@history 12/11/2026, Chamado 000961 (estornos): dação do Gera CP cancelada (E5_SITUACA = C ou estorno ES) aparecia sem rastro, pois o CP dela é excluído no cancelamento; agora a baixa DAC cancelada aparece com a linha "Canc. da Baixa", igual à Consulta Títulos a Receber, e o total não muda.
@history 19/11/2026, Chamado 000988: a dação do Gera CP (DAC) era trocada pela linha do título a pagar (SE2), sem origem, sem motivo, com o fornecedor no lugar do cliente e o tipo do CP; agora sai o próprio movimento gravado na SE5 (origem, motivo DAC, cliente, banco e histórico "CP" + chave do CP), como as demais baixas e como a Consulta Títulos a Receber. O total não muda.
@history 10/12/2026, Chamado 001059: o histórico da dação do Gera CP mostrava a chave técnica do CP concatenada (ex.: "CP7 39543 3 ACS00430901"); agora sai "CP: 7/39543/3/ACS - FORN: 004309/01 - razão social do fornecedor" (SE2/SA2 lidos na impressão, sem alterar o E5_HISTOR gravado), com a coluna Histórico mais larga e quebra de linha, sem o limite de 80 caracteres do campo.
@history 16/12/2026, Chamado 001071 - transferência de crédito entre clientes (ID230) no histórico, pela chave E1_XCHTRF/E5_XCHTRF: na baixa do crédito de origem sai "Transferido para: cliente/loja nome - prefixo/número/parcela/tipo" (baixa da NF e NCC TRF do destino) e no destino (baixa da NF e NCC TRF) sai "Recebido de: cliente/loja nome - prefixo/número/parcela/tipo" da origem. Estorno e baixa cancelada ficam como estão.
@history 21/12/2026, Chamado 001088 - baixa com juros (ex.: retorno CNAB) deixava o total negativo no valor dos juros, pois só saía a linha do recebimento dos juros; agora juros, multa e correção saem também na linha positiva do acréscimo cobrado ("JUROS COBRADOS S/TITULO"), e o total fecha no saldo do título. No estorno/cancelamento sai o par invertido. Desconto sem mudança.
/*/
User Function MovCaoCR()

	Local oReport As Object
	Local cAliasQry As Character

	cAliasQry := GetNextAlias()

	oReport := ReportDef(cAliasQry)
	oReport:Print(.F.)

Return

/*/{Protheus.doc} Movimentos
    Busca os movimentos bancários do título.
    @type StaticFunction
    @author Ciro Pedreira
    @since 24/07/2025
    @version 12.1.2410
    @param cAliasQry, character, alias da query SQL
    @return object, objeto do FWExecStatement
/*/
Static Function Movimentos(cAliasQry) As Object

	Local aLinhas As Array
	Local cQuery As Character
	Local oQryExec As Object
	Local nParam As Numeric
	Local nTamPref As Numeric
	Local nTamNum As Numeric
	Local nTamParc As Numeric
	Local nTamTipo As Numeric
	Local cChvE1 As Character
	Local cChvE5 As Character

	aLinhas  := {}
	nParam   := 1
	nTamPref := TamSX3("E5_PREFIXO")[1]
	nTamNum  := TamSX3("E5_NUMERO")[1]
	nTamParc := TamSX3("E5_PARCELA")[1]
	nTamTipo := TamSX3("E5_TIPO")[1]
	// Chamado 001071: chave da transferência de crédito do ID230; sem o campo no dicionário, a coluna sai em branco
	cChvE1 := IIf(SE1->(FieldPos("E1_XCHTRF")) > 0, "E1_XCHTRF", "' '")
	cChvE5 := IIf(SE5->(FieldPos("E5_XCHTRF")) > 0, "E5_XCHTRF", "' '")

	cQuery := "SELECT "
	cQuery += "'" + cEmpAnt + "' AS EMPRESA, "
	cQuery += "E1_ORIGEM AS E5_ORIGEM, "	// Linha do título: origem vem do E1_ORIGEM
	cQuery += "E1_FILIAL E5_FILIAL, E1_PREFIXO E5_PREFIXO, E1_NUM E5_NUMERO, E1_PARCELA E5_PARCELA, E1_TIPO E5_TIPO, E1_VALOR E5_VALOR, E1_CLIENTE E5_CLIFOR, E1_LOJA E5_LOJA, E1_NOMCLI E5_BENEF, E1_EMISSAO E5_DATA, "
	cQuery += "E1_XNUMATR, E1_XREFER, E1_XTPSAP E5_XTPSAP, E1_BAIXA E5_BAIXA, E1_XDATLAN E5_XDATLAN, E1_NATUREZ E5_NATUREZ "
	cQuery += ",' ' AS E5_MOTBX, E1_PORTADO AS E5_BANCO, ' ' AS E5_HISTOR, ' ' AS E5_RECONC "	// 000898
	cQuery += ",' ' AS E5_TIPODOC, ' ' AS E5_RECPAG, ' ' AS E5_SEQ, 0 AS E5_VLJUROS, 0 AS E5_VLMULTA, 0 AS E5_VLCORRE, 0 AS E5_VLDESCO "
	cQuery += ",' ' AS E5_SITUACA, '        ' AS E5_DTCANBX "
	cQuery += ",'1' AS GRUPO, 'SE1' AS TIPOLIN, R_E_C_N_O_ AS RECNOMOV, " + cChvE1 + " AS CHVTRF "
	cQuery += "FROM " + RetSQLName("SE1") + " "
	cQuery += "WHERE D_E_L_E_T_ = ? "
	cQuery += "AND E1_FILIAL = ? "
	cQuery += "AND E1_NUM = ? "
	cQuery += "AND E1_PREFIXO = ? "
	cQuery += "AND E1_TIPO = ? "
	cQuery += "AND E1_PARCELA = ? "
	cQuery += "AND E1_CLIENTE = ? "
	cQuery += "AND E1_LOJA = ? "

	cQuery += "UNION ALL "

	cQuery += "SELECT "
	cQuery += "'" + cEmpAnt + "' AS EMPRESA, "
	cQuery += "E5_ORIGEM, "
	cQuery += "E5_FILIAL, E5_PREFIXO, E5_NUMERO, E5_PARCELA, E5_TIPO, E5_VALOR, E5_CLIFOR, E5_LOJA, E5_BENEF, E5_DATA, "
	cQuery += "' ' AS E1_XNUMATR, ' ' AS E1_XREFER, ' ' AS E5_XTPSAP, '          ' AS E5_BAIXA, '          ' AS E5_XDATLAN, ' ' AS E5_NATUREZ "
	cQuery += ",E5_MOTBX, E5_BANCO, E5_HISTOR, E5_RECONC "
	cQuery += ",E5_TIPODOC, ' ' AS E5_RECPAG, ' ' AS E5_SEQ, 0 AS E5_VLJUROS, 0 AS E5_VLMULTA, 0 AS E5_VLCORRE, 0 AS E5_VLDESCO "	// TIPODOC identifica o estorno da compensação
	cQuery += ",E5_SITUACA, E5_DTCANBX "
	cQuery += ",'2' AS GRUPO, 'CMP' AS TIPOLIN, R_E_C_N_O_ AS RECNOMOV, " + cChvE5 + " AS CHVTRF "
	cQuery += "FROM " + RetSQLName("SE5") + " "
	cQuery += "WHERE D_E_L_E_T_ = ? "
	cQuery += "AND E5_FILIAL = ? "
	cQuery += "AND SUBSTRING(E5_DOCUMEN, 1, ?) = ? "
	cQuery += "AND E5_CLIENTE = ? "
	cQuery += "AND E5_LOJA = ? "
	cQuery += "AND E5_MOTBX = 'CMP' "
	cQuery += "AND E5_DTCANBX = ' ' "

	cQuery += "UNION ALL "

	cQuery += "SELECT "
	cQuery += "'" + cEmpAnt + "' AS EMPRESA, "
	cQuery += "E5_ORIGEM, "
	cQuery += "E5_FILIAL, E5_PREFIXO, E5_NUMERO, E5_PARCELA, E5_TIPO, E5_VALOR, E5_CLIFOR, E5_LOJA, E5_BENEF, E5_DATA, "
	cQuery += "' ' AS E1_XNUMATR, ' ' AS E1_XREFER, ' ' AS E5_XTPSAP, '          ' AS E5_BAIXA, '          ' AS E5_XDATLAN,  ' ' AS E5_NATUREZ "
	cQuery += ",E5_MOTBX, E5_BANCO, E5_HISTOR, E5_RECONC "
	cQuery += ",' ' AS E5_TIPODOC, ' ' AS E5_RECPAG, ' ' AS E5_SEQ, 0 AS E5_VLJUROS, 0 AS E5_VLMULTA, 0 AS E5_VLCORRE, 0 AS E5_VLDESCO "
	cQuery += ",E5_SITUACA, E5_DTCANBX "
	cQuery += ",'3' AS GRUPO, 'CEC' AS TIPOLIN, R_E_C_N_O_ AS RECNOMOV, " + cChvE5 + " AS CHVTRF "
	cQuery += "FROM " + RetSQLName("SE5") + " "
	cQuery += "WHERE D_E_L_E_T_ = ? "
	cQuery += "AND E5_FILIAL = ? "
	cQuery += "AND E5_IDENTEE IN ( "
	cQuery += "    SELECT E5_IDENTEE "
	cQuery += "    FROM " + RetSQLName("SE5") + " "
	cQuery += "    WHERE D_E_L_E_T_ = ? "
	cQuery += "    AND E5_FILIAL = ? "
	cQuery += "    AND E5_NUMERO = ? "
	cQuery += "    AND E5_PREFIXO = ? "
	cQuery += "    AND E5_TIPO = ? "
	cQuery += "    AND E5_PARCELA = ? "
	cQuery += "    AND E5_CLIFOR = ? "
	cQuery += "    AND E5_LOJA = ? "
	cQuery += "    AND E5_MOTBX = 'CEC' "
	cQuery += "    AND E5_DTCANBX = ' ' "
	cQuery += ") "
	cQuery += "AND R_E_C_N_O_ NOT IN ( "
	cQuery += "     SELECT R_E_C_N_O_ "
	cQuery += "     FROM " + RetSQLName("SE5") + " "
	cQuery += "     WHERE D_E_L_E_T_ = ? "
	cQuery += "     AND E5_FILIAL = ? "
	cQuery += "     AND E5_NUMERO = ? "
	cQuery += "     AND E5_PREFIXO = ? "
	cQuery += "     AND E5_TIPO = ? "
	cQuery += "     AND E5_PARCELA = ? "
	cQuery += "     AND E5_CLIFOR = ? "
	cQuery += "     AND E5_LOJA = ? "
	cQuery += "     AND E5_DTCANBX = ' ' "
	cQuery += ") "
	cQuery += "AND E5_MOTBX = 'CEC' "
	cQuery += "AND E5_DTCANBX = ' ' "

	cQuery += "UNION ALL "

	cQuery += "SELECT "
	cQuery += "'" + cEmpAnt + "' AS EMPRESA, "
	cQuery += "SE5.E5_ORIGEM, "
	cQuery += "E5_FILIAL, E5_PREFIXO, E5_NUMERO, E5_PARCELA, E5_TIPO, E5_VALOR, E5_CLIFOR, E5_LOJA, E5_BENEF, E5_DATA, "
	cQuery += "' ' AS E1_XNUMATR, ' ' AS E1_XREFER, ' ' AS E5_XTPSAP, '          ' AS E5_BAIXA, '          ' AS E5_XDATLAN, ' ' AS E5_NATUREZ "
	cQuery += ",SE5.E5_MOTBX, E5_BANCO, E5_HISTOR, E5_RECONC "
	cQuery += ",SE5.E5_TIPODOC, SE5.E5_RECPAG, SE5.E5_SEQ, SE5.E5_VLJUROS, SE5.E5_VLMULTA, SE5.E5_VLCORRE, SE5.E5_VLDESCO "
	cQuery += ",SE5.E5_SITUACA, SE5.E5_DTCANBX "	// E5_SITUACA = C: baixa cancelada
	cQuery += ",'4' AS GRUPO, 'BX' AS TIPOLIN, SE5.R_E_C_N_O_ AS RECNOMOV, " + cChvE5 + " AS CHVTRF "
	cQuery += "FROM " + RetSQLName("SE5") + " SE5 "
	cQuery += "WHERE SE5.D_E_L_E_T_ = ? "
	cQuery += "AND SE5.E5_FILIAL = ? "
	cQuery += "AND SE5.E5_NUMERO = ? "
	cQuery += "AND SE5.E5_PREFIXO = ? "
	cQuery += "AND SE5.E5_TIPO = ? "
	cQuery += "AND SE5.E5_PARCELA = ? "
	cQuery += "AND SE5.E5_CLIFOR = ? "
	cQuery += "AND SE5.E5_LOJA = ? "
	cQuery += "AND SE5.E5_MOTBX NOT IN ('CEC', 'CMP') "
	// Sem o filtro de E5_DTCANBX: as baixas canceladas e os estornos também são listados, igual à Consulta Títulos a Receber
	// Chamado 000988: a dação do Gera CP (DAC) sai como o próprio movimento da SE5 (origem, motivo, cliente e histórico
	// "CP" + chave do CP), como as demais baixas; antes era escondida aqui e trocada pela linha do título a pagar (SE2)
	// Dação cancelada (E5_SITUACA = C) ou com estorno (ES) continua com a linha do cancelamento (ImprimeBx)

	cQuery += "ORDER BY GRUPO, E5_DATA, RECNOMOV "

	cQuery := ChangeQuery(cQuery)

	oQryExec := FWExecStatement():New(cQuery)

	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setString(nParam++, SE1->E1_NUM)
	oQryExec:setString(nParam++, SE1->E1_PREFIXO)
	oQryExec:setString(nParam++, SE1->E1_TIPO)
	oQryExec:setString(nParam++, SE1->E1_PARCELA)
	oQryExec:setString(nParam++, SE1->E1_CLIENTE)
	oQryExec:setString(nParam++, SE1->E1_LOJA)

	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setUnsafe(nParam++, AllTrim(Str(nTamPref + nTamNum + nTamParc + nTamTipo)))
	oQryExec:setString(nParam++, SE1->E1_PREFIXO + SE1->E1_NUM + SE1->E1_PARCELA + SE1->E1_TIPO)
	oQryExec:setString(nParam++, SE1->E1_CLIENTE)
	oQryExec:setString(nParam++, SE1->E1_LOJA)

	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setString(nParam++, SE1->E1_NUM)
	oQryExec:setString(nParam++, SE1->E1_PREFIXO)
	oQryExec:setString(nParam++, SE1->E1_TIPO)
	oQryExec:setString(nParam++, SE1->E1_PARCELA)
	oQryExec:setString(nParam++, SE1->E1_CLIENTE)
	oQryExec:setString(nParam++, SE1->E1_LOJA)
	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setString(nParam++, SE1->E1_NUM)
	oQryExec:setString(nParam++, SE1->E1_PREFIXO)
	oQryExec:setString(nParam++, SE1->E1_TIPO)
	oQryExec:setString(nParam++, SE1->E1_PARCELA)
	oQryExec:setString(nParam++, SE1->E1_CLIENTE)
	oQryExec:setString(nParam++, SE1->E1_LOJA)

	oQryExec:setString(nParam++, Space(1))
	oQryExec:setString(nParam++, FWxFilial("SE5"))
	oQryExec:setString(nParam++, SE1->E1_NUM)
	oQryExec:setString(nParam++, SE1->E1_PREFIXO)
	oQryExec:setString(nParam++, SE1->E1_TIPO)
	oQryExec:setString(nParam++, SE1->E1_PARCELA)
	oQryExec:setString(nParam++, SE1->E1_CLIENTE)
	oQryExec:setString(nParam++, SE1->E1_LOJA)

	cAliasQry := oQryExec:OpenAlias(cAliasQry)

Return oQryExec

/*/{Protheus.doc} ReportDef
    Definição das colunas e quebras do relatório.
    @type StaticFunction
    @author Ciro Pedreira
    @since 24/07/2025
    @version 12.1.2410
    @param cAliasQry, character, alias da consulta SQL
    @return object, objeto do TReport
/*/
Static Function ReportDef(cAliasQry As Character) As Object

	Local oReport As Object
	Local oSection2 As Object

	oReport := TReport():New("MovCaoCR", "Consulta Movimentos Bancários", "", {|oReport| PrintReport(oReport, cAliasQry) }, "Este relatorio ira imprimir a relacao dos movimentos bancários do título a receber.")

	oReport:SetLandScape(.T.)
	oReport:SetTotalInLine(.F.)
	oReport:SetDevice(1)
	oReport:HideHeader()
	oReport:HideFooter()
	oReport:HideParamPage()

	oSection1:= TRSection():New(oReport,"Título Principal","")
	TRCell():New(oSection1,"Filial"	    ,	,"",,TamSX3("E1_FILIAL")[1]+12)
	TRCell():New(oSection1,"Titulo"	    ,	,"",,TamSX3("E1_NUM")[1]+12)
	TRCell():New(oSection1,"Tp.SAP"	    ,	,"",,TamSX3("E1_XTPSAP")[1]+12)
	TRCell():New(oSection1,"Num.Apolice",	,"",,TamSX3("E1_XNUMATR")[1]+12)
	TRCell():New(oSection1,"Dt.Baixa"   ,	,"",,10+12)
	TRCell():New(oSection1,"Referência" ,	,"",,TamSX3("E1_XREFER")[1]+12)
	TRCell():New(oSection1,"Valor"	    ,	,"",,TamSX3("E1_VALOR")[1]+12)
	TRCell():New(oSection1,"Nom.Cliente",	,"",,TamSX3("E1_NOMCLI")[1]+12)

	oSection2 := TRSection():New(oReport, "Movimentos", {cAliasQry})
	oSection2:SetTotalInLine(.F.)

	TRCell():New(oSection2, "EMPRESA",    cAliasQry, 'Empr',,,,,,,,,, .T.)
	TRCell():New(oSection2, "E5_FILIAL",  cAliasQry, 'Filial',,,,,,,,,, .T.)
	TRCell():New(oSection2, "E5_DATA",    cAliasQry, 'Data',    PesqPict("SE5", "E5_DATA"   ), TamSX3("E5_DATA")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_BAIXA",   cAliasQry, 'Dt Baixa', PesqPict("SE5", "E5_DATA"   ), TamSX3("E5_DATA")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_XDATLAN", cAliasQry, 'Dt Lancto',PesqPict("SE5", "E5_DATA"   ), TamSX3("E5_DATA")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_NUMERO",  cAliasQry, 'Num.',    PesqPict("SE5", "E5_NUMERO" ), TamSX3("E5_NUMERO")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_TIPO",    cAliasQry, 'Tipo',    PesqPict("SE5", "E5_TIPO"   ), TamSX3("E5_TIPO")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_XTPSAP",  cAliasQry, 'Tp CAOA', PesqPict("SE5", "E5_TIPO"   ), TamSX3("E5_TIPO")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_VALOR",   cAliasQry, 'Valor',   PesqPict("SE5", "E5_VALOR"  ), TamSX3("E5_VALOR")[1]+3,,,,,,,, .T.)
	TRCell():New(oSection2, "E5_CLIFOR",  cAliasQry, 'Cliente', PesqPict("SE5", "E5_CLIFOR" ), TamSX3("E5_CLIFOR")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_LOJA",    cAliasQry, 'Loja',    PesqPict("SE5", "E5_LOJA"   ), TamSX3("E5_LOJA")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_BENEF",   cAliasQry, 'Nome',    PesqPict("SE5", "E5_BENEF"  ), 10,,,,,,,, .T.)
	TRCell():New(oSection2, "E5_NATUREZ", cAliasQry, 'Natur.',  PesqPict("SE1", "E1_NATUREZ"), TamSX3("E1_NATUREZ")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_ORIGEM",  cAliasQry, 'Origem',  PesqPict("SE5", "E5_ORIGEM" ), TamSX3("E5_ORIGEM")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_MOTBX",   cAliasQry, 'Mot. Baixa', PesqPict("SE5", "E5_MOTBX"), TamSX3("E5_MOTBX")[1],,,,,,,, .T.)
	TRCell():New(oSection2, "E5_BANCO",   cAliasQry, 'Banco',   PesqPict("SE1", "E5_BANCO"), TamSX3("E5_BANCO")[1],,,,,,,, .T.)
	// Chamado 001059: largura para "CP: prefixo/número/parcela/tipo - FORN: código/loja - razão social" completa (não
	// fica presa aos 80 caracteres do E5_HISTOR); o que passar da largura quebra a linha (lLineBreak), sem cortar o texto
	TRCell():New(oSection2, "E5_HISTOR",  cAliasQry, 'Historico',  "", Max(TamSX3("E5_HISTOR")[1], 45 + TamSX3("A2_NOME")[1]),,, "LEFT", .T.,,,, .T.)
	TRCell():New(oSection2, "E5_RECONC",  cAliasQry, 'Reconc',  PesqPict("SE1", "E5_RECONC"), TamSX3("E5_RECONC")[1],,,,,,,, .T.)

	// Cor pelo sinal do valor impresso (_nVlrMov é atualizada a cada linha em SetVlrMov): negativo vermelho, positivo verde
	// Linha informativa (_lSemSaldo, ex.: inclusão do RA) sai em preto, pois não entra no saldo
	// _lTotal: na impressão do total da seção o valor sai sempre em preto
	AAdd(oSection2:Cell("E5_VALOR"):aFormatCond, {"!_lTotal .And. !_lSemSaldo .And. _nVlrMov > 0" ,, CLR_GREEN})
	AAdd(oSection2:Cell("E5_VALOR"):aFormatCond, {"!_lTotal .And. !_lSemSaldo .And. _nVlrMov < 0" ,, CLR_RED})
	AAdd(oSection2:Cell("E5_VALOR"):aFormatCond, {"_lTotal .Or. _lSemSaldo .Or. _nVlrMov == 0",, CLR_BLACK})
	// Total soma _nVlrSoma (valor que afeta o saldo), e não o valor impresso
	TRFunction():New(oSection2:Cell("E5_VALOR"),/*cID*/,"SUM",/*oBreak*/,/*cTitle*/,/*cPicture*/,{|| _nVlrSoma }/*uFormula*/,.T./*lEndSection*/,.F./*lEndReport*/,.F./*lEndPage*/)

Return oReport

/*/{Protheus.doc} PrintReport
    Impressão das páginas do relatório.
    @type StaticFunction
    @author Ciro Pedreira
    @since 24/07/2025
    @version 12.1.2410
    @param oReport, object, objeto do TReport
    @param cAliasQry, character, alias da consulta SQL
/*/
Static Function PrintReport(oReport As Object, cAliasQry As Character)

	Local oSection1 As Object
	Local oSection2 As Object
	Local oObjQry As Object
	Local aBaixas As Array
	Local lCredito As Logical
	Local aHistCP As Array
	Local aTrfCont As Array
	Local cHistMov As Character
	Local cTrfCont As Character

	Private _nVlrMov  := 0   // valor da linha corrente, usado na cor da coluna Valor
	Private _nVlrSoma  := 0   // valor da linha corrente que entra no total (saldo)
	Private _lSemSaldo := .F. // linha apenas informativa, não entra no saldo
	Private _lTotal    := .F. // impressão do total da seção (cor preta)

	oObjQry := Movimentos(cAliasQry)
	aBaixas := {} // baixas já impressas: {E5_SEQ, sinal, {juros, multa, correção, desconto}, cancelamento já impresso}
	aHistCP := {} // históricos do Gera CP já formatados: {histórico gravado, valor, histórico do relatório}
	aTrfCont := {} // contrapartes da transferência de crédito já buscadas: {chave, lado, texto}

	oSection1 := oReport:Section(1)

	// Título de crédito do cliente (adiantamento / nota de crédito): a baixa é RECPAG "P" e o estorno RECPAG "R"
	lCredito := AllTrim(SE1->E1_TIPO) $ "RA|NCC"
	oSection2 := oReport:Section(2)

	If (cAliasQry)->(!EOF())

		oReport:Section(1):Init()
		oReport:SetMeter((cAliasQry)->(RecCount()))
		oReport:Section(1):Cell("Filial"	 ):SetBlock({||"Filial: "+SE1->E1_FILIAL})
		oReport:Section(1):Cell("Titulo"	 ):SetBlock({||"Titulo: "+SE1->E1_NUM})
		oReport:Section(1):Cell("Tp.SAP"	 ):SetBlock({||"Tp.SAP: "+SE1->E1_XTPSAP})
		oReport:Section(1):Cell("Num.Apolice"):SetBlock({||"Num.Apolice: "+SE1->E1_XNUMATR})
		oReport:Section(1):Cell("Dt.Baixa"   ):SetBlock({||"Dt.Baixa: "+DTOC(SE1->E1_BAIXA)})
		oReport:Section(1):Cell("Referência" ):SetBlock({||"Referência: "+SE1->E1_XREFER})
		oReport:Section(1):Cell("Valor"	     ):SetBlock({||"Valor: "+Transform(SE1->E1_VALOR, "@E 999,999,999.99")})
		oReport:Section(1):Cell("Nom.Cliente"):SetBlock({||"Nom.Cliente: "+SE1->E1_NOMCLI})
		oReport:Section(1):PrintLine()
		oReport:Section(1):Finish()

		oReport:Section(2):Init()

		While (cAliasQry)->(!EOF()) .And. !oReport:Cancel()

			If oReport:Cancel()
				Exit
			EndIf

			oReport:IncMeter()

			oSection2:Cell("E5_VALOR"):lBold := .T.

			oSection2:Cell("E5_DATA"):SetValue(sSTOC((cAliasQry)->E5_DATA))
			// Dt Baixa: quando o E5_BAIXA estiver em branco, imprime o E5_DATA
			oSection2:Cell("E5_BAIXA"):SetValue(sSTOC(IIf(Empty((cAliasQry)->E5_BAIXA), (cAliasQry)->E5_DATA, (cAliasQry)->E5_BAIXA)))
			oSection2:Cell("E5_XDATLAN"):SetValue(sSTOC((cAliasQry)->E5_XDATLAN))
			// Histórico do registro; ImprimeBx troca nas linhas de acessório/cancelamento
			// Chamado 001059: dação do Gera CP (histórico "CP" + chave do CP) sai legível, com o fornecedor e a razão social
			cHistMov := HistMov((cAliasQry)->E5_HISTOR, (cAliasQry)->E5_MOTBX, (cAliasQry)->E5_VALOR, @aHistCP)
			// Chamado 001071: transferência de crédito (ID230) completa o histórico com a contraparte (destino na origem, origem no destino)
			// Estorno, baixa cancelada ou cancelamento: a transferência foi desfeita, o histórico fica como está
			cTrfCont := TrfCont(AllTrim((cAliasQry)->CHVTRF), AllTrim((cAliasQry)->TIPOLIN), (cAliasQry)->E5_RECPAG, ;
				AllTrim((cAliasQry)->E5_TIPODOC) == "ES" .Or. AllTrim((cAliasQry)->E5_SITUACA) == "C" .Or. !Empty((cAliasQry)->E5_DTCANBX), @aTrfCont)
			If !Empty(cTrfCont)
				cHistMov := AllTrim(cHistMov) + IIf(Empty(cHistMov), "", " - ") + cTrfCont
			EndIf
			oSection2:Cell("E5_HISTOR"):SetValue(cHistMov)

			If AllTrim((cAliasQry)->TIPOLIN) == "BX"
				// Baixas: cada valor da movimentação em uma linha separada
				ImprimeBx(oSection2, cAliasQry, @aBaixas, lCredito)
			Else
				// Extrato: o título (NF, NCC, RA...) entra positivo, os movimentos que o abatem entram negativos
				// e o estorno (E5_TIPODOC = ES, ex.: cancelamento de compensação) devolve o valor, positivo
				SetVlrMov(oSection2, IIf(AllTrim((cAliasQry)->TIPOLIN) == "SE1" .Or. AllTrim((cAliasQry)->E5_TIPODOC) == "ES", (cAliasQry)->E5_VALOR, (cAliasQry)->E5_VALOR * -1))
				oSection2:PrintLine()
			EndIf

			(cAliasQry)->(DBSkip())

		EndDo

		_lTotal := .T. // total da seção em preto
		oSection2:Finish()

	EndIf

	(cAliasQry)->(DBCloseArea())

	FreeObj(oObjQry)

Return

/*/{Protheus.doc} ImprimeBx
    Imprime a movimentação de baixa separando os valores, conforme a Consulta Títulos a Receber:
      - Baixa (VL/BA...)      : valor principal (E5_VALOR - juros - multa - correção + desconto)
      - Juros/Multa/Correção/Desconto (JR/MT/CM/DC...): o próprio registro da SE5, em linha separada
      - Cancelamento (ES)     : estorno do principal e de cada acessório, em linhas separadas e com sinal invertido
      - Baixa cancelada (E5_SITUACA = C): imprime a baixa e, logo abaixo, a linha "Canc. da Baixa" com o
        sinal invertido, pois o cancelamento não gerou registro de estorno (ES) na SE5
    O sinal segue o formato de extrato: a baixa abate o título (negativo) e o cancelamento devolve (positivo).
    Em títulos de crédito (RA/NCC) o sentido do E5_RECPAG é invertido (baixa "P", estorno "R") e o movimento
    de inclusão do RA não é impresso.
    @type StaticFunction
    @author Edson Bella
    @since 29/09/2026
    @version 12.1.2410
    @param oSection2, object, seção de movimentos
    @param cAliasQry, character, alias da consulta SQL
    @param aBaixas, array, baixas já impressas {E5_SEQ, sinal, acessórios, cancelada} (por referência)
    @param lCredito, logical, título de crédito do cliente (RA/NCC)
/*/
Static Function ImprimeBx(oSection2 As Object, cAliasQry As Character, aBaixas As Array, lCredito As Logical)

	Local nSinal As Numeric
	Local nPrinc As Numeric
	Local nX As Numeric
	Local cTpDoc As Character
	Local cSeq As Character
	Local aAces As Array
	Local nPos As Numeric
	Local cRecPagBx As Character
	Local lCancel As Logical
	Local lAcresc As Logical
	Local aTpAcr As Array

	aTpAcr := {"JR", "MT", "CM"} // tipo do acréscimo pela posição em aAces (juros, multa, correção)

	cRecPagBx := IIf(lCredito, "P", "R") // sentido da baixa do título; o sentido oposto é estorno
	nSinal := -1 // Extrato: a baixa abate o saldo do título, independente da rotina de origem (E5_ORIGEM)
	cTpDoc := AllTrim((cAliasQry)->E5_TIPODOC)
	cSeq   := AllTrim((cAliasQry)->E5_SEQ)
	aAces  := {(cAliasQry)->E5_VLJUROS, (cAliasQry)->E5_VLMULTA, (cAliasQry)->E5_VLCORRE, (cAliasQry)->E5_VLDESCO}

	// Baixa cancelada: E5_SITUACA = C no próprio registro da baixa (não vale para o registro de estorno)
	lCancel := AllTrim((cAliasQry)->E5_SITUACA) == "C" .And. cTpDoc <> "ES" .And. (cAliasQry)->E5_RECPAG == cRecPagBx

	If !Empty(cTpDoc) .And. cTpDoc $ "JR|J2|MT|M2|CM|C2|DC|D2"

		// Registro próprio do acessório (ex.: MULTA S/RECEB.TITULO)
		If (cAliasQry)->E5_RECPAG <> cRecPagBx
			nSinal *= -1
		EndIf
		If cTpDoc $ "DC|D2"
			nSinal *= -1
		EndIf
		// Chamado 001088: juros, multa e correção são acréscimos ao título, cobrados e recebidos na mesma baixa.
		// Antes saía só a linha do recebimento (negativa) e o total ficava negativo no valor do acréscimo;
		// agora sai também a linha positiva do acréscimo, e o par se anula no total (o desconto fica como estava)
		lAcresc := !(cTpDoc $ "DC|D2")
		If lAcresc .And. nSinal < 0
			ImprimeAcr(oSection2, cTpDoc, (cAliasQry)->E5_VALOR, .F.) // acréscimo (+) antes do recebimento (-)
		EndIf
		oSection2:Cell("E5_HISTOR"):SetValue(HistAces(cTpDoc)) // histórico pelo tipo do acessório
		SetVlrMov(oSection2, (cAliasQry)->E5_VALOR * nSinal)
		oSection2:PrintLine()
		If lAcresc .And. nSinal > 0
			ImprimeAcr(oSection2, cTpDoc, (cAliasQry)->E5_VALOR * -1, .T.) // devolução do recebido (+): estorna também o acréscimo (-)
		EndIf

		// Acessório de baixa cancelada: devolve o valor (e, no acréscimo, estorna a linha positiva)
		If lCancel
			ImprimeCanc(oSection2, cAliasQry, (cAliasQry)->E5_VALOR * nSinal * -1)
			If lAcresc
				ImprimeAcr(oSection2, cTpDoc, (cAliasQry)->E5_VALOR * nSinal, .T.)
			EndIf
		EndIf

	ElseIf cTpDoc == "RA" .Or. (lCredito .And. (cAliasQry)->E5_RECPAG <> cRecPagBx .And. cTpDoc <> "ES" .And. AScan(aBaixas, {|x| x[1] == cSeq }) == 0)

		// Inclusão do RA (entrada do dinheiro): não é impressa nem entra no saldo, o título já está na primeira linha

	ElseIf cTpDoc == "ES" .Or. (cAliasQry)->E5_RECPAG <> cRecPagBx

		// Cancelamento da baixa: usa o sinal e, se o estorno vier sem os valores, os acessórios da baixa de mesma sequência
		nPos := AScan(aBaixas, {|x| x[1] == cSeq })

		// Cancelamento já impresso pela baixa com E5_SITUACA = C: não imprime de novo para não duplicar o estorno
		If nPos > 0 .And. aBaixas[nPos][4]
			Return
		EndIf

		If nPos > 0
			nSinal := aBaixas[nPos][2]
			If aAces[1] + aAces[2] + aAces[3] + aAces[4] == 0
				aAces := AClone(aBaixas[nPos][3])
			EndIf
		EndIf

		nPrinc := (cAliasQry)->E5_VALOR - aAces[1] - aAces[2] - aAces[3] + aAces[4]
		SetVlrMov(oSection2, nPrinc * nSinal * -1)
		oSection2:PrintLine()

		For nX := 1 To 4
			If aAces[nX] > 0
				SetVlrMov(oSection2, aAces[nX] * nSinal * IIf(nX == 4, 1, -1))
				oSection2:PrintLine()
				// Chamado 001088: devolução de juros/multa/correção recebidos (+) estorna também o acréscimo (-)
				If nX < 4
					ImprimeAcr(oSection2, aTpAcr[nX], aAces[nX] * nSinal, .T.)
				EndIf
			EndIf
		Next nX

	Else

		// Baixa: somente o valor principal (os acessórios saem nos próprios registros JR/MT/CM/DC)
		AAdd(aBaixas, {cSeq, nSinal, AClone(aAces), lCancel})

		nPrinc := (cAliasQry)->E5_VALOR - aAces[1] - aAces[2] - aAces[3] + aAces[4]
		SetVlrMov(oSection2, nPrinc * nSinal)
		oSection2:PrintLine()

		// Baixa cancelada (E5_SITUACA = C): linha de cancelamento devolvendo o principal
		If lCancel
			ImprimeCanc(oSection2, cAliasQry, nPrinc * nSinal * -1)
		EndIf

	EndIf

Return

/*/{Protheus.doc} ImprimeCanc
    Imprime a linha de cancelamento da baixa com E5_SITUACA = C (histórico "Canc. da Baixa").
    A data da linha é a do cancelamento (E5_DTCANBX); se estiver em branco, usa a data da baixa.
    @type StaticFunction
    @since 26/10/2026
    @param oSection2, object, seção de movimentos
    @param cAliasQry, character, alias da consulta SQL
    @param nValor, numeric, valor do cancelamento (já com o sinal invertido)
/*/
Static Function ImprimeCanc(oSection2 As Object, cAliasQry As Character, nValor As Numeric)

	Local xDtCanc

	xDtCanc := IIf(Empty((cAliasQry)->E5_DTCANBX), (cAliasQry)->E5_DATA, (cAliasQry)->E5_DTCANBX)

	oSection2:Cell("E5_DATA"):SetValue(sSTOC(xDtCanc))
	oSection2:Cell("E5_BAIXA"):SetValue(sSTOC(xDtCanc))
	oSection2:Cell("E5_HISTOR"):SetValue("Canc. da Baixa")
	SetVlrMov(oSection2, nValor)
	oSection2:PrintLine()

Return

/*/{Protheus.doc} ImprimeAcr
    Chamado 001088: imprime a linha do acréscimo (juros, multa ou correção) cobrado sobre o título. O acréscimo
    aumenta o saldo (positivo) e o recebimento dele, na linha do próprio registro da SE5, abate (negativo); assim
    o total da seção fecha no saldo real do título. No estorno/cancelamento da baixa sai com o sinal invertido.
    @type StaticFunction
    @since 21/12/2026
    @param oSection2, object, seção de movimentos
    @param cTpDoc, character, tipo do acessório (JR/J2, MT/M2, CM/C2)
    @param nValor, numeric, valor da linha, já com o sinal
    @param lEstorno, logical, linha de estorno do acréscimo
/*/
Static Function ImprimeAcr(oSection2 As Object, cTpDoc As Character, nValor As Numeric, lEstorno As Logical)

	Local cHist As Character

	Do Case
		Case cTpDoc $ "JR|J2"
			cHist := "JUROS COBRADOS S/TITULO"
		Case cTpDoc $ "MT|M2"
			cHist := "MULTA COBRADA S/TITULO"
		Otherwise
			cHist := "CORRECAO MONET. COBRADA S/TITULO"
	EndCase

	oSection2:Cell("E5_HISTOR"):SetValue(IIf(lEstorno, "ESTORNO ", "") + cHist)
	SetVlrMov(oSection2, nValor)
	oSection2:PrintLine()

Return

/*/{Protheus.doc} sSTOC
    Converte data no formato 'yyyymmdd' para 'dd/mm/yyyy'.
@type function
@version 1.0
@author Wanderley Silva
@since 01/04/2025
@return character - Data formatada
@param cData, character, Data no formato 'yyyymmdd'
*/
Static Function sSTOC(dData)

	Local cFormatada := ""
	If Valtype(dData) == "D"
		cData := Dtos(dData)
	Else
		cData := dData
	Endif
	If Len(AllTrim(cData)) == 8
		cFormatada := SubStr(cData,7,2) + "/" + SubStr(cData,5,2) + "/" + SubStr(cData,3,2)
	Endif

Return cFormatada

/*/{Protheus.doc} SetVlrMov
    Atribui o valor da linha na coluna Valor e guarda o valor para a cor (negativo vermelho, positivo verde).
    @type StaticFunction
    @author Edson Bella
    @since 01/10/2026
    @param oSection2, object, seção de movimentos
    @param nValor, numeric, valor da linha
    @param lSaldo, logical, se o valor entra no total/saldo (padrão .T.)
/*/
Static Function SetVlrMov(oSection2 As Object, nValor As Numeric, lSaldo As Logical)

	Default lSaldo := .T.

	_nVlrMov   := nValor
	_nVlrSoma  := IIf(lSaldo, nValor, 0)
	_lSemSaldo := !lSaldo
	oSection2:Cell("E5_VALOR"):SetValue(nValor)

Return

/*/{Protheus.doc} HistAces
    Retorna o histórico da linha de acessório da baixa conforme o tipo do documento (E5_TIPODOC).
    @type StaticFunction
    @since 01/10/2026
    @param cTpDoc, character, tipo do documento (JR/J2, MT/M2, CM/C2, DC/D2)
    @return character, histórico da linha
/*/
Static Function HistAces(cTpDoc As Character) As Character

	Local cHist As Character

	Do Case
		Case cTpDoc $ "JR|J2"
			cHist := "JUROS S/RECEB.TITULO"
		Case cTpDoc $ "MT|M2"
			cHist := "MULTA S/RECEB.TITULO"
		Case cTpDoc $ "CM|C2"
			cHist := "CORRECAO MONET.S/RECEB.TITULO"
		Case cTpDoc $ "DC|D2"
			cHist := "DESCONTO S/RECEB.TITULO"
		Otherwise
			cHist := ""
	EndCase

Return cHist

/*/{Protheus.doc} HistMov
    Chamado 001059: histórico da linha do movimento no relatório. A baixa por dação do Gera CP (motivo DAC ou o do
    FS_C019271) grava no E5_HISTOR o vínculo técnico com o título a pagar: "CP" + prefixo + número + parcela + tipo
    + fornecedor + loja do CP, cada um no tamanho do campo da SE2 (F0192701; baixas antigas, antes do chamado
    001022, só "CP" + chave, sem fornecedor e loja). Esse conteúdo não muda (o cancelamento da baixa usa ele para
    achar o CP, FA070CAN/FA070CA4); só a apresentação no relatório passa a ser:
      CP: PREFIXO/NÚMERO/PARCELA/TIPO - FORN: CÓDIGO/LOJA - RAZÃO SOCIAL
    Os demais movimentos (RDP, RDS, NOR, compensações...) saem com o histórico gravado, como antes.
    @type StaticFunction
    @since 10/12/2026
    @param cHist, character, histórico gravado (E5_HISTOR)
    @param cMotBx, character, motivo da baixa (E5_MOTBX)
    @param nValor, numeric, valor do movimento (desempata baixas antigas sem fornecedor no histórico)
    @param aHistCP, array, cache dos históricos já formatados (por referência)
    @return character, histórico do relatório
/*/
Static Function HistMov(cHist As Character, cMotBx As Character, nValor As Numeric, aHistCP As Array) As Character

	Local cRet As Character
	Local cMotCP As Character
	Local nPos As Numeric

	cRet   := cHist
	cMotBx := AllTrim(cMotBx)
	cMotCP := AllTrim(SuperGetMV("FS_C019271", .F., "DAC"))

	If Left(cHist, 2) == "CP" .And. Len(AllTrim(cHist)) > 2 .And. (cMotBx == "DAC" .Or. cMotBx == cMotCP)
		nPos := AScan(aHistCP, {|x| x[1] == cHist .And. x[2] == nValor })
		If nPos == 0
			AAdd(aHistCP, {cHist, nValor, FmtHistCP(cHist, nValor)})
			nPos := Len(aHistCP)
		EndIf
		cRet := aHistCP[nPos][3]
	EndIf

Return cRet

/*/{Protheus.doc} TrfCont
    Chamado 001071: contraparte da transferência de crédito entre clientes (ID230, F0123001), ligada pela chave
    E1_XCHTRF/E5_XCHTRF. Na baixa do crédito de ORIGEM (linha BX, E5_RECPAG "P") lista os destinos da chave: a baixa da NF
    destino (SE5, E5_RECPAG "R") e o NCC TRF gerado no destino (SE1) - "Transferido para: cliente/loja nome - prefixo/
    número/parcela/tipo". Nas linhas do DESTINO (baixa da NF, E5_RECPAG "R", e o NCC TRF) lista as origens da chave (SE5,
    E5_RECPAG "P") - "Recebido de: ...". Só movimentos válidos (sem baixa cancelada nem estorno), sem repetir o mesmo título;
    até 3 itens e "e mais N".
    @type StaticFunction
    @since 16/12/2026
    @param cChave, character, chave da transferência (E1_XCHTRF/E5_XCHTRF) da linha
    @param cTipoLin, character, tipo da linha (SE1, CMP, CEC, BX)
    @param cRecPag, character, E5_RECPAG da linha
    @param lDesfeita, logical, linha de estorno ou de baixa cancelada (não recebe texto)
    @param aCache, array, cache {chave, lado, texto} (por referência)
    @return character, texto da contraparte, ou vazio quando não se aplica
/*/
Static Function TrfCont(cChave As Character, cTipoLin As Character, cRecPag As Character, lDesfeita As Logical, aCache As Array) As Character

	Local cLado As Character
	Local cRet As Character
	Local cQuery As Character
	Local cAlias As Character
	Local cTitulo As Character
	Local oStmt As Object
	Local aTit As Array
	Local aVistos As Array
	Local nPos As Numeric
	Local nX As Numeric
	Local nQtd As Numeric
	Local lNccTrf As Logical

	If Empty(cChave) .Or. lDesfeita .Or. SE5->(FieldPos("E5_XCHTRF")) == 0
		Return ""
	EndIf

	// Origem: baixa do crédito transferido (RECPAG "P"); qualquer outra linha com a chave é do destino
	cLado := IIf(cTipoLin == "BX" .And. cRecPag == "P", "O", "D")

	nPos := AScan(aCache, {|x| x[1] == cChave .And. x[2] == cLado })
	If nPos > 0
		Return aCache[nPos][3]
	EndIf

	cRet    := ""
	aTit    := {}
	aVistos := {}
	cAlias  := GetNextAlias()
	lNccTrf := cLado == "O" .And. SE1->(FieldPos("E1_XCHTRF")) > 0

	cQuery := "SELECT E5_CLIFOR AS CLIENTE, E5_LOJA AS LOJA, E5_PREFIXO AS PREFIXO, E5_NUMERO AS NUMERO, E5_PARCELA AS PARCELA, "
	cQuery += "E5_TIPO AS TIPO, '1' AS ORIGEM, R_E_C_N_O_ AS RECNO "
	cQuery += "FROM " + RetSQLName("SE5") + " "
	cQuery += "WHERE D_E_L_E_T_ = ? "
	cQuery += "AND E5_FILIAL = ? "
	cQuery += "AND E5_XCHTRF = ? "
	cQuery += "AND E5_RECPAG = ? "
	cQuery += "AND E5_SITUACA <> 'C' "
	cQuery += "AND E5_TIPODOC <> 'ES' "
	cQuery += "AND E5_DTCANBX = ' ' "
	If lNccTrf
		// NCC TRF gerado no cliente destino com a mesma chave
		cQuery += "UNION ALL "
		cQuery += "SELECT E1_CLIENTE AS CLIENTE, E1_LOJA AS LOJA, E1_PREFIXO AS PREFIXO, E1_NUM AS NUMERO, E1_PARCELA AS PARCELA, "
		cQuery += "E1_TIPO AS TIPO, '2' AS ORIGEM, R_E_C_N_O_ AS RECNO "
		cQuery += "FROM " + RetSQLName("SE1") + " "
		cQuery += "WHERE D_E_L_E_T_ = ? "
		cQuery += "AND E1_FILIAL = ? "
		cQuery += "AND E1_XCHTRF = ? "
	EndIf
	cQuery += "ORDER BY ORIGEM, RECNO "
	cQuery := ChangeQuery(cQuery)

	oStmt := FWExecStatement():New(cQuery)
	oStmt:setString(1, Space(1))
	oStmt:setString(2, xFilial("SE5"))
	oStmt:setString(3, cChave)
	oStmt:setString(4, IIf(cLado == "O", "R", "P"))
	If lNccTrf
		oStmt:setString(5, Space(1))
		oStmt:setString(6, xFilial("SE1"))
		oStmt:setString(7, cChave)
	EndIf
	cAlias := oStmt:OpenAlias(cAlias)

	While (cAlias)->(!EOF())
		cTitulo := (cAlias)->CLIENTE + (cAlias)->LOJA + (cAlias)->PREFIXO + (cAlias)->NUMERO + (cAlias)->PARCELA + (cAlias)->TIPO
		If AScan(aVistos, {|x| x == cTitulo }) == 0
			AAdd(aVistos, cTitulo)
			AAdd(aTit, {(cAlias)->CLIENTE, (cAlias)->LOJA, (cAlias)->PREFIXO, (cAlias)->NUMERO, (cAlias)->PARCELA, (cAlias)->TIPO})
		EndIf
		(cAlias)->(DBSkip())
	EndDo

	(cAlias)->(DBCloseArea())
	FreeObj(oStmt)

	nQtd := Len(aTit)
	For nX := 1 To Min(nQtd, 3)
		cRet += IIf(nX > 1, "; ", IIf(cLado == "O", "Transferido para: ", "Recebido de: ")) + ;
			AllTrim(aTit[nX][1]) + "/" + AllTrim(aTit[nX][2]) + " " + ;
			AllTrim(Posicione("SA1", 1, xFilial("SA1") + aTit[nX][1] + aTit[nX][2], "A1_NOME")) + " - " + ;
			AllTrim(aTit[nX][3]) + "/" + AllTrim(aTit[nX][4]) + "/" + AllTrim(aTit[nX][5]) + "/" + AllTrim(aTit[nX][6])
	Next nX
	If nQtd > 3
		cRet += " e mais " + cValToChar(nQtd - 3)
	EndIf

	AAdd(aCache, {cChave, cLado, cRet})

Return cRet

/*/{Protheus.doc} FmtHistCP
    Chamado 001059: decompõe o vínculo "CP" + chave do título a pagar gravado no E5_HISTOR pelos tamanhos dos campos da
    SE2 e monta "CP: PREFIXO/NÚMERO/PARCELA/TIPO - FORN: CÓDIGO/LOJA - RAZÃO SOCIAL" (A2_NOME completo).
    O título a pagar é achado com a mesma regra do cancelamento da baixa (FA070CAN, CPDacao): chave completa do
    índice 1 quando o histórico tem fornecedor e loja; sem eles (baixas antigas), os CPs da chave cujo E2_XCR é este
    título a receber, desempatando pelo valor. Se o CP não for achado (excluído), sai a chave formatada com o que
    houver no histórico, sem interromper o relatório.
    @type StaticFunction
    @since 10/12/2026
    @param cHist, character, histórico gravado (E5_HISTOR) começando com "CP"
    @param nValor, numeric, valor do movimento
    @return character, histórico formatado
/*/
Static Function FmtHistCP(cHist As Character, nValor As Numeric) As Character

	Local aAreaSE2 As Array
	Local aAreaSA2 As Array
	Local nTamPre As Numeric
	Local nTamNum As Numeric
	Local nTamPar As Numeric
	Local nTamTip As Numeric
	Local nTamFor As Numeric
	Local nTamLoj As Numeric
	Local nTamCP As Numeric
	Local cChave As Character
	Local cChaveCP As Character
	Local cChaveCR As Character
	Local cPrefixo As Character
	Local cNumero As Character
	Local cParcela As Character
	Local cTipo As Character
	Local cFornece As Character
	Local cLoja As Character
	Local cNome As Character
	Local cFilSE2 As Character
	Local aCand As Array
	Local nRec As Numeric
	Local nQtd As Numeric
	Local nX As Numeric
	Local cRet As Character

	aAreaSE2 := SE2->(FWGetArea())
	aAreaSA2 := SA2->(FWGetArea())

	nTamPre  := TamSX3("E2_PREFIXO")[1]
	nTamNum  := TamSX3("E2_NUM")[1]
	nTamPar  := TamSX3("E2_PARCELA")[1]
	nTamTip  := TamSX3("E2_TIPO")[1]
	nTamFor  := TamSX3("E2_FORNECE")[1]
	nTamLoj  := TamSX3("E2_LOJA")[1]
	nTamCP   := nTamPre + nTamNum + nTamPar + nTamTip

	cChave   := SubStr(cHist, 3)
	cChaveCP := PadR(cChave, nTamCP)
	cPrefixo := SubStr(cChave, 1, nTamPre)
	cNumero  := SubStr(cChave, nTamPre + 1, nTamNum)
	cParcela := SubStr(cChave, nTamPre + nTamNum + 1, nTamPar)
	cTipo    := SubStr(cChave, nTamPre + nTamNum + nTamPar + 1, nTamTip)
	cFornece := SubStr(cChave, nTamCP + 1, nTamFor)
	cLoja    := SubStr(cChave, nTamCP + nTamFor + 1, nTamLoj)
	cNome    := ""
	cChaveCR := SE1->(E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)
	cFilSE2  := xFilial("SE2")
	aCand    := {}
	nRec     := 0
	nQtd     := 0

	SE2->(DbSetOrder(1)) // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
	If !Empty(cFornece)
		// Histórico com fornecedor e loja (chamado 001022): chave completa, um único CP
		If SE2->(DbSeek(cFilSE2 + cChaveCP + PadR(cFornece, nTamFor) + PadR(cLoja, nTamLoj)))
			nRec := SE2->(Recno())
		EndIf
	Else
		// Histórico antigo, só com a chave do CP: o CP cujo E2_XCR é este título a receber
		If SE2->(DbSeek(cFilSE2 + cChaveCP))
			While SE2->(!Eof()) .And. SE2->(E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO) == cFilSE2 + cChaveCP
				If SE2->E2_XCR == cChaveCR
					AAdd(aCand, {SE2->(Recno()), SE2->E2_VALOR})
				EndIf
				SE2->(DbSkip())
			EndDo
		EndIf
		If Len(aCand) == 1
			nRec := aCand[1][1]
		ElseIf Len(aCand) > 1
			For nX := 1 To Len(aCand)
				If Round(aCand[nX][2], 2) == Round(nValor, 2)
					nQtd++
					nRec := aCand[nX][1]
				EndIf
			Next nX
			If nQtd <> 1
				nRec := 0
			EndIf
		EndIf
	EndIf

	If nRec > 0
		SE2->(DbGoTo(nRec))
		cFornece := SE2->E2_FORNECE
		cLoja    := SE2->E2_LOJA
	EndIf

	If !Empty(cFornece)
		SA2->(DbSetOrder(1)) // A2_FILIAL+A2_COD+A2_LOJA
		If SA2->(DbSeek(xFilial("SA2") + PadR(cFornece, nTamFor) + PadR(cLoja, nTamLoj)))
			cNome := AllTrim(SA2->A2_NOME)
		EndIf
	EndIf

	cRet := "CP: " + AllTrim(cPrefixo) + "/" + AllTrim(cNumero) + "/" + AllTrim(cParcela) + "/" + AllTrim(cTipo)
	If !Empty(cFornece)
		cRet += " - FORN: " + AllTrim(cFornece) + "/" + AllTrim(cLoja)
	EndIf
	If !Empty(cNome)
		cRet += " - " + cNome
	EndIf

	FWRestArea(aAreaSA2)
	FWRestArea(aAreaSE2)

Return cRet
